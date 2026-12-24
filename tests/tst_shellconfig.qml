import QtQuick
import QtTest
import "../shell/lib/config.js" as ConfigModule

// Acceptance stubs for the config key lifecycle in
// docs/noir-shell/MIGRATION.md. The five STUB tests below assert the
// SECOND stable release behavior (validator rejects the legacy keys and
// the deprecated settings aliases are gone); they fail until that release.
// The passing tests document the first-release behavior: the loader still
// reads the legacy keys and the aliases are still present.
TestCase {
  name: "ShellConfigLifecycle"

  function parse(text) {
    return ConfigModule.parseConfig(text);
  }

  // STUB (a): the second stable release rejects bar.layout in the
  // validator, so a config carrying only this key is invalid.
  function test_stub_layout_rejected() {
    verify(!parse('{"bar":{"layout":"four"}}').valid);
  }

  // STUB (a): the second stable release rejects bar.monitor in the
  // validator, so a config carrying only this key is invalid.
  function test_stub_monitor_rejected() {
    verify(!parse('{"bar":{"monitor":"DP-1"}}').valid);
  }

  // STUB (a): the second stable release rejects bar.items.single in the
  // validator, so a config carrying only this key is invalid.
  function test_stub_items_single_rejected() {
    verify(!parse('{"bar":{"items":{"single":{"leading":["clock"]}}}}').valid);
  }

  // STUB (a): the second stable release rejects bar.items.four in the
  // validator, so a config carrying only this key is invalid.
  function test_stub_items_four_rejected() {
    verify(!parse('{"bar":{"items":{"four":{"top":{"leading":["clock"]}}}}}').valid);
  }

  // STUB (b): the second stable release removes the deprecated settings
  // aliases (barLayout, barMonitor, barItemsSingle, barItemsFour) from the
  // parsed settings.
  function test_stub_deprecated_settings_aliases_gone() {
    const settings = parse("{}");
    verify(settings.barLayout === undefined);
    verify(settings.barMonitor === undefined);
    verify(settings.barItemsSingle === undefined);
    verify(settings.barItemsFour === undefined);
  }

  function test_legacy_keys_still_migrate() {
    verify(parse('{"bar":{"layout":"four"}}').valid);
    verify(parse('{"bar":{"monitor":"DP-1"}}').valid);
    verify(parse('{"bar":{"items":{"single":{"leading":["clock"]}}}}').valid);
    verify(parse('{"bar":{"items":{"four":{"top":{"leading":["clock"]}}}}}').valid);
    compare(parse('{"bar":{"monitor":"DP-1"}}').barMonitors, ["DP-1"]);
  }

  function test_new_keys_parse() {
    const config = parse('{"bar":{"edges":{"top":{"mode":"auto-hide"}},"monitors":["DP-1"],"hide_on_fullscreen":false,"items":{"top":{"leading":["clock"]}}}}');
    verify(config.valid);
    compare(config.barEdges.top, "auto-hide");
    compare(config.barMonitors, ["DP-1"]);
    compare(config.barHideOnFullscreen, false);
    compare(config.barItems.top.leading[0], "clock");
  }

  function test_deprecated_aliases_still_present() {
    const settings = parse("{}");
    compare(typeof settings.barLayout, "string");
    compare(typeof settings.barMonitor, "string");
    verify(settings.barItemsSingle !== undefined);
    verify(settings.barItemsFour !== undefined);
  }
}
