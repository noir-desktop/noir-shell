import QtQuick
import QtTest
import "../shell/lib/config.js" as ConfigModule
import "../shell/lib/widgets.js" as Widgets

TestCase {
  name: "WidgetsLogic"

  function test_config_defaults() {
    for (const input of ["", "invalid", "{}", '{"widgets":{}}']) {
      const config = ConfigModule.parseConfig(input);
      compare(config.widgetsEnabled, true);
      compare(config.widgetClock, true);
      compare(config.widgetWeather, true);
      compare(config.widgetSystem, true);
    }
  }

  function test_config_single_key() {
    const config = ConfigModule.parseConfig('{"widgets":{"enabled":false}}');
    compare(config.widgetsEnabled, false);
    compare(config.widgetClock, true);
    compare(config.widgetWeather, true);
    compare(config.widgetSystem, true);
    compare(config.valid, true);
  }

  function test_config_invalid_value() {
    for (const key of ["enabled", "clock", "weather", "system"]) {
      const raw = {};
      raw[key] = "yes";
      const config = ConfigModule.parseConfig(JSON.stringify({ widgets: raw }));
      compare(config.widgetsEnabled, key === "enabled" ? true : config.widgetsEnabled);
      compare(config.valid, false);
    }
    const bad = ConfigModule.parseConfig('{"widgets":{"clock":"yes"}}');
    compare(bad.widgetClock, true);
    compare(bad.valid, false);
  }

  function test_config_non_object_section() {
    for (const widgets of [false, null, [], "yes"]) {
      const config = ConfigModule.parseConfig(JSON.stringify({ widgets: widgets }));
      compare(config.widgetsEnabled, true);
      compare(config.widgetClock, true);
      compare(config.widgetWeather, true);
      compare(config.widgetSystem, true);
      compare(config.valid, false);
    }
  }

  function test_widget_screen_named() {
    const screens = [
      { name: "HDMI-1", x: 0, y: 0 },
      { name: "DP-1", x: 1920, y: 0 }
    ];
    compare(Widgets.widgetScreen(screens, "DP-1").name, "DP-1");
    compare(Widgets.widgetScreen(screens, "eDP-1").name, "HDMI-1");
    compare(Widgets.widgetScreen(screens, "").name, "HDMI-1");
  }

  function test_widget_screen_lowest_xy() {
    const screens = [
      { name: "B", x: 1920, y: 100 },
      { name: "A", x: 0, y: 500 },
      { name: "C", x: 0, y: 10 }
    ];
    compare(Widgets.widgetScreen(screens, "missing").name, "C");
    compare(Widgets.widgetScreen([], "x"), null);
  }

  function test_card_rects() {
    const rects = Widgets.cardRects({ x: 10, y: 20 });
    compare(rects.clock, { x: 42, y: 106, width: 320, height: 172 });
    compare(rects.system, { x: 386, y: 106, width: 336, height: 180 });
    compare(rects.weather, { x: 42, y: 302, width: 320, height: 150 });
    const zero = Widgets.cardRects({ x: 0, y: 0 });
    compare(zero.clock.x, 32);
    compare(zero.clock.y, 86);
    compare(zero.system.x, 376);
    compare(zero.weather.y, 282);
  }

  function test_visible_cards() {
    compare(Widgets.visibleCards({ enabled: true, clock: true, system: true, weather: true }), ["clock", "system", "weather"]);
    compare(Widgets.visibleCards({ enabled: false, clock: true, system: true, weather: true }), []);
    compare(Widgets.visibleCards({ enabled: true, clock: false, system: true, weather: false }), ["system"]);
    compare(Widgets.visibleCards({ enabled: true, clock: false, system: false, weather: false }), []);
  }

  function test_percent_text() {
    compare(Widgets.percentText(23.4), "23%");
    compare(Widgets.percentText(23.6), "24%");
    compare(Widgets.percentText(0), "0%");
    compare(Widgets.percentText(100), "100%");
    compare(Widgets.percentText(140), "100%");
    compare(Widgets.percentText(-4), "0%");
    compare(Widgets.percentText(null), "--%");
    compare(Widgets.percentText(undefined), "--%");
    compare(Widgets.percentText(NaN), "--%");
    compare(Widgets.percentText(Infinity), "--%");
    compare(Widgets.percentText("23"), "--%");
  }
}
