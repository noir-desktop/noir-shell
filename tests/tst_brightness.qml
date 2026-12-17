import QtQuick
import QtTest
import "../shell/lib/brightness.js" as Brightness

// Unit tests for brightness helpers (no compositor needed).
TestCase {
  name: "BrightnessLogic"

  function test_percent_from_raw() {
    compare(Brightness.percentFromRaw(91200, 96000), 95);
    compare(Brightness.percentFromRaw(0, 96000), 1);
    compare(Brightness.percentFromRaw(96000, 96000), 100);
    compare(Brightness.percentFromRaw(10, 0), null);
    compare(Brightness.percentFromRaw(10, null), null);
    compare(Brightness.percentFromRaw("x", 96000), null);
    compare(Brightness.percentFromRaw(50, -5), null);
  }

  function test_raw_from_percent() {
    compare(Brightness.rawFromPercent(50, 96000), 48000);
    compare(Brightness.rawFromPercent(0, 96000), 960);
    compare(Brightness.rawFromPercent(150, 100), 100);
    compare(Brightness.rawFromPercent(100, 100), 100);
    compare(Brightness.rawFromPercent(-5, 100), null);
  }

  function test_step_percent() {
    compare(Brightness.stepPercent(70, 1), 75);
    compare(Brightness.stepPercent(98, 1), 100);
    compare(Brightness.stepPercent(3, -1), 1);
    compare(Brightness.stepPercent(50, 0), 50);
  }

  function test_output_kind() {
    compare(Brightness.outputKind("eDP-1"), "internal");
    compare(Brightness.outputKind("LVDS-1"), "internal");
    compare(Brightness.outputKind("DSI-1"), "internal");
    compare(Brightness.outputKind("HDMI-A-1"), "external");
    compare(Brightness.outputKind("DP-1"), "external");
    compare(Brightness.outputKind(""), "external");
  }

  function test_connector_name() {
    compare(Brightness.connectorName("card1-HDMI-A-1"), "HDMI-A-1");
    compare(Brightness.connectorName("HDMI-A-1"), "HDMI-A-1");
    compare(Brightness.connectorName("card12-DP-2"), "DP-2");
  }

  function test_parse_ddc_detect() {
    var text = "Display 1\n"
      + "   I2C bus:          /dev/i2c-3\n"
      + "   DRM connector:    card1-HDMI-A-1\n"
      + "\n"
      + "Invalid display\n"
      + "   I2C bus:          /dev/i2c-12\n"
      + "   DRM connector:    card1-DP-1\n"
      + "   Reason: DDC communication failed\n"
      + "\n"
      + "Invalid display\n"
      + "   DRM connector:    card1-eDP-1\n"
      + "   Reason: This is a laptop display";
    var out = Brightness.parseDdcDetect(text);
    compare(out.length, 1);
    compare(out[0].connector, "HDMI-A-1");
    compare(out[0].bus, 3);
    compare(Brightness.parseDdcDetect("").length, 0);
    compare(Brightness.parseDdcDetect("no displays here").length, 0);
  }

  function test_parse_vcp() {
    var ok = Brightness.parseVcp("VCP 10 C 100 100");
    compare(ok.value, 100);
    compare(ok.max, 100);
    var ok2 = Brightness.parseVcp("VCP 10 C 37 100\n");
    compare(ok2.value, 37);
    compare(ok2.max, 100);
    compare(Brightness.parseVcp("DDC communication failed for monitor on bus /dev/i2c-12"), null);
    compare(Brightness.parseVcp(""), null);
  }

  function test_is_device_name() {
    verify(Brightness.isDeviceName("intel_backlight"));
    verify(Brightness.isDeviceName("amdgpu_bl1"));
    verify(!Brightness.isDeviceName(""));
    verify(!Brightness.isDeviceName("../x"));
    verify(!Brightness.isDeviceName("a b"));
    verify(!Brightness.isDeviceName("a/b"));
    verify(!Brightness.isDeviceName(42));
  }

  function test_build_displays() {
    var rows = Brightness.buildDisplays(["eDP-1", "HDMI-A-1", "DP-2"], "intel_backlight", [{connector: "HDMI-A-1", bus: 3}]);
    compare(rows.length, 3);
    compare(rows[0].name, "eDP-1");
    compare(rows[1].name, "HDMI-A-1");
    compare(rows[1].bus, 3);
    compare(rows[2].kind, "unsupported");
    // Pending while detect has not finished.
    var pending = Brightness.buildDisplays(["HDMI-A-1"], "intel_backlight", null);
    compare(pending[0].kind, "pending");
    // Order kept.
    compare(rows[0].name, "eDP-1");
  }

  function test_header_percent() {
    compare(Brightness.headerPercent([{percent: 70}, {percent: 40}]), "70%");
    compare(Brightness.headerPercent([{percent: null}, {percent: 40}]), "40%");
    compare(Brightness.headerPercent([{percent: null}]), "");
    compare(Brightness.headerPercent([]), "");
  }

  function test_backlight_write_command() {
    var cmd = Brightness.backlightWriteCommand("intel_backlight", 48000);
    compare(cmd[0], "busctl");
    compare(cmd[cmd.length - 2], "intel_backlight");
    compare(cmd[cmd.length - 1], "48000");
    compare(Brightness.backlightWriteCommand("../x", 10), null);
    compare(Brightness.backlightWriteCommand("intel_backlight", 0), null);
  }

  function test_ddc_commands() {
    var get = Brightness.ddcGetCommand(3);
    compare(get.join(" "), "ddcutil getvcp 10 --bus 3 --brief");
    var set = Brightness.ddcSetCommand(3, 37);
    compare(set.join(" "), "ddcutil setvcp 10 37 --bus 3 --noverify");
    compare(Brightness.ddcGetCommand(-1), null);
    compare(Brightness.ddcSetCommand(3, -1), null);
  }

  function test_night_light_command() {
    var cmd = Brightness.nightLightCommand(4000, "06:30", "18:30");
    compare(cmd.join(" "), "wlsunset -t 4000 -T 6500 -S 06:30 -s 18:30");
    compare(Brightness.nightLightCommand(999, "06:30", "18:30"), null);
    compare(Brightness.nightLightCommand(6501, "06:30", "18:30"), null);
    compare(Brightness.nightLightCommand(4000, "7:00", "18:30"), null);
    compare(Brightness.nightLightCommand(4000, "06:30", "24:00"), null);
    var imm = Brightness.nightLightImmediateCommand(4000);
    compare(imm.join(" "), "wlsunset -t 4000 -T 4001");
    compare(Brightness.nightLightImmediateCommand(999), null);
  }

  function test_pick_key_target() {
    var rows = [{name: "HDMI-A-1", kind: "ddc"}, {name: "eDP-1", kind: "backlight"}];
    compare(Brightness.pickKeyTarget(rows), "eDP-1");
    var ddc = [{name: "DP-2", kind: "ddc"}, {name: "HDMI-A-1", kind: "ddc"}];
    compare(Brightness.pickKeyTarget(ddc), "DP-2");
    compare(Brightness.pickKeyTarget([{name: "eDP-1", kind: "unsupported"}]), null);
    compare(Brightness.pickKeyTarget([{name: "HDMI-A-1", kind: "pending"}]), null);
    compare(Brightness.pickKeyTarget([]), null);
    compare(Brightness.pickKeyTarget(null), null);
  }
  function test_clamp_key_steps() {
    compare(Brightness.clampKeySteps(25), 20);
    compare(Brightness.clampKeySteps(-25), -20);
    compare(Brightness.clampKeySteps(3), 3);
    compare(Brightness.clampKeySteps(-2), -2);
    compare(Brightness.clampKeySteps(0), 0);
    compare(Brightness.clampKeySteps("x"), 0);
  }
  function test_write_queue() {
    var r1 = Brightness.planWrite({running: false, pending: null}, 70);
    compare(r1.start, 70);
    verify(r1.state.running);
    var r2 = Brightness.planWrite({running: true, pending: null}, 80);
    compare(r2.start, null);
    compare(r2.state.pending, 80);
    var r3 = Brightness.finishWrite({running: true, pending: 80});
    compare(r3.start, 80);
    compare(r3.state.pending, null);
    var r4 = Brightness.finishWrite({running: true, pending: null});
    compare(r4.start, null);
    verify(!r4.state.running);
  }
}
