import QtQuick
import QtTest
import "../shell/lib/panels.js" as PanelsLogic

TestCase {
  name: "PanelsLogic"

  function test_any_panel_open_reads_owned_panels() {
    verify(!PanelsLogic.anyPanelOpen(null));
    verify(!PanelsLogic.anyPanelOpen({}));
    verify(!PanelsLogic.anyPanelOpen({ clockPanel: { open: false }, audioPanel: null }));
    verify(PanelsLogic.anyPanelOpen({ clockPanel: { open: false }, wifiPanel: { open: true } }));
    verify(PanelsLogic.anyPanelOpen({ updatesPanel: { open: true } }));
    // Anything outside the eleven stays ignored.
    verify(!PanelsLogic.anyPanelOpen({ sessionMenu: { open: true } }));
  }

  function test_known_panels() {
    verify(PanelsLogic.isKnownPanel("clock"));
    verify(PanelsLogic.isKnownPanel("media"));
    verify(PanelsLogic.isKnownPanel("weather"));
    verify(PanelsLogic.isKnownPanel("settings"));
    verify(!PanelsLogic.isKnownPanel("overview"));
    verify(!PanelsLogic.isKnownPanel(""));
    verify(!PanelsLogic.isKnownPanel(undefined));
    verify(!PanelsLogic.isKnownPanel(7));
  }

  function test_click_panel_id() {
    compare(PanelsLogic.clickPanelId(2), "settings");
    compare(PanelsLogic.clickPanelId(4), "settings");
    compare(PanelsLogic.clickPanelId(1), "");
    compare(PanelsLogic.clickPanelId(0), "");
    compare(PanelsLogic.clickPanelId("2"), "");
    compare(PanelsLogic.clickPanelId(undefined), "");
  }

  function test_media_panel_demand_needs_open_art() {
    verify(PanelsLogic.mediaPanelDemand(true, true));
    verify(!PanelsLogic.mediaPanelDemand(true, false));
    verify(!PanelsLogic.mediaPanelDemand(false, true));
    verify(!PanelsLogic.mediaPanelDemand(false, false));
    verify(!PanelsLogic.mediaPanelDemand("yes", true));
    verify(!PanelsLogic.mediaPanelDemand(true, 1));
    verify(!PanelsLogic.mediaPanelDemand(undefined, undefined));
  }

  function test_next_panel() {
    compare(PanelsLogic.nextPanel("clock", "clock"), "");
    compare(PanelsLogic.nextPanel("", "clock"), "clock");
    compare(PanelsLogic.nextPanel("clock", "media"), "media");
    compare(PanelsLogic.nextPanel("clock", "overview"), "clock");
    compare(PanelsLogic.nextPanel("", "overview"), "");
  }

  function test_owned_plugin_ids() {
    compare(PanelsLogic.ownedPluginIds(["a", "b", "c"], id => id !== "b"), ["a", "c"]);
    compare(PanelsLogic.ownedPluginIds(["a", "a", "b"], () => true), ["a", "b"]);
    compare(PanelsLogic.ownedPluginIds("nope", () => true), []);
    compare(PanelsLogic.ownedPluginIds(["a"], "nope"), []);
    compare(PanelsLogic.ownedPluginIds(["a", "b", "c"], id => {
      if (id === "b") {
        throw new Error("boom");
      }
      return true;
    }), ["a", "c"]);
    compare(PanelsLogic.ownedPluginIds([], () => true), []);
  }
}
