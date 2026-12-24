import QtQuick
import QtTest
import "../shell/lib/workspaces.js" as WorkspacesLogic

// Unit tests for pure workspace parsing and helpers (no compositor needed).
TestCase {
  name: "WorkspacesLogic"

  readonly property string fixture: '{"data":[{"id":"ws-101","index":2,"name":"2","named":false,"output":"eDP-1","active":false,"focused":false,"occupied":true,"urgent":false,"window_count":3,"layout":"scrolling","persistent":true,"home_output":"eDP-1"},{"id":"ws-201","index":1,"name":"dev","named":true,"output":"HDMI-A-1","active":true,"focused":true,"occupied":true,"urgent":false,"window_count":2,"layout":"scrolling","persistent":true,"home_output":"HDMI-A-1"}],"event":"workspaces"}'

  function test_parse_snapshot_valid() {
    var result = WorkspacesLogic.parseSnapshot(fixture);
    compare(result.length, 2);
    compare(result[0].id, "ws-101");
    compare(result[0].index, 2);
    compare(result[0].output, "eDP-1");
    compare(result[0].active, false);
    compare(result[0].windowCount, 3);
    compare(result[1].name, "dev");
    compare(result[1].named, true);
  }

  function test_parse_snapshot_rejects_bad_lines() {
    compare(WorkspacesLogic.parseSnapshot("not json"), null);
    compare(WorkspacesLogic.parseSnapshot(null), null);
    compare(WorkspacesLogic.parseSnapshot('{"data":[],"event":"outputs"}'), null);
    compare(WorkspacesLogic.parseSnapshot('{"data":[],"event":"other"}'), null);
    compare(WorkspacesLogic.parseSnapshot('{"data":{},"event":"workspaces"}'), null);
    compare(WorkspacesLogic.parseSnapshot('{"event":"workspaces"}'), null);
  }

  function test_parse_snapshot_drops_bad_elements() {
    var line = '{"data":[{"id":"","index":1,"output":"A","active":true},{"id":7,"index":1,"output":"A","active":true},{"id":"ok","index":0,"output":"A","active":true},{"id":"ok","index":65,"output":"A","active":true},{"id":"ok","index":1.5,"output":"A","active":true},{"id":"ok","index":1,"output":"","active":true},{"id":"ok","index":1,"output":"A","active":"yes"},{"id":"good","index":1,"output":"A","active":false}],"event":"workspaces"}';
    var result = WorkspacesLogic.parseSnapshot(line);
    compare(result.length, 1);
    compare(result[0].id, "good");
  }

  function test_parse_snapshot_optional_defaults() {
    var line = '{"data":[{"id":"ws-1","index":1,"output":"A","active":true}],"event":"workspaces"}';
    var result = WorkspacesLogic.parseSnapshot(line);
    compare(result.length, 1);
    compare(result[0].name, "");
    compare(result[0].named, false);
    compare(result[0].occupied, false);
    compare(result[0].urgent, false);
    compare(result[0].windowCount, 0);
    var badCount = '{"data":[{"id":"ws-1","index":1,"output":"A","active":false,"window_count":-1},{"id":"ws-2","index":2,"output":"A","active":false,"window_count":1.5}],"event":"workspaces"}';
    var fixed = WorkspacesLogic.parseSnapshot(badCount);
    compare(fixed[0].windowCount, 0);
    compare(fixed[1].windowCount, 0);
  }

  function test_for_output_filters_and_sorts() {
    var list = [{output: "A", index: 2}, {output: "A", index: 1}, {output: "B", index: 1}];
    var result = WorkspacesLogic.forOutput(list, "A");
    compare(result.length, 2);
    compare(result[0].index, 1);
    compare(result[1].index, 2);
    compare(WorkspacesLogic.forOutput(list, "unknown").length, 0);
    compare(WorkspacesLogic.forOutput(null, "A").length, 0);
  }

  function test_mark_state() {
    compare(WorkspacesLogic.markState({active: true}), "active");
    compare(WorkspacesLogic.markState({active: false}), "inactive");
  }

  function test_accessible_name() {
    compare(WorkspacesLogic.accessibleName({index: 2, named: false, name: "2"}), "Workspace 2");
    compare(WorkspacesLogic.accessibleName({index: 1, named: true, name: "dev"}), "Workspace dev");
    compare(WorkspacesLogic.accessibleName({index: 3, named: true, name: ""}), "Workspace 3");
  }

  function test_accessible_description() {
    compare(WorkspacesLogic.accessibleDescription({active: true, windowCount: 0}), "Active");
    compare(WorkspacesLogic.accessibleDescription({active: false, windowCount: 0}), "Empty");
    compare(WorkspacesLogic.accessibleDescription({active: false, windowCount: 1}), "1 window");
    compare(WorkspacesLogic.accessibleDescription({active: false, windowCount: 4}), "4 windows");
  }

  function test_switch_target() {
    const target = WorkspacesLogic.switchTarget("HDMI-A-1", 3);
    compare(target.index, "3");
    compare(target.output, "HDMI-A-1");
    compare(WorkspacesLogic.switchTarget("HDMI-A-1", 0), null);
    compare(WorkspacesLogic.switchTarget("HDMI-A-1", 65), null);
    compare(WorkspacesLogic.switchTarget("HDMI-A-1", 1.5), null);
    compare(WorkspacesLogic.switchTarget("", 1), null);
    compare(WorkspacesLogic.switchTarget("eDP-1\n", 1), null);
    compare(WorkspacesLogic.switchTarget("eDP 1", 1), null);
  }

  function test_step_target_index() {
    var entries = [
      { index: 1, active: false },
      { index: 2, active: true },
      { index: 4, active: false }
    ];
    compare(WorkspacesLogic.stepTargetIndex(entries, 1), 4);
    compare(WorkspacesLogic.stepTargetIndex(entries, -1), 1);
    compare(WorkspacesLogic.stepTargetIndex(entries, 2), 4);
    compare(WorkspacesLogic.stepTargetIndex(entries, -2), 1);
  }

  function test_step_target_index_clamps_and_rejects_invalid() {
    var atFirst = [{ index: 1, active: true }, { index: 2, active: false }];
    var atLast = [{ index: 1, active: false }, { index: 2, active: true }];
    compare(WorkspacesLogic.stepTargetIndex(atFirst, -1), null);
    compare(WorkspacesLogic.stepTargetIndex(atLast, 1), null);
    compare(WorkspacesLogic.stepTargetIndex([{ index: 1, active: true }], 1), null);
    compare(WorkspacesLogic.stepTargetIndex([], 1), null);
    compare(WorkspacesLogic.stepTargetIndex(null, 1), null);
    compare(WorkspacesLogic.stepTargetIndex([{ index: 1, active: false }, { index: 2, active: false }], 1), null);
    compare(WorkspacesLogic.stepTargetIndex(atFirst, 0), null);
    compare(WorkspacesLogic.stepTargetIndex(atFirst, 1.5), null);
  }
}
