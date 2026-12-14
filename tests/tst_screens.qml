import QtQuick
import QtTest
import "../shell/lib/screens.js" as Screens

TestCase {
  name: "ShellScreens"

  readonly property var outputs: [{ name: "eDP-1" }, { name: "DP-1" }, { name: "DP-10" }]

  function test_default_keeps_every_output() {
    compare(Screens.select(outputs, ""), outputs);
  }

  function test_monitor_matches_the_exact_output_name() {
    compare(Screens.select(outputs, "DP-1"), [outputs[1]]);
  }

  function test_disconnected_output_has_no_bar() {
    compare(Screens.select(outputs, "HDMI-A-1"), []);
    compare(Screens.select([], "DP-1"), []);
  }
}
