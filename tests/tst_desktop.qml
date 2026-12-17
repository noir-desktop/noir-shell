import QtQuick
import QtTest
import "../shell/lib/desktop.js" as Desktop

// Unit tests for desktop menu helpers (no compositor needed).
TestCase {
  name: "DesktopLogic"

  function test_clamp_menu_position() {
    var inside = Desktop.clampMenuPosition(100, 200, 200, 96, 1920, 1080);
    compare(inside.x, 100);
    compare(inside.y, 200);
    var right = Desktop.clampMenuPosition(1800, 200, 200, 96, 1920, 1080);
    compare(right.x, 1720);
    compare(right.y, 200);
    var bottom = Desktop.clampMenuPosition(100, 1040, 200, 96, 1920, 1080);
    compare(bottom.x, 100);
    compare(bottom.y, 984);
    var tiny = Desktop.clampMenuPosition(1900, 1060, 200, 96, 100, 80);
    compare(tiny.x, 0);
    compare(tiny.y, 0);
    var invalid = Desktop.clampMenuPosition("x", 200, 200, 96, 1920, 1080);
    compare(invalid.x, 0);
    compare(invalid.y, 0);
  }

  function test_is_menu_output() {
    verify(Desktop.isMenuOutput("DP-1", "DP-1"));
    verify(!Desktop.isMenuOutput("DP-1", "HDMI-A-1"));
    verify(!Desktop.isMenuOutput("", "HDMI-A-1"));
    verify(!Desktop.isMenuOutput(null, "HDMI-A-1"));
  }
}
