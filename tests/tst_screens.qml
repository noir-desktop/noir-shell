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

  function test_excluding_keeps_frameless_outputs() {
    const names = list => list.map(screen => screen.name).join(",");
    compare(names(Screens.excluding(outputs, "")), "");
    compare(names(Screens.excluding(outputs, "DP-1")), "eDP-1,DP-10");
    compare(names(Screens.excluding(outputs, "HDMI-A-1")), "eDP-1,DP-1,DP-10");
    compare(names(Screens.excluding([], "DP-1")), "");
  }

  function test_select_many_lists_connected_outputs() {
    const names = list => list.map(screen => screen.name).join(",");
    compare(names(Screens.selectMany(outputs, [])), "eDP-1,DP-1,DP-10");
    compare(names(Screens.selectMany(outputs, ["DP-1"])), "DP-1");
    compare(names(Screens.selectMany(outputs, ["eDP-1", "DP-1"])), "eDP-1,DP-1");
    compare(names(Screens.selectMany(outputs, ["HDMI-A-1"])), "");
    compare(names(Screens.selectMany([], ["DP-1"])), "");
  }

  function test_bar_outputs_falls_back_to_every_output() {
    const names = list => list.map(screen => screen.name).join(",");
    compare(names(Screens.barOutputs(outputs, [])), "eDP-1,DP-1,DP-10");
    compare(names(Screens.barOutputs(outputs, ["eDP-1", "DP-1"])), "eDP-1,DP-1");
    compare(names(Screens.barOutputs(outputs, ["HDMI-A-1"])), "eDP-1,DP-1,DP-10");
    compare(names(Screens.barOutputs(outputs, ["DP-1", "HDMI-A-1"])), "DP-1");
  }

  function test_excluding_many_keeps_frame_only_outputs() {
    const names = list => list.map(screen => screen.name).join(",");
    const bars = Screens.barOutputs(outputs, ["eDP-1", "DP-1"]);
    compare(names(Screens.excludingMany(outputs, bars)), "DP-10");
    compare(names(Screens.excludingMany(outputs, [])), "eDP-1,DP-1,DP-10");
  }

  function test_focused_output_comes_from_focused_workspace() {
    const line = JSON.stringify({ event: "workspaces", data: [
      { output: "eDP-1", focused: false },
      { output: "DP-1", focused: true }
    ] });
    compare(Screens.focusedOutput(line), "DP-1");
  }

  function test_focused_output_rejects_invalid_snapshots() {
    compare(Screens.focusedOutput("invalid"), "");
    compare(Screens.focusedOutput(JSON.stringify({ data: [{ output: "DP-1", focused: false }] })), "");
    compare(Screens.focusedOutput(JSON.stringify({ data: [{ output: "", focused: true }] })), "");
  }
}
