import QtQuick
import QtTest
import "../shell/lib/displays.js" as Displays

// Unit tests for the floating display-arrangement editor helpers.
// No compositor needed: parseOutputs consumes one `umbriel subscribe
// outputs` JSON line, the draft functions shape the editor canvas.
TestCase {
  name: "DisplaysLogic"

  readonly property string sampleLine: JSON.stringify({
    event: "outputs",
    data: [
      { name: "DP-1", config_name: "Microstep MSI G272 0x00000216",
        logical_size: { width: 1920, height: 1080 }, position: { x: 0, y: 0 } },
      { name: "HDMI-A-1", config_name: "LG Electronics LG HDR WFHD 0x0004641A",
        logical_size: { width: 2560, height: 1080 }, position: { x: 1920, y: 0 } }
    ]
  })

  function test_parse_outputs_reads_entries() {
    const entries = Displays.parseOutputs(sampleLine);
    compare(entries.length, 2);
    compare(entries[0].name, "DP-1");
    compare(entries[0].configName, "Microstep MSI G272 0x00000216");
    compare(entries[0].width, 1920);
    compare(entries[0].height, 1080);
    compare(entries[0].x, 0);
    compare(entries[0].y, 0);
    compare(entries[1].name, "HDMI-A-1");
    compare(entries[1].x, 1920);
    compare(entries[1].y, 0);
  }

  function test_parse_outputs_rejects_malformed_input() {
    compare(Displays.parseOutputs(""), []);
    compare(Displays.parseOutputs("not json"), []);
    compare(Displays.parseOutputs(JSON.stringify({ event: "workspaces", data: [] })), []);
    compare(Displays.parseOutputs(JSON.stringify({ event: "outputs" })), []);
    compare(Displays.parseOutputs(JSON.stringify({ event: "outputs", data: {} })), []);
    compare(Displays.parseOutputs(JSON.stringify({ event: "outputs", data: [
      { name: "", config_name: "X", logical_size: { width: 1, height: 1 }, position: { x: 0, y: 0 } },
      { name: "DP-1", logical_size: { width: 1, height: 1 }, position: { x: 0, y: 0 } },
      { name: "DP-2", config_name: "Y", logical_size: { width: 0, height: 1 }, position: { x: 0, y: 0 } }
    ] })), []);
  }

  function test_build_draft_copies_entries() {
    const entries = Displays.parseOutputs(sampleLine);
    const draft = Displays.buildDraft(entries);
    compare(draft.length, 2);
    draft[0].x = 999;
    compare(entries[0].x, 0);
  }

  function test_layout_bounds_covers_all_entries() {
    const bounds = Displays.layoutBounds(Displays.parseOutputs(sampleLine));
    compare(bounds.x, 0);
    compare(bounds.y, 0);
    compare(bounds.width, 4480);
    compare(bounds.height, 1080);
  }

  function test_layout_bounds_rejects_empty_input() {
    compare(Displays.layoutBounds([]), null);
    compare(Displays.layoutBounds(null), null);
  }

  function test_fit_scale_preserves_aspect() {
    compare(Displays.fitScale({ x: 0, y: 0, width: 4480, height: 1080 }, 896, 540), 0.2);
    compare(Displays.fitScale({ x: 0, y: 0, width: 1920, height: 1080 }, 960, 270), 0.25);
    compare(Displays.fitScale(null, 800, 600), 0);
    compare(Displays.fitScale({ x: 0, y: 0, width: 0, height: 1080 }, 800, 600), 0);
    compare(Displays.fitScale({ x: 0, y: 0, width: 1920, height: 1080 }, 0, 600), 0);
  }

  function test_entry_rect_maps_to_canvas() {
    const rect = Displays.entryRect(
      { name: "HDMI-A-1", x: 1920, y: 0, width: 2560, height: 1080 },
      { x: 0, y: 0, width: 4480, height: 1080 }, 0.2, 10, 20);
    compare(rect.x, 394);
    compare(rect.y, 20);
    compare(rect.width, 512);
    compare(rect.height, 216);
  }
}
