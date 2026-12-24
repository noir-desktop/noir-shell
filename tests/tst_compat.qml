import QtQuick
import QtTest
import "../shell/lib/compat.js" as CompatLogic

TestCase {
  name: "CompatLogic"

  function test_frame_roundtrip() {
    var frame = CompatLogic.encodeFrame({ id: 2, op: "req", cmd: "session-quit", args: {} });
    var parsed = CompatLogic.decodeFrame(frame);
    compare(parsed.op, "req");
    compare(parsed.cmd, "session-quit");
  }

  function test_frame_rejects_bad_lines() {
    verify(CompatLogic.decodeFrame("") === null);
    verify(CompatLogic.decodeFrame("not json") === null);
    verify(CompatLogic.decodeFrame("[1,2]") === null);
    verify(CompatLogic.decodeFrame(null) === null);
    verify(CompatLogic.encodeFrame(null) === "");
    verify(CompatLogic.encodeFrame("text") === "");
  }

  function test_backoff_doubles_to_five_seconds() {
    compare(CompatLogic.backoffFor(0), 500);
    compare(CompatLogic.backoffFor(1), 1000);
    compare(CompatLogic.backoffFor(2), 2000);
    compare(CompatLogic.backoffFor(3), 4000);
    compare(CompatLogic.backoffFor(4), 5000);
    compare(CompatLogic.backoffFor(40), 5000);
    compare(CompatLogic.backoffFor(-1), 500);
  }

  function test_snapshot_routing() {
    verify(CompatLogic.isSnapshot({ topic: "workspaces", data: [] }));
    verify(CompatLogic.isSnapshot({ topic: "outputs", data: [] }));
    verify(!CompatLogic.isSnapshot({ id: 1, ok: true }));
    verify(!CompatLogic.isSnapshot({ op: "hello" }));
    verify(!CompatLogic.isSnapshot(null));
  }

  function test_capabilities_parser() {
    var caps = CompatLogic.parseCapabilities({
      op: "hello",
      proto: "noir-compat/1",
      compositor: "niri",
      capabilities: {
        corner_radius: false,
        output_position: true,
        workspace_events: true,
        blur_switch: false,
        keybinds: true,
        keybinds_list: false,
        shortcuts_inhibit: false
      }
    });
    compare(caps.compositor, "niri");
    verify(caps.output_position);
    verify(!caps.corner_radius);
    verify(CompatLogic.parseCapabilities({ op: "hello" }) === null);
    verify(CompatLogic.parseCapabilities(null) === null);
  }

  function test_supports_reads_one_flag() {
    var caps = { compositor: "niri", corner_radius: false, output_position: true, blur_switch: false };
    verify(CompatLogic.supports(caps, "output_position"));
    verify(!CompatLogic.supports(caps, "corner_radius"));
    verify(!CompatLogic.supports(caps, "blur_switch"));
  }

  function test_supports_is_false_without_capabilities() {
    verify(!CompatLogic.supports(null, "corner_radius"));
    verify(!CompatLogic.supports(undefined, "output_position"));
    verify(!CompatLogic.supports({ compositor: "x" }, "output_position"));
    verify(!CompatLogic.supports({ output_position: "yes" }, "output_position"));
  }
}
