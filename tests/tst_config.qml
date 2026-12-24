import QtQuick
import QtTest
import "../shell/lib/config.js" as ConfigModule

// Unit tests for bar.height parsing (no compositor needed).
TestCase {
  name: "ConfigParseHeight"

  function test_wifi_settings_command() {
    for (const input of ["", "invalid", "{}", '{"wifi":{}}']) {
      compare(ConfigModule.parseConfig(input).wifiSettingsCommand, ["nm-connection-editor"]);
    }
    const config = ConfigModule.parseConfig('{"wifi":{"settings_command":["editor","--wifi"]}}');
    compare(config.wifiSettingsCommand, ["editor", "--wifi"]);
    compare(config.valid, true);
  }

  function test_invalid_wifi_config_preserves_other_keys() {
    for (const wifi of [false, null, [], {settings_command: []}, {settings_command: [""]},
                        {settings_command: [42]}, {settings_command: "editor"}]) {
      const config = ConfigModule.parseConfig(JSON.stringify({wifi: wifi, bar: {height: 48}}));
      compare(config.wifiSettingsCommand, ["nm-connection-editor"]);
      compare(config.height, 48);
      compare(config.valid, false);
    }
  }

  function test_vpn_settings_command() {
    for (const input of ["", "invalid", "{}", '{"vpn":{}}']) {
      compare(ConfigModule.parseConfig(input).vpnSettingsCommand, ["nm-connection-editor"]);
    }
    const config = ConfigModule.parseConfig('{"vpn":{"settings_command":["editor","--vpn"]}}');
    compare(config.vpnSettingsCommand, ["editor", "--vpn"]);
    compare(config.valid, true);
  }

  function test_invalid_vpn_config_preserves_other_keys() {
    for (const vpn of [false, null, [], {settings_command: []}, {settings_command: [""]},
                        {settings_command: [42]}, {settings_command: "editor"}]) {
      const config = ConfigModule.parseConfig(JSON.stringify({vpn: vpn, wifi: {settings_command: ["editor"]}}));
      compare(config.vpnSettingsCommand, ["nm-connection-editor"]);
      compare(config.wifiSettingsCommand, ["editor"]);
      compare(config.valid, false);
    }
  }

  function test_tray_defaults() {
    for (const input of ["", "invalid", "{}", '{"bar":{}}']) {
      const config = ConfigModule.parseConfig(input);
      compare(config.tray, true);
      compare(config.trayPinned, []);
      compare(config.trayHideRest, true);
    }
  }

  function test_invalid_tray_config_preserves_other_keys() {
    const longId = new Array(130).join("x");
    const many = [];
    for (let i = 0; i < 65; i++) {
      many.push("app" + i);
    }
    for (const bar of [{tray: "yes"}, {tray_hide_rest: 1}, {tray_pinned: "x"},
                       {tray_pinned: [""]}, {tray_pinned: [longId]}, {tray_pinned: many},
                       {tray_pinned: [42]}]) {
      const config = ConfigModule.parseConfig(JSON.stringify({bar: bar, wifi: {settings_command: ["editor"]}}));
      compare(config.tray, true);
      compare(config.trayPinned, []);
      compare(config.trayHideRest, true);
      compare(config.wifiSettingsCommand, ["editor"]);
      compare(config.valid, false);
    }
    const config = ConfigModule.parseConfig('{"bar":{"tray":false,"tray_pinned":["net","chat"],"tray_hide_rest":false}}');
    compare(config.tray, false);
    compare(config.trayPinned, ["net", "chat"]);
    compare(config.trayHideRest, false);
    compare(config.valid, true);
  }

  function test_updates_defaults() {
    for (const input of ["", "invalid", "{}", '{"updates":{}}', '{"updates":false}']) {
      const config = ConfigModule.parseConfig(input);
      compare(config.updatesEnabled, true);
      compare(config.updatesIntervalMinutes, 30);
      compare(config.updatesAurHelper, "paru");
      compare(config.updatesFlatpak, true);
      compare(config.updatesShowZero, false);
      compare(config.updatesUpdateCommand, null);
      compare(config.updatesNews, true);
    }
  }

  function test_invalid_updates_config_preserves_other_keys() {
    for (const updates of [{interval_minutes: 4}, {interval_minutes: 1441}, {interval_minutes: "30"},
                           {aur_helper: "apt"}, {aur_helper: "./x"}, {update_command: []},
                           {update_command: ["/bin/sh"]}, {update_command: ["a", 1]},
                           {enabled: 1}, {flatpak: "yes"}, {show_zero: 0}, {news: null}]) {
      const config = ConfigModule.parseConfig(JSON.stringify({updates: updates, wifi: {settings_command: ["editor"]}}));
      compare(config.updatesEnabled, true);
      compare(config.updatesIntervalMinutes, 30);
      compare(config.updatesAurHelper, "paru");
      compare(config.updatesFlatpak, true);
      compare(config.updatesShowZero, false);
      compare(config.updatesUpdateCommand, null);
      compare(config.updatesNews, true);
      compare(config.wifiSettingsCommand, ["editor"]);
      compare(config.valid, false);
    }
    const config = ConfigModule.parseConfig('{"updates":{"enabled":false,"interval_minutes":60,"aur_helper":"yay","flatpak":false,"show_zero":true,"update_command":["foot","-e","topgrade"],"news":false}}');
    compare(config.updatesEnabled, false);
    compare(config.updatesIntervalMinutes, 60);
    compare(config.updatesAurHelper, "yay");
    compare(config.updatesFlatpak, false);
    compare(config.updatesShowZero, true);
    compare(config.updatesUpdateCommand, ["foot", "-e", "topgrade"]);
    compare(config.updatesNews, false);
    compare(config.valid, true);
  }

  function test_empty_returns_default() {
    compare(ConfigModule.parseHeight(""), ConfigModule.DEFAULT_HEIGHT);
  }

  function test_empty_object_returns_default() {
    compare(ConfigModule.parseHeight("{}"), 34);
  }

  function test_valid_height() {
    compare(ConfigModule.parseHeight('{"bar":{"height":48}}'), 48);
  }

  function test_boundaries_accepted() {
    compare(ConfigModule.parseHeight('{"bar":{"height":16}}'), 16);
    compare(ConfigModule.parseHeight('{"bar":{"height":120}}'), 120);
  }

  function test_invalid_json_returns_default() {
    compare(ConfigModule.parseHeight("not json"), 34);
  }

  function test_string_height_returns_default() {
    compare(ConfigModule.parseHeight('{"bar":{"height":"48"}}'), 34);
  }

  function test_float_height_returns_default() {
    compare(ConfigModule.parseHeight('{"bar":{"height":40.5}}'), 34);
  }

  function test_below_min_returns_default() {
    compare(ConfigModule.parseHeight('{"bar":{"height":15}}'), 34);
    compare(ConfigModule.parseHeight('{"bar":{"height":0}}'), 34);
  }

  function test_above_max_returns_default() {
    compare(ConfigModule.parseHeight('{"bar":{"height":121}}'), 34);
  }

  function test_array_or_null_returns_default() {
    compare(ConfigModule.parseHeight("[]"), 34);
    compare(ConfigModule.parseHeight("null"), 34);
  }

  function test_missing_bar_returns_default() {
    compare(ConfigModule.parseHeight('{"other":1}'), 34);
  }

  function test_parse_config_absent_height_is_valid() {
    var emptyObj = ConfigModule.parseConfig("{}");
    compare(emptyObj.height, 34);
    compare(emptyObj.valid, true);

    var missingHeight = ConfigModule.parseConfig('{"bar":{}}');
    compare(missingHeight.height, 34);
    compare(missingHeight.valid, true);

    var otherKey = ConfigModule.parseConfig('{"other":1}');
    compare(otherKey.height, 34);
    compare(otherKey.valid, true);
  }

  function test_parse_config_invalid_input_is_not_valid() {
    var badJson = ConfigModule.parseConfig("not json");
    compare(badJson.height, 34);
    compare(badJson.valid, false);

    var outOfRange = ConfigModule.parseConfig('{"bar":{"height":200}}');
    compare(outOfRange.height, 34);
    compare(outOfRange.valid, false);

    var wrongType = ConfigModule.parseConfig('{"bar":{"height":"48"}}');
    compare(wrongType.height, 34);
    compare(wrongType.valid, false);

    var rootArray = ConfigModule.parseConfig("[]");
    compare(rootArray.height, 34);
    compare(rootArray.valid, false);
  }

  function test_theme_defaults() {
    for (const input of [undefined, "", "{}"]) {
      const result = ConfigModule.parseConfig(input);
      compare(result.theme, "noir");
      verify(result.themeValid);
    }
  }

  function test_valid_theme() {
    const result = ConfigModule.parseConfig('{"theme":"noir-light","bar":{"height":200}}');
    compare(result.theme, "noir-light");
    verify(result.themeValid);
    verify(!result.valid);
  }

  function test_motion_defaults() {
    for (const input of [undefined, "", "{}", '{"bar":{"height":48}}']) {
      const result = ConfigModule.parseConfig(input);
      compare(result.motion.reduce, false);
      compare(result.motion.speed, 1);
      compare(result.motion.animators, true);
      for (const surface of ["bar", "panel", "popover", "notification", "osd"]) {
        compare(result.motion.surfaces[surface], 1);
      }
    }
    verify(ConfigModule.parseConfig("{}").valid);
  }

  function test_motion_combined_speed() {
    const result = ConfigModule.parseConfig('{"motion":{"speed":2,"surfaces":{"panel":0.5},"animators":false}}');
    compare(result.motion.speed, 2);
    compare(result.motion.surfaces.panel, 0.5);
    compare(result.motion.animators, false);
    verify(result.valid);
  }

  function test_motion_invalid_marks_invalid() {
    for (const motion of ['"yes"', '{"reduce":"yes"}', '{"animators":"no"}', '{"speed":"fast"}', '{"speed":-1}', '{"speed":4}', '{"surfaces":{"panel":-1}}', '{"surfaces":{"panel":5}}']) {
      const result = ConfigModule.parseConfig('{"motion":' + motion + ',"bar":{"height":48}}');
      compare(result.height, 48);
      verify(!result.valid);
    }
    // Bad surface entry resets only that entry.
    const partial = ConfigModule.parseConfig('{"motion":{"surfaces":{"panel":"fast","bar":2}}}');
    compare(partial.motion.surfaces.panel, 1);
    compare(partial.motion.surfaces.bar, 2);
    verify(!partial.valid);
    // Unknown surfaces are ignored without marking invalid.
    const unknown = ConfigModule.parseConfig('{"motion":{"surfaces":{"toast":2}}}');
    compare(unknown.motion.surfaces.bar, 1);
    verify(unknown.valid);
    verify(!ConfigModule.parseConfig('{"motion":"x"}').valid);
  }

  function test_motion_early_returns_carry_defaults() {
    for (const input of ["not json", "[]", "null"]) {
      const result = ConfigModule.parseConfig(input);
      compare(result.motion.reduce, false);
      compare(result.motion.speed, 1);
      compare(result.motion.surfaces.panel, 1);
    }
  }

  function test_blur_defaults_to_true() {
    for (const input of [undefined, "", "{}", '{"bar":{"height":40}}']) {
      const result = ConfigModule.parseConfig(input);
      compare(result.blur, true);
    }
    verify(ConfigModule.parseConfig("{}").valid);
    verify(ConfigModule.parseConfig('{"bar":{"height":40}}').valid);
  }

  function test_blur_false_is_valid() {
    const result = ConfigModule.parseConfig('{"bar":{"blur":false}}');
    compare(result.blur, false);
    verify(result.valid);
  }

  function test_blur_invalid_falls_back() {
    for (const blur of ['"no"', "0", "1", "null", "[]"]) {
      const result = ConfigModule.parseConfig('{"bar":{"blur":' + blur + ',"height":48}}');
      compare(result.blur, true);
      compare(result.height, 48);
      verify(!result.valid);
    }
  }

  function test_blur_backend_defaults_to_region() {
    for (const input of [undefined, "", "{}", '{"bar":{"height":40}}']) {
      const result = ConfigModule.parseConfig(input);
      compare(result.blurBackend, "region");
    }
    verify(ConfigModule.parseConfig("{}").valid);
  }

  function test_blur_backend_rule_is_valid() {
    const result = ConfigModule.parseConfig('{"bar":{"blur_backend":"rule"}}');
    compare(result.blurBackend, "rule");
    verify(result.valid);
    const region = ConfigModule.parseConfig('{"bar":{"blur_backend":"region"}}');
    compare(region.blurBackend, "region");
    verify(region.valid);
  }

  function test_blur_backend_invalid_falls_back() {
    for (const backend of ['"auto"', '"shader"', "123", "null", "true", "[]"]) {
      const result = ConfigModule.parseConfig('{"bar":{"blur_backend":' + backend + ',"height":48}}');
      compare(result.blurBackend, "region");
      compare(result.height, 48);
      verify(!result.valid);
    }
  }

  function test_launcher_command_defaults() {
    for (const input of [undefined, "", "{}", '{"launcher":{}}']) {
      const result = ConfigModule.parseConfig(input);
      compare(result.launcherCommand, ["noir-launcher-toggle"]);
    }
    verify(ConfigModule.parseConfig("{}").valid);
  }

  function test_launcher_command_custom() {
    const result = ConfigModule.parseConfig('{"launcher":{"command":["fuzzel","--dmenu"]}}');
    compare(result.launcherCommand, ["fuzzel", "--dmenu"]);
    verify(result.valid);
  }

  function test_launcher_command_invalid_falls_back() {
    for (const command of ['"fuzzel"', "[]", '["ok", 3]', '["ok", ""]', '"x"']) {
      const text = command === '"x"'
        ? '{"launcher":"x","bar":{"height":48}}'
        : '{"launcher":{"command":' + command + '},"bar":{"height":48}}';
      const result = ConfigModule.parseConfig(text);
      compare(result.launcherCommand, ["noir-launcher-toggle"]);
      compare(result.height, 48);
      verify(!result.valid);
    }
  }

  function test_launcher_command_early_returns_carry_default() {
    for (const input of ["not json", "[]", "null"]) {
      compare(ConfigModule.parseConfig(input).launcherCommand, ["noir-launcher-toggle"]);
    }
  }

  function test_audio_settings_command_defaults() {
    for (const input of [undefined, "", "{}", '{"audio":{}}']) {
      const result = ConfigModule.parseConfig(input);
      compare(result.audioSettingsCommand, ["pavucontrol"]);
    }
    verify(ConfigModule.parseConfig("{}").valid);
  }

  function test_audio_settings_command_custom() {
    const result = ConfigModule.parseConfig('{"audio":{"settings_command":["pwvucontrol","--tab","1"]}}');
    compare(result.audioSettingsCommand, ["pwvucontrol", "--tab", "1"]);
    verify(result.valid);
  }

  function test_audio_settings_command_invalid_falls_back() {
    for (const command of ['"pavucontrol"', "[]", '["ok", 3]', '["ok", ""]', '"x"']) {
      const text = command === '"x"'
        ? '{"audio":"x","bar":{"height":48}}'
        : '{"audio":{"settings_command":' + command + '},"bar":{"height":48}}';
      const result = ConfigModule.parseConfig(text);
      compare(result.audioSettingsCommand, ["pavucontrol"]);
      compare(result.height, 48);
      verify(!result.valid);
    }
  }

  function test_audio_settings_command_early_returns_carry_default() {
    for (const input of ["not json", "[]", "null"]) {
      compare(ConfigModule.parseConfig(input).audioSettingsCommand, ["pavucontrol"]);
    }
  }

  function test_bluetooth_settings_command_defaults() {
    for (const input of [undefined, "", "{}", '{"bluetooth":{}}']) {
      const result = ConfigModule.parseConfig(input);
      compare(result.bluetoothSettingsCommand, ["blueman-manager"]);
    }
    verify(ConfigModule.parseConfig("{}").valid);
  }

  function test_bluetooth_settings_command_custom() {
    const result = ConfigModule.parseConfig('{"bluetooth":{"settings_command":["blueman-manager","--x"]}}');
    compare(result.bluetoothSettingsCommand, ["blueman-manager", "--x"]);
    verify(result.valid);
  }

  function test_bluetooth_settings_command_invalid_falls_back() {
    for (const command of ['"blueman-manager"', "[]", '["ok", 3]', '["ok", ""]', '"x"']) {
      const text = command === '"x"'
        ? '{"bluetooth":"x","bar":{"height":48}}'
        : '{"bluetooth":{"settings_command":' + command + '},"bar":{"height":48}}';
      const result = ConfigModule.parseConfig(text);
      compare(result.bluetoothSettingsCommand, ["blueman-manager"]);
      compare(result.height, 48);
      verify(!result.valid);
    }
  }

  function test_bluetooth_settings_command_early_returns_carry_default() {
    for (const input of ["not json", "[]", "null"]) {
      compare(ConfigModule.parseConfig(input).bluetoothSettingsCommand, ["blueman-manager"]);
    }
  }

  function test_bar_metrics_defaults_to_true() {
    for (const input of [undefined, "", "{}", '{"bar":{}}', '{"bar":{"height":48}}']) {
      compare(ConfigModule.parseConfig(input).metrics, true);
    }
    verify(ConfigModule.parseConfig("{}").valid);
    verify(ConfigModule.parseConfig('{"bar":{"height":48}}').valid);
  }

  function test_bar_metrics_false_is_valid() {
    const result = ConfigModule.parseConfig('{"bar":{"metrics":false}}');
    compare(result.metrics, false);
    verify(result.valid);
  }

  function test_bar_metrics_invalid_falls_back() {
    for (const metrics of ['"yes"', "0", "1", "null", "[]"]) {
      const result = ConfigModule.parseConfig('{"bar":{"metrics":' + metrics + ',"height":48}}');
      compare(result.metrics, true);
      compare(result.height, 48);
      verify(!result.valid);
    }
  }

  function test_bluetooth_settings_command_non_object_key_is_invalid() {
    const result = ConfigModule.parseConfig('{"bluetooth":[],"bar":{"height":48}}');
    compare(result.bluetoothSettingsCommand, ["blueman-manager"]);
    compare(result.height, 48);
    verify(!result.valid);
  }

  function test_session_commands_defaults() {
    for (const input of [undefined, "", "{}", '{"session":{}}', '{"session":{"commands":{}}}']) {
      const result = ConfigModule.parseConfig(input);
      compare(result.sessionCommands.lock, ["noir-lock"]);
      compare(result.sessionCommands.sleep, ["systemctl", "suspend"]);
      compare(result.sessionCommands.restart, ["systemctl", "reboot"]);
      compare(result.sessionCommands.shutdown, ["systemctl", "poweroff"]);
      compare(result.sessionCommands.logout, ["umbriel", "msg", "session-quit", "skip-confirmation"]);
    }
    verify(ConfigModule.parseConfig("{}").valid);
  }

  function test_session_commands_custom() {
    const result = ConfigModule.parseConfig('{"session":{"commands":{"lock":["loginctl","lock-session"]}}}');
    compare(result.sessionCommands.lock, ["loginctl", "lock-session"]);
    compare(result.sessionCommands.sleep, ["systemctl", "suspend"]);
    verify(result.valid);
  }

  function test_session_commands_invalid_falls_back() {
    for (const command of ['"loginctl"', "[]", '["ok", 3]', '["ok", ""]', '"x"']) {
      const text = command === '"x"'
        ? '{"session":"x","bar":{"height":48}}'
        : '{"session":{"commands":{"lock":' + command + '}},"bar":{"height":48}}';
      const result = ConfigModule.parseConfig(text);
      compare(result.sessionCommands.lock, ["noir-lock"]);
      compare(result.sessionCommands.sleep, ["systemctl", "suspend"]);
      compare(result.height, 48);
      verify(!result.valid);
    }
    const unknown = ConfigModule.parseConfig('{"session":{"commands":{"hibernate":["systemctl","hibernate"]}},"bar":{"height":48}}');
    compare(unknown.sessionCommands.lock, ["noir-lock"]);
    verify(!unknown.valid);
  }

  function test_session_commands_early_returns_carry_default() {
    for (const input of ["not json", "[]", "null"]) {
      compare(ConfigModule.parseConfig(input).sessionCommands.lock, ["noir-lock"]);
    }
  }

  function test_invalid_theme_preserves_height() {
    for (const theme of ["../secret", "a/b", "", "Noir", 3, "a".repeat(65), "noir\n"]) {
      const result = ConfigModule.parseConfig(JSON.stringify({ theme, bar: { height: 48 } }));
      compare(result.height, 48);
      compare(result.theme, "noir");
      verify(!result.themeValid);
      verify(!result.valid);
    }
    verify(!ConfigModule.parseConfig("{").themeValid);
  }

  function test_weather_defaults() {
    for (const input of ["{}", '{"weather":{}}']) {
      const c = ConfigModule.parseConfig(input);
      compare(c.weatherLocation, null);
      compare(c.weatherUnits, "metric");
      compare(c.weatherRefreshMinutes, 30);
      verify(c.valid);
    }
  }

  function test_weather_location() {
    const c = ConfigModule.parseConfig('{"weather":{"latitude":-23.55,"longitude":-46.63,"location_name":"São Paulo"}}');
    compare(c.weatherLocation.latitude, -23.55);
    compare(c.weatherLocation.name, "São Paulo");
    verify(c.valid);
    const noName = ConfigModule.parseConfig('{"weather":{"latitude":-23.55,"longitude":-46.63}}');
    compare(noName.weatherLocation.name, "");
    const half = ConfigModule.parseConfig('{"weather":{"latitude":-23.55}}');
    compare(half.weatherLocation, null);
    verify(!half.valid);
    const bad = ConfigModule.parseConfig('{"weather":"x"}');
    compare(bad.weatherLocation, null);
    verify(!bad.valid);
  }

  function test_night_light() {
    const d = ConfigModule.parseConfig("{}");
    compare(d.nightLightTemperature, 4000);
    compare(d.nightLightSunrise, "06:30");
    compare(d.nightLightSunset, "18:30");
    const v = ConfigModule.parseConfig('{"brightness":{"night_light":{"temperature":3500,"sunrise":"07:00","sunset":"20:15"}}}');
    compare(v.nightLightTemperature, 3500);
    verify(v.valid);
    const badTemp = ConfigModule.parseConfig('{"brightness":{"night_light":{"temperature":999}}}');
    compare(badTemp.nightLightTemperature, 4000);
    verify(!badTemp.valid);
    const badTime = ConfigModule.parseConfig('{"brightness":{"night_light":{"sunrise":"7:00"}}}');
    compare(badTime.nightLightSunrise, "06:30");
    verify(!badTime.valid);
    const nonObj = ConfigModule.parseConfig('{"brightness":"x"}');
    compare(nonObj.nightLightTemperature, 4000);
    verify(!nonObj.valid);
  }

  function test_bar_media() {
    compare(ConfigModule.parseConfig("{}").media, true);
    compare(ConfigModule.parseConfig('{"bar":{"media":false}}').media, false);
    const bad = ConfigModule.parseConfig('{"bar":{"media":"x"}}');
    compare(bad.media, true);
    verify(!bad.valid);
  }

  function test_bar_weather() {
    compare(ConfigModule.parseConfig("").weather, true);
    compare(ConfigModule.parseConfig("{}").weather, true);
    compare(ConfigModule.parseConfig('{"bar":{"weather":false}}').weather, false);
    const bad = ConfigModule.parseConfig('{"bar":{"weather":"x"}}');
    compare(bad.weather, true);
    verify(!bad.valid);
  }

  function test_set_config_value_adds_nested_key() {
    const result = ConfigModule.setConfigValue('{"theme": "noir"}', ["battery", "low_warning"], 20);
    verify(result.ok);
    compare(result.text, '{\n  "theme": "noir",\n  "battery": {\n    "low_warning": 20\n  }\n}\n');
  }

  function test_set_config_value_updates_key() {
    const result = ConfigModule.setConfigValue('{"bar":{"height":34,"blur":false}}', ["bar", "height"], 40);
    verify(result.ok);
    compare(result.text, '{\n  "bar": {\n    "height": 40,\n    "blur": false\n  }\n}\n');
  }

  function test_set_config_value_empty_starts_from_object() {
    const result = ConfigModule.setConfigValue("", ["theme"], "sunrise");
    verify(result.ok);
    compare(result.text, '{\n  "theme": "sunrise"\n}\n');
  }

  function test_set_config_value_rejects_bad_input() {
    for (const text of ["{", "[]", '{"bar":5}']) {
      const path = text === '{"bar":5}' ? ["bar", "height"] : ["theme"];
      const result = ConfigModule.setConfigValue(text, path, "x");
      verify(!result.ok);
      compare(result.text, text);
    }
    const emptyPath = ConfigModule.setConfigValue("{}", [], "x");
    verify(!emptyPath.ok);
    compare(emptyPath.text, "{}");
    const badPath = ConfigModule.setConfigValue("{}", "theme", "x");
    verify(!badPath.ok);
    compare(badPath.text, "{}");
  }

  function test_set_config_value_rejects_bad_segments() {
    for (const segment of ["__proto__", "constructor", "prototype", "1a", "a-b", ""]) {
      const result = ConfigModule.setConfigValue("{}", [segment], "x");
      verify(!result.ok);
      compare(result.text, "{}");
    }
    const upper = ConfigModule.setConfigValue("{}", ["A"], 1);
    verify(upper.ok);
    compare(upper.text, '{\n  "A": 1\n}\n');
  }

  function test_set_config_value_rejects_bad_values() {
    const bad = [undefined, NaN, Infinity, function () {}, {}];
    for (const value of bad) {
      const result = ConfigModule.setConfigValue("{}", ["k"], value);
      verify(!result.ok);
      compare(result.text, "{}");
    }
    const nested = ConfigModule.setConfigValue("{}", ["k"], [1, undefined]);
    verify(!nested.ok);
    compare(nested.text, "{}");
  }

  function test_set_config_value_accepts_values() {
    for (const value of ["x", 20, true, null, [1, "a", null]]) {
      const result = ConfigModule.setConfigValue("{}", ["k"], value);
      verify(result.ok);
    }
  }

  function test_notifications_defaults() {
    for (const input of [undefined, "", "{}", '{"notifications":{}}']) {
      const result = ConfigModule.parseConfig(input);
      compare(result.notificationDefaultTimeout, 5);
    }
    verify(ConfigModule.parseConfig("{}").valid);
    verify(ConfigModule.parseConfig('{"notifications":{}}').valid);
  }

  function test_notifications_custom() {
    const result = ConfigModule.parseConfig('{"notifications":{"default_timeout":8}}');
    compare(result.notificationDefaultTimeout, 8);
    verify(result.valid);
  }

  function test_notifications_invalid_falls_back() {
    for (const bad of ["0", "-1", "121", "3.5", '"5"', "null", "[]"]) {
      const result = ConfigModule.parseConfig('{"notifications":{"default_timeout":' + bad + '},"bar":{"height":48}}');
      compare(result.notificationDefaultTimeout, 5);
      compare(result.height, 48);
      verify(!result.valid);
    }
    const nonObj = ConfigModule.parseConfig('{"notifications":"x","bar":{"height":48}}');
    compare(nonObj.notificationDefaultTimeout, 5);
    compare(nonObj.height, 48);
    verify(!nonObj.valid);
  }

  function test_notifications_early_returns_carry_default() {
    for (const input of ["not json", "[]", "null"]) {
      compare(ConfigModule.parseConfig(input).notificationDefaultTimeout, 5);
    }
  }

  function test_wallpaper_defaults_and_validation() {
    const def = ConfigModule.parseConfig("{}");
    compare(def.wallpaperDirectory, "~/Pictures/wallpapers");
    compare(def.wallpaperCurrent, "");
    compare(def.wallpaperAutoChange, false);
    compare(def.wallpaperIntervalMinutes, 30);
    verify(def.valid);

    const custom = ConfigModule.parseConfig('{"wallpaper":{"directory":"~/walls","current":"a.png","auto_change":true,"interval_minutes":15}}');
    compare(custom.wallpaperDirectory, "~/walls");
    compare(custom.wallpaperCurrent, "a.png");
    compare(custom.wallpaperAutoChange, true);
    compare(custom.wallpaperIntervalMinutes, 15);
    verify(custom.valid);

    const bad = ConfigModule.parseConfig('{"wallpaper":{"directory":"../etc","current":"../x.png","auto_change":"yes","interval_minutes":0}}');
    compare(bad.wallpaperDirectory, "~/Pictures/wallpapers");
    compare(bad.wallpaperCurrent, "");
    compare(bad.wallpaperAutoChange, false);
    compare(bad.wallpaperIntervalMinutes, 30);
    verify(!bad.valid);
  }

  function test_bar_workspaces_defaults_to_true() {
    for (const input of [undefined, "", "{}", '{"bar":{}}', '{"bar":{"height":48}}']) {
      compare(ConfigModule.parseConfig(input).workspaces, true);
    }
    verify(ConfigModule.parseConfig("{}").valid);
    verify(ConfigModule.parseConfig('{"bar":{"height":48}}').valid);
  }

  function test_bar_workspaces_false_is_valid() {
    const result = ConfigModule.parseConfig('{"bar":{"workspaces":false}}');
    compare(result.workspaces, false);
    verify(result.valid);
  }

  function test_bar_workspaces_invalid_falls_back() {
    for (const workspaces of ['"yes"', "0", "1", "null", "[]"]) {
      const result = ConfigModule.parseConfig('{"bar":{"workspaces":' + workspaces + ',"height":48,"metrics":false,"blur":false}}');
      compare(result.workspaces, true);
      compare(result.height, 48);
      compare(result.metrics, false);
      compare(result.blur, false);
      verify(!result.valid);
    }
  }

  function test_bar_workspaces_early_returns_carry_default() {
    for (const input of ["not json", "[]", "null"]) {
      compare(ConfigModule.parseConfig(input).workspaces, true);
    }
  }

  function test_screenshot_defaults() {
    for (const input of ["", "invalid", "{}", '{"screenshot":{}}', '{"screenshot":false}']) {
      const config = ConfigModule.parseConfig(input);
      compare(config.screenshotSaveToDisk, true);
      compare(config.screenshotDirectory, "~/Pictures/Screenshots");
      compare(config.screenshotFormat, "png");
    }
  }

  function test_screenshot_custom_is_valid() {
    const config = ConfigModule.parseConfig('{"screenshot":{"save_to_disk":false,"directory":"~/Shots","format":"webp"}}');
    compare(config.screenshotSaveToDisk, false);
    compare(config.screenshotDirectory, "~/Shots");
    compare(config.screenshotFormat, "webp");
    verify(config.valid);
  }

  function test_screenshot_formats() {
    for (const fmt of ["png", "jpg", "webp"]) {
      const config = ConfigModule.parseConfig(JSON.stringify({screenshot: {format: fmt}}));
      compare(config.screenshotFormat, fmt);
      verify(config.valid);
    }
  }

  function test_screenshot_invalid_falls_back() {
    for (const screenshot of [{save_to_disk: "yes"}, {save_to_disk: 1},
                             {directory: 42}, {directory: ""}, {directory: "   "},
                             {directory: "../etc"}, {directory: "~/../etc"},
                             {directory: "bad\x01dir"},
                             {format: "bmp"}, {format: "PNG"}, {format: 123},
                             {save_to_disk: "bad", directory: "../etc"}]) {
      const config = ConfigModule.parseConfig(JSON.stringify({screenshot: screenshot, bar: {height: 48}}));
      compare(config.screenshotSaveToDisk, true);
      compare(config.screenshotDirectory, "~/Pictures/Screenshots");
      compare(config.screenshotFormat, "png");
      compare(config.height, 48);
      verify(!config.valid);
    }
  }

  function test_frame_defaults() {
    for (const input of ["", "invalid", "{}", '{"frame":{}}', '{"frame":false}', '{"bar":{}}']) {
      const config = ConfigModule.parseConfig(input);
      compare(config.frameStyle, "edge");
      compare(config.frameRadius, 26);
      compare(config.frameBorder, 8);
      compare(config.barLayout, "single");
      compare(config.heightExplicit, false);
    }
  }

  function test_frame_custom_is_valid() {
    const config = ConfigModule.parseConfig('{"frame":{"style":"floating","radius":0,"border":24},"bar":{"layout":"four","height":40}}');
    compare(config.frameStyle, "floating");
    compare(config.frameRadius, 0);
    compare(config.frameBorder, 24);
    compare(config.barLayout, "four");
    compare(config.heightExplicit, true);
    compare(config.height, 40);
    verify(config.valid);
  }

  function test_frame_bounds() {
    const min = ConfigModule.parseConfig('{"frame":{"style":"edge","radius":0,"border":0},"bar":{"layout":"single"}}');
    compare(min.frameRadius, 0);
    compare(min.frameBorder, 0);
    verify(min.valid);

    const max = ConfigModule.parseConfig('{"frame":{"style":"edge","radius":40,"border":24}}');
    compare(max.frameRadius, 40);
    compare(max.frameBorder, 24);
    verify(max.valid);
  }

  function test_frame_invalid_falls_back() {
    for (const frame of [{style: "glass"}, {style: 1},
                         {radius: -1}, {radius: 41}, {radius: 12.5}, {radius: "26"},
                         {border: -1}, {border: 25}, {border: 4.5}, {border: "8"}]) {
      const config = ConfigModule.parseConfig(JSON.stringify({frame: frame, bar: {height: 48}}));
      compare(config.frameStyle, "edge");
      compare(config.frameRadius, 26);
      compare(config.frameBorder, 8);
      compare(config.height, 48);
      compare(config.heightExplicit, true);
      verify(!config.valid);
    }
    for (const bar of [{layout: "two"}, {layout: 4}, {layout: null}]) {
      const config = ConfigModule.parseConfig(JSON.stringify({bar: bar}));
      compare(config.barLayout, "single");
      verify(!config.valid);
    }
  }

  function test_set_config_value_frame_and_layout() {
    let text = "{}";
    let res = ConfigModule.setConfigValue(text, ["frame", "style"], "floating");
    verify(res.ok);
    res = ConfigModule.setConfigValue(res.text, ["frame", "radius"], 16);
    verify(res.ok);
    res = ConfigModule.setConfigValue(res.text, ["frame", "border"], 0);
    verify(res.ok);
    res = ConfigModule.setConfigValue(res.text, ["bar", "layout"], "four");
    verify(res.ok);
    const parsed = ConfigModule.parseConfig(res.text);
    compare(parsed.frameStyle, "floating");
    compare(parsed.frameRadius, 16);
    compare(parsed.frameBorder, 0);
    compare(parsed.barLayout, "four");
    verify(parsed.valid);
  }

  function test_bar_items_defaults_and_custom() {
    const defCfg = ConfigModule.parseConfig("{}");
    compare(defCfg.barItemsSingle.leading[0], "launcher");
    compare(defCfg.barItems.bottom.leading[0], "launcher");
    compare(defCfg.barItems.left.leading.length, 0);
    verify(defCfg.valid);

    const custom = {
      bar: {
        items: {
          single: {
            leading: ["clock", "launcher"],
            center: [],
            trailing: []
          },
          four: {
            right: {
              leading: ["media", "tray"],
              center: [],
              trailing: []
            }
          }
        }
      }
    };
    const parsed = ConfigModule.parseConfig(JSON.stringify(custom));
    verify(parsed.valid);
    compare(parsed.barItemsSingle.leading[0], "clock");
    compare(parsed.barItemsSingle.leading[1], "launcher");
    compare(parsed.barItemsFour.right.leading[0], "media");
    compare(parsed.barItemsFour.left.leading.indexOf("media"), -1);
  }

  function test_bar_items_invalid_falls_back() {
    const bad = ConfigModule.parseConfig('{"bar":{"items":"bad"}}');
    verify(!bad.valid);
    compare(bad.barItemsSingle.leading[0], "launcher");
    compare(bad.barItems.bottom.leading[0], "launcher");
    compare(bad.barItems.left.leading.length, 0);
  }

  function test_set_config_values_batch_bar_items() {
    const res = ConfigModule.setConfigValues('{"theme":"noir"}', [
      { path: ["bar", "items", "single", "leading"], value: ["clock", "launcher"] },
      { path: ["bar", "items", "single", "center"], value: [] },
      { path: ["bar", "items", "single", "trailing"], value: ["settings", "session"] }
    ]);
    verify(res.ok);
    const parsed = ConfigModule.parseConfig(res.text);
    verify(parsed.valid);
    compare(parsed.theme, "noir");
    compare(parsed.barItemsSingle.leading[0], "clock");
    compare(parsed.barItemsSingle.leading[1], "launcher");
    compare(parsed.barItemsSingle.center.length, 0);
    compare(parsed.barItemsSingle.trailing[0], "settings");
    compare(parsed.barItemsSingle.trailing[1], "session");

    const bad = ConfigModule.setConfigValues('{"theme":"noir"}', [
      { path: ["bar", "items", "single", "leading"], value: {} }
    ]);
    verify(!bad.ok);
    compare(bad.text, '{"theme":"noir"}');
  }

  function test_widgets_plugins_parse_and_validate() {
    const defCfg = ConfigModule.parseConfig("{}");
    verify(defCfg.valid);
    compare(defCfg.widgetsPlugins.length, 0);
    const one = ConfigModule.parseConfig('{"widgets":{"plugins":["local.cava"]}}');
    verify(one.valid);
    compare(one.widgetsPlugins, ["local.cava"]);
    const badRoot = ConfigModule.parseConfig('{"widgets":{"plugins":"local.cava"}}');
    verify(!badRoot.valid);
    compare(badRoot.widgetsPlugins.length, 0);
    const badItem = ConfigModule.parseConfig('{"widgets":{"plugins":["nope"]}}');
    verify(!badItem.valid);
    compare(badItem.widgetsPlugins.length, 0);
  }

  function test_set_config_value_plugin_layout_path() {
    const res = ConfigModule.setConfigValue("{}", ["widgets", "layout", "local.cava", "monitor"], "DP-1");
    verify(res.ok);
    const parsed = ConfigModule.parseConfig(res.text);
    verify(parsed.valid);
    compare(parsed.widgetLayout["local.cava"].monitor, "DP-1");
    // A non-id segment still writes (the segment rule passes); the
    // parser ignores it so it never places a card.
    const other = ConfigModule.setConfigValue("{}", ["widgets", "layout", "nope", "monitor"], "DP-1");
    verify(other.ok);
    verify(!("nope" in ConfigModule.parseConfig(other.text).widgetLayout));
    const badLeaf = ConfigModule.setConfigValue("{}", ["widgets", "layout", "local.cava", "bogus!"], 1);
    verify(!badLeaf.ok);
  }

  function test_widget_layout_plugin_entries() {
    const parsed = ConfigModule.parseConfig('{"widgets":{"layout":{"local.cava":{"monitor":"DP-1","x":10,"y":20}}}}');
    verify(parsed.valid);
    compare(parsed.widgetLayout["local.cava"].monitor, "DP-1");
    compare(parsed.widgetLayout["local.cava"].x, 10);
    const bad = ConfigModule.parseConfig('{"widgets":{"layout":{"local.cava":{"monitor":"DP-1","x":"left","y":20}}}}');
    verify(!bad.valid);
    compare(bad.widgetLayout["local.cava"].x, 32);
    const ignored = ConfigModule.parseConfig('{"widgets":{"layout":{"typo!key":{"monitor":"","x":1,"y":1}}}}');
    verify(ignored.valid);
    verify(!("typo!key" in ignored.widgetLayout));
    verify(ignored.widgetLayout.clock.x, 32);
  }

  function test_bar_hidden_items_parse_and_validate() {
    const defCfg = ConfigModule.parseConfig("{}");
    verify(defCfg.valid);
    compare(defCfg.barHiddenItems.length, 0);

    const custom = ConfigModule.parseConfig('{"bar":{"hidden_items":["weather","ai","weather"]}}');
    verify(custom.valid);
    compare(custom.barHiddenItems.length, 2);
    compare(custom.barHiddenItems[0], "weather");
    compare(custom.barHiddenItems[1], "local.ai-usage");

    const invalidType = ConfigModule.parseConfig('{"bar":{"hidden_items":"weather"}}');
    verify(!invalidType.valid);
    compare(invalidType.barHiddenItems.length, 0);

    const invalidItem = ConfigModule.parseConfig('{"bar":{"hidden_items":["unknown_item"]}}');
    verify(!invalidItem.valid);
    compare(invalidItem.barHiddenItems.length, 0);
  }

  function test_bar_monitor_parse_and_validate() {
    const defCfg = ConfigModule.parseConfig("{}");
    verify(defCfg.valid);
    compare(defCfg.barMonitor, "");

    const custom = ConfigModule.parseConfig('{"bar":{"monitor":"DP-1"}}');
    verify(custom.valid);
    compare(custom.barMonitor, "DP-1");

    const invalidType = ConfigModule.parseConfig('{"bar":{"monitor":123}}');
    verify(!invalidType.valid);
    compare(invalidType.barMonitor, "");
  }

  function test_bar_opacity_parse_and_validate() {
    const defCfg = ConfigModule.parseConfig("{}");
    verify(defCfg.valid);
    compare(defCfg.barOpacity, 1);

    const custom = ConfigModule.parseConfig('{"bar":{"opacity":0.75}}');
    verify(custom.valid);
    compare(custom.barOpacity, 0.75);

    for (const bad of [-0.1, 1.5, "half", null]) {
      const res = ConfigModule.parseConfig(JSON.stringify({ bar: { opacity: bad } }));
      verify(!res.valid);
      compare(res.barOpacity, 1);
    }
  }

  function test_power_defaults_and_validation() {
    const defCfg = ConfigModule.parseConfig("{}");
    verify(defCfg.valid);
    compare(defCfg.powerLockOnIdle, false);
    compare(defCfg.powerLockAfterMinutes, 15);
    compare(defCfg.powerHibernateOnIdle, false);
    compare(defCfg.powerHibernateAfterMinutes, 30);

    const earlyEmpty = ConfigModule.parseConfig("");
    verify(!earlyEmpty.valid);
    compare(earlyEmpty.powerLockOnIdle, false);
    compare(earlyEmpty.powerLockAfterMinutes, 15);
    compare(earlyEmpty.powerHibernateOnIdle, false);
    compare(earlyEmpty.powerHibernateAfterMinutes, 30);

    const custom = ConfigModule.parseConfig(JSON.stringify({
      power: { lock_on_idle: true, lock_after_minutes: 20, hibernate_on_idle: true, hibernate_after_minutes: 15 }
    }));
    verify(custom.valid);
    compare(custom.powerLockOnIdle, true);
    compare(custom.powerLockAfterMinutes, 20);
    compare(custom.powerHibernateOnIdle, true);
    compare(custom.powerHibernateAfterMinutes, 15);

    const minBound = ConfigModule.parseConfig('{"power":{"lock_after_minutes":1,"hibernate_after_minutes":1}}');
    verify(minBound.valid);
    compare(minBound.powerLockAfterMinutes, 1);
    compare(minBound.powerHibernateAfterMinutes, 1);

    const maxBound = ConfigModule.parseConfig('{"power":{"lock_after_minutes":1440,"hibernate_after_minutes":1440}}');
    verify(maxBound.valid);
    compare(maxBound.powerLockAfterMinutes, 1440);
    compare(maxBound.powerHibernateAfterMinutes, 1440);

    const badSection = ConfigModule.parseConfig('{"power":"yes","bar":{"height":40}}');
    verify(!badSection.valid);
    compare(badSection.powerLockOnIdle, false);
    compare(badSection.powerLockAfterMinutes, 15);
    compare(badSection.powerHibernateOnIdle, false);
    compare(badSection.powerHibernateAfterMinutes, 30);
    compare(badSection.height, 40);

    for (const badBool of ["true", 1, null]) {
      const resLock = ConfigModule.parseConfig(JSON.stringify({ power: { lock_on_idle: badBool } }));
      verify(!resLock.valid);
      compare(resLock.powerLockOnIdle, false);
      compare(resLock.powerLockAfterMinutes, 15);

      const res = ConfigModule.parseConfig(JSON.stringify({ power: { hibernate_on_idle: badBool } }));
      verify(!res.valid);
      compare(res.powerHibernateOnIdle, false);
      compare(res.powerHibernateAfterMinutes, 30);
    }

    for (const badMinutes of [0, -5, 1441, 15.5, "30", null]) {
      const resLock = ConfigModule.parseConfig(JSON.stringify({ power: { lock_after_minutes: badMinutes } }));
      verify(!resLock.valid);
      compare(resLock.powerLockAfterMinutes, 15);

      const res = ConfigModule.parseConfig(JSON.stringify({ power: { hibernate_after_minutes: badMinutes } }));
      verify(!res.valid);
      compare(res.powerHibernateAfterMinutes, 30);
    }
  }

  function test_battery_defaults() {
    for (const input of ["", "invalid", "{}", '{"battery":{}}']) {
      const config = ConfigModule.parseConfig(input);
      compare(config.batteryLowWarning, 15);
      compare(config.batteryDefaultProfile, "balanced");
    }
    const def = ConfigModule.parseConfig('{"battery":{"low_warning":30,"default_profile":"saver"}}');
    compare(def.batteryLowWarning, 30);
    compare(def.batteryDefaultProfile, "saver");
    verify(def.valid);
  }

  function test_battery_low_warning_validation() {
    for (const bad of [4, 51, 15.5, "30", null]) {
      const res = ConfigModule.parseConfig(JSON.stringify({ battery: { low_warning: bad, default_profile: "saver" } }));
      verify(!res.valid);
      compare(res.batteryLowWarning, 15);
      compare(res.batteryDefaultProfile, "saver");
    }
  }

  function test_battery_default_profile_validation() {
    for (const bad of ["turbo", 42, null]) {
      const res = ConfigModule.parseConfig(JSON.stringify({ battery: { low_warning: 30, default_profile: bad } }));
      verify(!res.valid);
      compare(res.batteryLowWarning, 30);
      compare(res.batteryDefaultProfile, "balanced");
    }
  }

  function test_battery_section_not_object() {
    for (const bad of [false, "yes", []]) {
      const res = ConfigModule.parseConfig(JSON.stringify({ battery: bad, bar: { height: 40 } }));
      verify(!res.valid);
      compare(res.batteryLowWarning, 15);
      compare(res.batteryDefaultProfile, "balanced");
      compare(res.height, 40);
    }
  }

  function test_system_display_defaults() {
    for (const input of ["", "invalid", "{}", '{"system":{}}', '{"system":false}']) {
      const config = ConfigModule.parseConfig(input);
      compare(config.systemDiskMount, "/");
      compare(config.systemDiskMode, "percent");
      compare(config.systemCardsCpu, true);
      compare(config.systemCardsMemory, true);
      compare(config.systemCardsNetwork, true);
      compare(config.systemCardsDisk, true);
    }
  }

  function test_system_display_validation() {
    const config = ConfigModule.parseConfig('{"system":{"disk":{"mount":"/home","mode":"free"},"cards":{"cpu":false,"disk":0}}}');
    verify(!config.valid);
    compare(config.systemDiskMount, "/home");
    compare(config.systemDiskMode, "free");
    compare(config.systemCardsCpu, false);
    compare(config.systemCardsDisk, true);
    compare(ConfigModule.parseConfig('{"system":{"disk":{"mode":"other"}}}').systemDiskMode, "percent");
    compare(ConfigModule.parseConfig('{"system":{"disk":{"mount":"relative"}}}').systemDiskMount, "/");
    verify(ConfigModule.parseConfig('{"system":{"disk":{"mount":"/home"}}}').valid);
  }

  function test_osd_defaults() {
    for (const input of ["", "invalid", "{}", '{"osd":{}}', '{"osd":false}']) {
      const config = ConfigModule.parseConfig(input);
      compare(config.osdPosition, "bottom");
    }
    verify(ConfigModule.parseConfig("{}").valid);
    verify(!ConfigModule.parseConfig('{"osd":false}').valid);
  }

  function test_osd_position_valid() {
    for (const position of ["top", "center", "bottom"]) {
      const config = ConfigModule.parseConfig(JSON.stringify({ osd: { position: position } }));
      compare(config.osdPosition, position);
      verify(config.valid);
    }
  }

  function test_osd_position_invalid_falls_back() {
    for (const position of ["left", "", 42, null]) {
      const config = ConfigModule.parseConfig(JSON.stringify({ osd: { position: position } }));
      compare(config.osdPosition, "bottom");
      verify(!config.valid);
    }
  }

  function test_visualizer_defaults() {
    for (const input of ["", "invalid", "{}", '{"media":{}}', '{"media":{"visualizer":{}}}', '{"media":false}']) {
      const config = ConfigModule.parseConfig(input);
      compare(config.visualizerEnabled, false);
      compare(config.visualizerBar, true);
      compare(config.visualizerPanel, true);
      compare(config.visualizerWidget, true);
      compare(config.visualizerIntensity, 100);
      compare(config.visualizerColor, "accent");
      compare(config.visualizerShape, "bars");
    }
    verify(ConfigModule.parseConfig("{}").valid);
  }

  function test_visualizer_style_valid() {
    const config = ConfigModule.parseConfig('{"media":{"visualizer":{"color":"foreground","shape":"line"}}}');
    compare(config.visualizerColor, "foreground");
    compare(config.visualizerShape, "line");
    verify(config.valid);
    compare(ConfigModule.parseConfig('{"media":{"visualizer":{"color":"secondary"}}}').visualizerColor, "secondary");
  }

  function test_visualizer_style_invalid_falls_back() {
    for (const viz of [{ color: "red" }, { color: 42 }, { shape: "dots" }, { shape: "" }]) {
      const res = ConfigModule.parseConfig(JSON.stringify({ media: { visualizer: viz }, bar: { height: 40 } }));
      verify(!res.valid);
      compare(res.visualizerColor, "accent");
      compare(res.visualizerShape, "bars");
      compare(res.height, 40);
    }
  }

  function test_visualizer_valid() {
    const config = ConfigModule.parseConfig('{"media":{"visualizer":{"enabled":true,"bar":false,"panel":true,"intensity":150}}}');
    compare(config.visualizerEnabled, true);
    compare(config.visualizerBar, false);
    compare(config.visualizerPanel, true);
    compare(config.visualizerWidget, true);
    compare(config.visualizerIntensity, 150);
    verify(config.valid);
    const off = ConfigModule.parseConfig('{"media":{"visualizer":{"widget":false}}}');
    compare(off.visualizerWidget, false);
    verify(off.valid);
  }

  function test_visualizer_invalid_fields_fall_back() {
    for (const viz of [{enabled: "yes"}, {bar: 1}, {panel: null}, {widget: "yes"}, {intensity: 55},
                       {intensity: 49}, {intensity: 201}, {intensity: "100"}, {intensity: 100.5}]) {
      const res = ConfigModule.parseConfig(JSON.stringify({ media: { visualizer: viz }, bar: { height: 40 } }));
      verify(!res.valid);
      compare(res.visualizerEnabled, false);
      compare(res.visualizerBar, true);
      compare(res.visualizerPanel, true);
      compare(res.visualizerWidget, true);
      compare(res.visualizerIntensity, 100);
      compare(res.height, 40);
    }
    const good = ConfigModule.parseConfig('{"media":{"visualizer":{"enabled":true,"bar":false,"panel":false,"intensity":200}}}');
    verify(good.valid);
    compare(good.visualizerBar, false);
    compare(good.visualizerPanel, false);
    compare(good.visualizerIntensity, 200);
  }

  function test_visualizer_section_not_object() {
    for (const bad of [false, "yes", []]) {
      const res = ConfigModule.parseConfig(JSON.stringify({ media: { visualizer: bad }, bar: { height: 40 } }));
      verify(!res.valid);
      compare(res.visualizerEnabled, false);
      compare(res.visualizerBar, true);
      compare(res.visualizerPanel, true);
      compare(res.visualizerIntensity, 100);
      compare(res.height, 40);
    }
  }

  function test_set_config_value_visualizer_round_trip() {
    const start = JSON.stringify({ bar: { height: 40 } });
    const first = ConfigModule.setConfigValue(start, ["media", "visualizer", "enabled"], true);
    verify(first.ok);
    const second = ConfigModule.setConfigValue(first.text, ["media", "visualizer", "intensity"], 150);
    verify(second.ok);
    const third = ConfigModule.setConfigValue(second.text, ["media", "visualizer", "shape"], "line");
    verify(third.ok);
    const parsed = ConfigModule.parseConfig(third.text);
    verify(parsed.valid);
    compare(parsed.visualizerEnabled, true);
    compare(parsed.visualizerIntensity, 150);
    compare(parsed.visualizerBar, true);
    compare(parsed.visualizerPanel, true);
    compare(parsed.visualizerShape, "line");
    compare(parsed.visualizerColor, "accent");
    compare(parsed.height, 40);
  }

  function test_set_config_value_power_preserves_other_keys() {
    const start = JSON.stringify({ bar: { height: 40 }, theme: "noir" });
    const first = ConfigModule.setConfigValue(start, ["power", "hibernate_on_idle"], true);
    verify(first.ok);
    const second = ConfigModule.setConfigValue(first.text, ["power", "hibernate_after_minutes"], 45);
    verify(second.ok);
    const third = ConfigModule.setConfigValue(second.text, ["power", "lock_on_idle"], true);
    verify(third.ok);
    const fourth = ConfigModule.setConfigValue(third.text, ["power", "lock_after_minutes"], 20);
    verify(fourth.ok);
    const parsed = ConfigModule.parseConfig(fourth.text);
    verify(parsed.valid);
    compare(parsed.height, 40);
    compare(parsed.theme, "noir");
    compare(parsed.powerHibernateOnIdle, true);
    compare(parsed.powerHibernateAfterMinutes, 45);
    compare(parsed.powerLockOnIdle, true);
    compare(parsed.powerLockAfterMinutes, 20);
  }

  function test_plugins_enabled_defaults() {
    for (const input of ["", "invalid", "{}", '{"plugins":{}}', '{"plugins":{"enabled":{}}}', '{"plugins":false}']) {
      const config = ConfigModule.parseConfig(input);
      compare(Object.keys(config.pluginsEnabled).length, input === '{"plugins":false}' ? 0 : 0);
    }
    verify(ConfigModule.parseConfig("{}").valid);
    verify(!ConfigModule.parseConfig('{"plugins":false}').valid);
  }

  function test_plugins_enabled_round_trip() {
    const config = ConfigModule.parseConfig('{"plugins":{"enabled":{"weather":false,"local.counter":true}}}');
    verify(config.valid);
    compare(config.pluginsEnabled.weather, false);
    compare(config.pluginsEnabled["local.counter"], true);
  }

  function test_plugins_unknown_kept_invalid_rejected() {
    const config = ConfigModule.parseConfig('{"plugins":{"enabled":{"local.gone":true,"../x":true}}}');
    verify(!config.valid);
    compare(config.pluginsEnabled["local.gone"], true);
    verify(!("../x" in config.pluginsEnabled));
    const badType = ConfigModule.parseConfig('{"plugins":{"enabled":{"weather":"yes"}},"bar":{"height":48}}');
    verify(!badType.valid);
    compare(badType.height, 48);
    verify(!("weather" in badType.pluginsEnabled));
  }

  function test_set_plugin_toggle_literal_dot_key() {
    const first = ConfigModule.setConfigValue("{}", ["plugins", "enabled", "weather"], false);
    verify(first.ok);
    const second = ConfigModule.setConfigValue(first.text, ["plugins", "enabled", "local.counter"], true);
    verify(second.ok);
    const parsed = ConfigModule.parseConfig(second.text);
    verify(parsed.valid);
    compare(parsed.pluginsEnabled.weather, false);
    compare(parsed.pluginsEnabled["local.counter"], true);
    const badValue = ConfigModule.setConfigValue("{}", ["plugins", "enabled", "weather"], "yes");
    verify(!badValue.ok);
    const badKey = ConfigModule.setConfigValue("{}", ["plugins", "enabled", "../x"], true);
    verify(!badKey.ok);
    const badPath = ConfigModule.setConfigValue("{}", ["plugins", "enabled", "local.counter", "x"], true);
    verify(!badPath.ok);
  }

  function test_builtin_widget_settings() {
    const defaults = ConfigModule.parseConfig("{}");
    compare(defaults.widgetSettings.clock, { format: "auto", showDate: true, showSeconds: false, fontSize: 44 });
    compare(defaults.widgetSettings.weather, { units: "auto", showLocation: true, showCondition: true, showRange: true, showHourly: false, fontSize: 32 });
    const entries = [
      { path: ["widgets", "settings", "clock", "format"], value: "24h" },
      { path: ["widgets", "settings", "clock", "showSeconds"], value: true },
      { path: ["widgets", "settings", "clock", "showDate"], value: false },
      { path: ["widgets", "settings", "clock", "fontSize"], value: 52 },
      { path: ["widgets", "settings", "weather", "units"], value: "imperial" },
      { path: ["widgets", "settings", "weather", "showLocation"], value: false },
      { path: ["widgets", "settings", "weather", "showCondition"], value: false },
      { path: ["widgets", "settings", "weather", "showRange"], value: false },
      { path: ["widgets", "settings", "weather", "showHourly"], value: true },
      { path: ["widgets", "settings", "weather", "fontSize"], value: 40 }
    ];
    const saved = ConfigModule.setConfigValues("{}", entries);
    verify(saved.ok);
    const config = ConfigModule.parseConfig(saved.text);
    verify(config.valid);
    compare(config.widgetSettings.clock, { format: "24h", showDate: false, showSeconds: true, fontSize: 52 });
    compare(config.widgetSettings.weather, { units: "imperial", showLocation: false, showCondition: false, showRange: false, showHourly: true, fontSize: 40 });
    compare(config.weatherUnits, defaults.weatherUnits);
    const invalid = ConfigModule.parseConfig('{"widgets":{"settings":{"clock":{"fontSize":500,"showDate":"yes"},"weather":{"units":"kelvin"}}}}');
    verify(!invalid.valid);
    compare(invalid.widgetSettings.clock, defaults.widgetSettings.clock);
    compare(invalid.widgetSettings.weather, defaults.widgetSettings.weather);
    verify(!ConfigModule.parseConfig('{"widgets":{"settings":false}}').valid);
    verify(!ConfigModule.setConfigValue("{}", ["widgets","settings","clock","fontSize"], 500).ok);
    verify(!ConfigModule.setConfigValue("{}", ["widgets","settings","weather","unknown"], true).ok);
  }

  function test_widget_size_defaults() {
    for (const input of ["{}", '{"widgets":{}}']) {
      const config = ConfigModule.parseConfig(input);
      verify(config.valid);
      compare(config.widgetLayout.clock, { monitor: "", x: 32, y: 86, width: 320, height: 114, docked: false, dockOrder: 0 });
      compare(config.widgetLayout.system, { monitor: "", x: 376, y: 86, width: 336, height: 144, docked: false, dockOrder: 0 });
      compare(config.widgetLayout.weather, { monitor: "", x: 32, y: 282, width: 320, height: 120, docked: false, dockOrder: 0 });
      compare(config.widgetLayout.calendar, { monitor: "", x: 736, y: 86, width: 320, height: 264, docked: false, dockOrder: 0 });
      compare(config.widgetLayout.music, { monitor: "", x: 1080, y: 86, width: 340, height: 224, docked: false, dockOrder: 0 });
      compare(config.widgetStyle.clock, { background: "solid", opacity: 0.6, scale: 1 });
      compare(config.widgetStyle.music, { background: "solid", opacity: 0.6, scale: 1 });
    }
  }

  function test_widget_size_values() {
    const config = ConfigModule.parseConfig('{"widgets":{"layout":{"music":{"width":400,"height":300}}}}');
    verify(config.valid);
    compare(config.widgetLayout.music.width, 400);
    compare(config.widgetLayout.music.height, 300);
    compare(config.widgetLayout.music.x, 1080);
    const large = ConfigModule.parseConfig('{"widgets":{"layout":{"music":{"width":1800,"height":1000},"local.cava":{"width":1200,"height":900}}}}');
    verify(large.valid);
    compare(large.widgetLayout.music.width, 1800);
    compare(large.widgetLayout.music.height, 1000);
    compare(large.widgetLayout["local.cava"].width, 1200);
    compare(large.widgetLayout["local.cava"].height, 900);
    const bad = ConfigModule.parseConfig('{"widgets":{"layout":{"music":{"width":299}}}}');
    verify(!bad.valid);
    compare(bad.widgetLayout.music.width, 340);
    const badType = ConfigModule.parseConfig('{"widgets":{"layout":{"clock":{"height":"tall"}}}}');
    verify(!badType.valid);
    compare(badType.widgetLayout.clock.height, 114);
  }

  function test_widget_style_values() {
    const config = ConfigModule.parseConfig('{"widgets":{"style":{"clock":{"background":"translucent","opacity":0.5,"scale":1.25}}}}');
    verify(config.valid);
    compare(config.widgetStyle.clock, { background: "translucent", opacity: 0.5, scale: 1.25 });
    for (const raw of ['{"background":"glass"}', '{"opacity":0.1}', '{"opacity":2}', '{"scale":3}', '{"scale":"big"}']) {
      const bad = ConfigModule.parseConfig('{"widgets":{"style":{"clock":' + raw + "}}}");
      verify(!bad.valid);
      compare(bad.widgetStyle.clock, { background: "solid", opacity: 0.6, scale: 1 });
    }
  }

  function test_widget_plugin_size_and_style() {
    const config = ConfigModule.parseConfig('{"widgets":{"layout":{"local.cava":{"monitor":"","x":10,"y":20,"width":400,"height":240}},"style":{"local.cava":{"background":"none","opacity":0.6,"scale":1.5}}}}');
    verify(config.valid);
    compare(config.widgetLayout["local.cava"], { monitor: "", x: 10, y: 20, width: 400, height: 240, docked: false, dockOrder: 0 });
    compare(config.widgetStyle["local.cava"], { background: "none", opacity: 0.6, scale: 1.5 });
    // Without saved keys the plugin card carries no size and the default style.
    const bare = ConfigModule.parseConfig('{"widgets":{"layout":{"local.cava":{"monitor":"","x":10,"y":20}}}}');
    verify(bare.valid);
    verify(!("width" in bare.widgetLayout["local.cava"]));
    verify(!("height" in bare.widgetLayout["local.cava"]));
  }

  function test_set_config_value_widget_style_path() {
    const res = ConfigModule.setConfigValue("{}", ["widgets", "style", "local.cava", "background"], "translucent");
    verify(res.ok);
    const parsed = ConfigModule.parseConfig(res.text);
    verify(parsed.valid);
    compare(parsed.widgetStyle["local.cava"].background, "translucent");
    const builtin = ConfigModule.setConfigValue("{}", ["widgets", "style", "clock", "scale"], 1.25);
    verify(builtin.ok);
    verify(ConfigModule.parseConfig(builtin.text).valid);
    const badLeaf = ConfigModule.setConfigValue("{}", ["widgets", "style", "clock", "tint"], "red");
    verify(!badLeaf.ok);
    const badLayoutLeaf = ConfigModule.setConfigValue("{}", ["widgets", "layout", "clock", "tint"], 1);
    verify(!badLayoutLeaf.ok);
  }

  function test_widget_sidebar_edge_defaults() {
    for (const input of ["", "invalid", "{}", '{"widgets":{}}', '{"widgets":{"sidebar":{}}}']) {
      compare(ConfigModule.parseConfig(input).widgetSidebarEdge, "right");
    }
    for (const input of ["{}", '{"widgets":{}}', '{"widgets":{"sidebar":{}}}']) {
      verify(ConfigModule.parseConfig(input).valid);
    }
  }

  function test_widget_sidebar_edge_values() {
    const left = ConfigModule.parseConfig('{"widgets":{"sidebar":{"edge":"left"}}}');
    compare(left.widgetSidebarEdge, "left");
    verify(left.valid);
    for (const edge of ["top", "RIGHT", "", 42, null]) {
      const bad = ConfigModule.parseConfig(JSON.stringify({ widgets: { sidebar: { edge: edge } } }));
      compare(bad.widgetSidebarEdge, "right");
      verify(!bad.valid);
    }
    const badSection = ConfigModule.parseConfig('{"widgets":{"sidebar":false}}');
    compare(badSection.widgetSidebarEdge, "right");
    verify(!badSection.valid);
  }

  function test_settings_presentation_defaults() {
    for (const input of ["", "invalid", "{}", '{"settings":{}}']) {
      compare(ConfigModule.parseConfig(input).settingsPresentation, "panel");
    }
    for (const input of ["{}", '{"settings":{}}']) {
      verify(ConfigModule.parseConfig(input).valid);
    }
  }

  function test_settings_presentation_values() {
    const win = ConfigModule.parseConfig('{"settings":{"presentation":"window"}}');
    compare(win.settingsPresentation, "window");
    verify(win.valid);
    const panel = ConfigModule.parseConfig('{"settings":{"presentation":"panel"}}');
    compare(panel.settingsPresentation, "panel");
    verify(panel.valid);
    for (const presentation of ["popup", "WINDOW", "", 42, null]) {
      const bad = ConfigModule.parseConfig(JSON.stringify({ settings: { presentation: presentation } }));
      compare(bad.settingsPresentation, "panel");
      verify(!bad.valid);
    }
    const badSection = ConfigModule.parseConfig('{"settings":false}');
    compare(badSection.settingsPresentation, "panel");
    verify(!badSection.valid);
  }

  function test_settings_presentation_path() {
    const res = ConfigModule.setConfigValue("{}", ["settings", "presentation"], "window");
    verify(res.ok);
    const parsed = ConfigModule.parseConfig(res.text);
    verify(parsed.valid);
    compare(parsed.settingsPresentation, "window");
  }

  function test_set_null_removes_leaf() {
    const res = ConfigModule.setConfigValue('{"bar":{"height":48}}', ["bar", "height"], null);
    verify(res.ok);
    compare(res.text, "{\n  \"bar\": {}\n}\n");
    const parsed = ConfigModule.parseConfig(res.text);
    verify(parsed.valid);
    compare(parsed.height, 34);
  }

  function test_set_null_missing_key_ok() {
    const res = ConfigModule.setConfigValue("{}", ["widgets", "sidebar", "edge"], null);
    verify(res.ok);
    verify(ConfigModule.parseConfig(res.text).valid);
    const empty = ConfigModule.setConfigValue("", ["bar", "height"], null);
    verify(empty.ok);
  }

  function test_set_null_non_object_fails() {
    verify(!ConfigModule.setConfigValue('{"bar":false}', ["bar", "height"], null).ok);
    const section = ConfigModule.setConfigValue('{"bar":false}', ["bar"], null);
    verify(section.ok);
    verify(ConfigModule.parseConfig(section.text).valid);
  }

  function test_set_null_style_leaf_restores_default() {
    const res = ConfigModule.setConfigValue(
      '{"widgets":{"style":{"clock":{"opacity":0.9}}}}', ["widgets", "style", "clock", "opacity"], null);
    verify(res.ok);
    const parsed = ConfigModule.parseConfig(res.text);
    verify(parsed.valid);
    compare(parsed.widgetStyle.clock.opacity, 0.6);
  }

  function test_set_null_layout_size_restores_default() {
    const res = ConfigModule.setConfigValue(
      '{"widgets":{"layout":{"clock":{"width":400}}}}', ["widgets", "layout", "clock", "width"], null);
    verify(res.ok);
    const parsed = ConfigModule.parseConfig(res.text);
    verify(parsed.valid);
    compare(parsed.widgetLayout.clock.width, 320);
  }

  function test_widget_sidebar_edge_path() {
    const res = ConfigModule.setConfigValue("{}", ["widgets", "sidebar", "edge"], "left");
    verify(res.ok);
    const parsed = ConfigModule.parseConfig(res.text);
    verify(parsed.valid);
    compare(parsed.widgetSidebarEdge, "left");
    verify(!ConfigModule.setConfigValue("{}", ["widgets", "sidebar", "side"], "left").ok);
    verify(!ConfigModule.setConfigValue("{}", ["widgets", "sidebar", "edge", "extra"], "left").ok);
  }

  function test_widget_layout_docked_values() {
    const config = ConfigModule.parseConfig('{"widgets":{"layout":{"music":{"docked":true,"dock_order":3}}}}');
    verify(config.valid);
    compare(config.widgetLayout.music.docked, true);
    compare(config.widgetLayout.music.dockOrder, 3);
    for (const order of ["3", 3.5, -1, 1000, null]) {
      const bad = ConfigModule.parseConfig(JSON.stringify({ widgets: { layout: { music: { dock_order: order } } } }));
      compare(bad.widgetLayout.music.dockOrder, 0);
      verify(!bad.valid);
    }
    const badDocked = ConfigModule.parseConfig('{"widgets":{"layout":{"music":{"docked":"yes"}}}}');
    compare(badDocked.widgetLayout.music.docked, false);
    verify(!badDocked.valid);
  }

  function test_set_config_value_widget_dock_path() {
    const docked = ConfigModule.setConfigValue("{}", ["widgets", "layout", "music", "docked"], true);
    verify(docked.ok);
    verify(ConfigModule.parseConfig(docked.text).valid);
    const order = ConfigModule.setConfigValue("{}", ["widgets", "layout", "music", "dock_order"], 3);
    verify(order.ok);
    verify(ConfigModule.parseConfig(order.text).valid);
    const plugin = ConfigModule.setConfigValue("{}", ["widgets", "layout", "local.cava", "docked"], true);
    verify(plugin.ok);
    verify(ConfigModule.parseConfig(plugin.text).valid);
  }

  function test_bar_clock_settings() {
    const def = ConfigModule.parseConfig("{}");
    compare(def.barClockFormat, "auto");
    compare(def.barClockShowDate, true);
    compare(def.barClockShowSeconds, false);
    compare(def.barClockCustomFormat, "");
    verify(def.valid);

    const custom = ConfigModule.parseConfig('{"bar":{"clock_format":"24h","clock_show_date":false,"clock_show_seconds":true,"clock_custom_format":"HH:mm DD/MM/YYYY"}}');
    compare(custom.barClockFormat, "24h");
    compare(custom.barClockShowDate, false);
    compare(custom.barClockShowSeconds, true);
    compare(custom.barClockCustomFormat, "HH:mm DD/MM/YYYY");
    verify(custom.valid);

    const bad = ConfigModule.parseConfig('{"bar":{"clock_format":"99h","clock_show_date":"yes"}}');
    compare(bad.barClockFormat, "auto");
    compare(bad.barClockShowDate, true);
    verify(!bad.valid);
  }

  function test_wallpaper_engine_defaults_and_validation() {
    const def = ConfigModule.parseConfig("{}");
    compare(def.wallpaperEngine, "daemon");
    verify(def.valid);

    for (const engine of ["daemon", "qt"]) {
      const ok = ConfigModule.parseConfig('{"wallpaper":{"engine":"' + engine + '"}}');
      compare(ok.wallpaperEngine, engine);
      verify(ok.valid);
    }

    for (const engine of ['"gpu"', '"QT"', "1", "null", "[]"]) {
      const bad = ConfigModule.parseConfig('{"wallpaper":{"engine":' + engine + '},"bar":{"height":48}}');
      compare(bad.wallpaperEngine, "daemon");
      compare(bad.height, 48);
      verify(!bad.valid);
    }
  }

  function test_wallpaper_keybind_defaults_and_validation() {
    const def = ConfigModule.parseConfig("{}");
    compare(def.wallpaperKeybind, "");
    verify(def.valid);

    const ok = ConfigModule.parseConfig('{"wallpaper":{"keybind":"Super+Shift+B"}}');
    compare(ok.wallpaperKeybind, "Super+Shift+B");
    verify(ok.valid);

    for (const badVal of [42, null, [], "Super\nB", "x".repeat(65)]) {
      const bad = ConfigModule.parseConfig(JSON.stringify({ wallpaper: { keybind: badVal }, bar: { height: 48 } }));
      compare(bad.wallpaperKeybind, "");
      compare(bad.height, 48);
      verify(!bad.valid);
    }
  }

  function test_wallpaper_fit_defaults_and_validation() {
    const def = ConfigModule.parseConfig("{}");
    compare(def.wallpaperFit, "fill");
    verify(def.valid);

    for (const fit of ["fill", "fit", "center", "tile"]) {
      const ok = ConfigModule.parseConfig('{"wallpaper":{"fit":"' + fit + '"}}');
      compare(ok.wallpaperFit, fit);
      verify(ok.valid);
    }

    for (const fit of ['"cover"', '"FILL"', "42", "null", "[]"]) {
      const bad = ConfigModule.parseConfig('{"wallpaper":{"fit":' + fit + '},"bar":{"height":48}}');
      compare(bad.wallpaperFit, "fill");
      compare(bad.height, 48);
      verify(!bad.valid);
    }
  }

  function test_profile_defaults_and_validation() {
    const def = ConfigModule.parseConfig("{}");
    compare(def.profileName, "");
    compare(def.profileAvatar, "");
    verify(def.valid);

    const named = ConfigModule.parseConfig('{"profile":{"name":"  Ada  "}}');
    compare(named.profileName, "Ada");
    verify(named.valid);

    const avatar = ConfigModule.parseConfig('{"profile":{"avatar":"~/Pictures/avatar.png"}}');
    compare(avatar.profileAvatar, "~/Pictures/avatar.png");
    verify(avatar.valid);

    const abs = ConfigModule.parseConfig('{"profile":{"avatar":"/tmp/a.JPG"}}');
    compare(abs.profileAvatar, "/tmp/a.JPG");
    verify(abs.valid);

    const longName = new Array(66).join("x");
    for (const name of [longName, "a\nb", "ab", 42, null, [], {}]) {
      const bad = ConfigModule.parseConfig(JSON.stringify({profile: {name: name}, bar: {height: 48}}));
      compare(bad.profileName, "");
      compare(bad.height, 48);
      verify(!bad.valid);
    }

    for (const path of ["relative/avatar.png", "~/../etc/avatar.png", "~/avatar.txt",
                        "~/avatar.svg", "a\nd.png", 42, null, [], {},
                        "x".repeat(4097)]) {
      const bad = ConfigModule.parseConfig(JSON.stringify({profile: {avatar: path}, bar: {height: 48}}));
      compare(bad.profileAvatar, "");
      compare(bad.height, 48);
      verify(!bad.valid);
    }
  }

  function test_keybinds_defaults_and_validation() {
    const def = ConfigModule.parseConfig("{}");
    compare(def.widgetSidebarKeybind, "");
    compare(def.launcherKeybind, "");
    verify(def.valid);

    const ok = ConfigModule.parseConfig('{"widgets":{"sidebar":{"keybind":"Super+Shift+W"}},"launcher":{"keybind":"Super+Space"}}');
    compare(ok.widgetSidebarKeybind, "Super+Shift+W");
    compare(ok.launcherKeybind, "Super+Space");
    verify(ok.valid);

    for (const badVal of [42, null, [], "Super\nSpace", "x".repeat(65)]) {
      const badSidebar = ConfigModule.parseConfig(JSON.stringify({ widgets: { sidebar: { keybind: badVal } }, bar: { height: 48 } }));
      compare(badSidebar.widgetSidebarKeybind, "");
      compare(badSidebar.height, 48);
      verify(!badSidebar.valid);

      const badLauncher = ConfigModule.parseConfig(JSON.stringify({ launcher: { keybind: badVal }, bar: { height: 48 } }));
      compare(badLauncher.launcherKeybind, "");
      compare(badLauncher.height, 48);
      verify(!badLauncher.valid);
    }

    const savedSidebar = ConfigModule.setConfigValue("{}", ["widgets", "sidebar", "keybind"], "Super+Backslash");
    verify(savedSidebar.ok);
    compare(ConfigModule.parseConfig(savedSidebar.text).widgetSidebarKeybind, "Super+Backslash");

    const savedLauncher = ConfigModule.setConfigValue("{}", ["launcher", "keybind"], "Super+Space");
    verify(savedLauncher.ok);
    compare(ConfigModule.parseConfig(savedLauncher.text).launcherKeybind, "Super+Space");
  }

  function test_bar_visibility_defaults() {
    // "" is a missing file and stays invalid; the values still default.
    for (const input of ["", "{}", '{"bar":{}}']) {
      const config = ConfigModule.parseConfig(input);
      compare(config.barEdges, { top: "hidden", bottom: "visible", left: "hidden", right: "hidden" });
      compare(config.barMonitors, []);
      compare(config.barHideOnFullscreen, true);
    }
    verify(ConfigModule.parseConfig("{}").valid);
    verify(ConfigModule.parseConfig('{"bar":{}}').valid);
    verify(!ConfigModule.parseConfig("").valid);
    const def = ConfigModule.parseConfig("{}");
    compare(def.barItems.bottom.leading, ["launcher", "workspaces", "media"]);
    compare(def.barItems.bottom.center, ["clock"]);
    compare(def.barItems.top.leading, []);
  }

  function test_bar_visibility_legacy_four() {
    const config = ConfigModule.parseConfig('{"bar":{"layout":"four"}}');
    compare(config.barEdges, { top: "visible", bottom: "visible", left: "visible", right: "visible" });
    compare(config.barItems.top.center, ["clock"]);
    compare(config.barItems.right.leading, ["tray"]);
    verify(config.valid);
  }

  function test_bar_visibility_legacy_single_edge() {
    const bottom = ConfigModule.parseConfig('{"bar":{"layout":"single"}}');
    compare(bottom.barEdges.bottom, "visible");
    compare(bottom.barEdges.top, "hidden");
    const top = ConfigModule.parseConfig('{"bar":{"layout":"single"}}', { singleEdge: "top" });
    compare(top.barEdges.top, "visible");
    compare(top.barEdges.bottom, "hidden");
    compare(top.barItems.top.center, ["clock"]);
  }

  function test_bar_visibility_legacy_monitor() {
    const one = ConfigModule.parseConfig('{"bar":{"monitor":"DP-1"}}');
    compare(one.barMonitors, ["DP-1"]);
    verify(one.valid);
    const all = ConfigModule.parseConfig('{"bar":{"monitor":""}}');
    compare(all.barMonitors, []);
    verify(all.valid);
  }

  function test_bar_visibility_new_key_wins_per_edge() {
    const config = ConfigModule.parseConfig('{"bar":{"layout":"four","edges":{"top":{"mode":"auto-hide"}}}}');
    compare(config.barEdges.top, "auto-hide");
    compare(config.barEdges.bottom, "visible");
    verify(config.valid);
  }

  function test_bar_visibility_invalid_keys_fall_back() {
    for (const edges of [{ top: { mode: "always" } }, { top: { mode: 1 } }, { top: { mode: null } }]) {
      const bad = ConfigModule.parseConfig(JSON.stringify({ bar: { edges: edges, height: 48 } }));
      compare(bad.barEdges.top, "hidden");
      compare(bad.barEdges.bottom, "visible");
      compare(bad.height, 48);
      verify(!bad.valid);
    }
    for (const monitors of ["DP-1", [""], [42], 1]) {
      const bad = ConfigModule.parseConfig(JSON.stringify({ bar: { monitors: monitors, height: 48 } }));
      compare(bad.barMonitors, []);
      compare(bad.height, 48);
      verify(!bad.valid);
    }
    const badHide = ConfigModule.parseConfig('{"bar":{"hide_on_fullscreen":"yes","height":48}}');
    compare(badHide.barHideOnFullscreen, true);
    verify(!badHide.valid);
  }

  function test_bar_visibility_bad_shapes_ignored() {
    const legacy = ConfigModule.parseConfig('{"bar":{"layout":"four","edges":{"top":{}}}}');
    compare(legacy.barEdges.top, "visible");
    verify(legacy.valid);
    const unknown = ConfigModule.parseConfig('{"bar":{"edges":{"diagonal":{"mode":"visible"}}}}');
    compare(unknown.barEdges.bottom, "visible");
    verify(unknown.valid);
    const notObject = ConfigModule.parseConfig('{"bar":{"edges":"visible","height":48}}');
    compare(notObject.barEdges.bottom, "visible");
    compare(notObject.height, 48);
    verify(!notObject.valid);
  }

  function test_bar_visibility_items_migration() {
    const four = ConfigModule.parseConfig('{"bar":{"layout":"four","items":{"four":{"top":{"leading":["clock","bogus"]}}}}}');
    compare(four.barItems.top.leading[0], "clock");
    verify(four.barItems.top.leading.indexOf("bogus") === -1);
    const single = ConfigModule.parseConfig('{"bar":{"items":{"single":{"leading":["clock"]}}}}');
    compare(single.barItems.bottom.leading[0], "clock");
    const partial = ConfigModule.parseConfig('{"bar":{"layout":"four","items":{"top":{"leading":["clock"]}}}}');
    compare(partial.barItems.top.leading[0], "clock");
    compare(partial.barItems.bottom.leading[0], "settings");
    verify(partial.valid);
  }

  function test_bar_visibility_round_trip() {
    const saved = ConfigModule.setConfigValue("{}", ["bar", "edges", "top", "mode"], "auto-hide");
    verify(saved.ok);
    const config = ConfigModule.parseConfig(saved.text);
    compare(config.barEdges.top, "auto-hide");
    verify(config.valid);
  }
}
