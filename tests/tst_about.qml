import QtQuick
import QtTest
import "../shell/lib/about.js" as About

TestCase {
  name: "AboutLogic"

  function test_shell_version_constant() {
    verify(/^\d+\.\d+\.\d+/.test(About.SHELL_VERSION));
  }

  function test_parse_quickshell_version() {
    compare(About.parseQuickshellVersion("Quickshell 0.3.2 (revision , distributed by Arch Linux)"), "0.3.2");
    compare(About.parseQuickshellVersion("Quickshell 0.3.2\nextra line"), "0.3.2");
    compare(About.parseQuickshellVersion(""), "unknown");
    compare(About.parseQuickshellVersion(null), "unknown");
    compare(About.parseQuickshellVersion(7), "unknown");
    compare(About.parseQuickshellVersion("Quickshell"), "unknown");
    compare(About.parseQuickshellVersion("Other 1.2.3"), "unknown");
  }

  function test_display_path() {
    compare(About.displayPath("/home/ana/.config/noir-shell/config.json", "/home/ana"), "~/.config/noir-shell/config.json");
    compare(About.displayPath("/etc/noir-shell/config.json", "/home/ana"), "/etc/noir-shell/config.json");
    compare(About.displayPath("/home/ana/x", ""), "/home/ana/x");
    compare(About.displayPath("/home/anabel/x", "/home/ana"), "/home/anabel/x");
  }

  function test_clean() {
    compare(About.clean("plain", "/home/ana"), "plain");
    compare(About.clean("a\x00b\nc", "/home/ana"), "abc");
    compare(About.clean("/home/ana/x", "/home/ana"), "~/x");
    compare(About.clean("Config file: /home/ana/x (found, valid)", "/home/ana"), "Config file: ~/x (found, valid)");
    compare(About.clean(null, "/home/ana"), "unknown");
    compare(About.clean(7, "/home/ana"), "unknown");
    verify(About.clean(new Array(200).join("x"), "/home/ana").length <= 120);
  }

  function test_config_state() {
    compare(About.configState(false, true), "not found");
    compare(About.configState(true, true), "found, valid");
    compare(About.configState(true, false), "found, invalid");
  }

  function sampleInfo() {
    return {
      shellVersion: "0.1.0",
      quickshellVersion: "0.3.2",
      compositor: "Umbriel",
      session: "wayland",
      configPath: "/home/ana/.config/noir-shell/config.json",
      configState: "found, valid",
      theme: "noir",
      barHeight: 34,
      motionReduce: false,
      home: "/home/ana"
    };
  }

  function test_diagnostics_text_exact() {
    const text = About.diagnosticsText(sampleInfo());
    const lines = text.split("\n");
    compare(lines, [
      "Noir Shell 0.1.0",
      "Quickshell 0.3.2",
      "Compositor: Umbriel",
      "Session: wayland",
      "Config file: ~/.config/noir-shell/config.json (found, valid)",
      "Theme: noir",
      "Bar height: 34",
      "Motion reduce: false"
    ]);
  }

  function test_diagnostics_text_hides_home() {
    const info = sampleInfo();
    info.theme = "/home/ana/theme\nline2";
    info.compositor = "/home/ana";
    const text = About.diagnosticsText(info);
    compare(text.split("\n").length, 8);
    verify(text.indexOf("/home/ana") === -1);
  }

  function test_about_page_component() {
    const component = Qt.createComponent("../shell/AboutPage.qml");
    compare(component.status, Component.Ready);
    const page = component.createObject(null, {
      shellVersion: "0.1.0",
      quickshellVersion: "0.3.2",
      compositorText: "Umbriel",
      configText: "~/.config/noir-shell/config.json"
    });
    verify(page !== null);
    page.playEntrance();
    page.destroy();
  }

  function test_diagnostics_text_missing_values() {
    const info = sampleInfo();
    info.quickshellVersion = undefined;
    info.session = null;
    info.barHeight = 0;
    info.motionReduce = false;
    const lines = About.diagnosticsText(info).split("\n");
    compare(lines[1], "Quickshell unknown");
    compare(lines[3], "Session: unknown");
    compare(lines[6], "Bar height: 0");
    compare(lines[7], "Motion reduce: false");
    const empty = sampleInfo();
    empty.session = "";
    compare(About.diagnosticsText(empty).split("\n")[3], "Session: unknown");
  }
}
