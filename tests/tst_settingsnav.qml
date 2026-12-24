import QtQuick
import QtTest
import "../shell" as Shell
import "../shell/lib/settings.js" as SettingsLogic

TestCase {
  name: "SettingsNavRail"

  width: 300
  height: 700
  when: windowShown

  property var pageEntries: SettingsLogic.railEntries([
    { group: "home", label: "", pages: [{ id: "home", label: "Home", icon: "layout-dashboard" }] },
    { group: "look", label: "Look", pages: [
      { id: "theme", label: "Theme", icon: "palette" },
      { id: "widget-sidebar", label: "Widget sidebar", icon: "panel-right" }] }
  ], [{ id: "about", label: "About", icon: "circle-help" }])

  Shell.SettingsNavRail {
    id: rail

    width: 40
    height: 600
    entries: pageEntries
    currentId: "theme"
    sidebarEdge: "left"
  }

  SignalSpy { id: selectSpy; target: rail; signalName: "selectRequested" }
  SignalSpy { id: expandSpy; target: rail; signalName: "expandRequested" }
  SignalSpy { id: searchSpy; target: rail; signalName: "searchRequested" }

  function init() {
    selectSpy.clear();
    expandSpy.clear();
    searchSpy.clear();
    wait(20);
  }

  function test_one_named_button_per_page() {
    for (const id of ["home", "theme", "widget-sidebar", "about"]) {
      const button = findChild(rail, "rail-" + id);
      verify(button, "button " + id);
      verify(button.Accessible.name !== "", "accessible name of " + id);
    }
  }

  function test_current_page_is_checked() {
    verify(findChild(rail, "rail-theme").checked);
    verify(!findChild(rail, "rail-home").checked);
  }

  function test_clicks_report_selection_expand_and_search() {
    findChild(rail, "rail-about").clicked();
    compare(selectSpy.count, 1);
    compare(selectSpy.signalArguments[0][0], "about");
    findChild(rail, "rail-toggle").clicked();
    compare(expandSpy.count, 1);
    findChild(rail, "rail-search").clicked();
    compare(searchSpy.count, 1);
  }

  function test_arrow_keys_move_focus_between_buttons() {
    const home = findChild(rail, "rail-home");
    home.forceActiveFocus();
    keyClick(Qt.Key_Down);
    verify(findChild(rail, "rail-theme").activeFocus, "focus moved down to theme");
    keyClick(Qt.Key_Up);
    verify(home.activeFocus, "focus moved back up to home");
  }

  function test_buttons_are_in_entry_order() {
    compare(rail.buttonAt(0).objectName, "rail-home");
    compare(rail.buttonAt(3).objectName, "rail-about");
    verify(rail.buttonAt(9) === null);
  }
}
