import QtQuick
import QtTest
import "../shell/lib/panelmotion.js" as PanelMotion

TestCase {
  name: "PanelMotion"

  function test_mode_table() {
    compare(PanelMotion.mode(0, true, false), "instant");
    compare(PanelMotion.mode(0, false, true), "instant");
    compare(PanelMotion.mode(1, true, false), "animators");
    compare(PanelMotion.mode(1, false, false), "gui");
    compare(PanelMotion.mode(1, true, true), "gui");
    compare(PanelMotion.mode(2, false, true), "gui");
  }
}
