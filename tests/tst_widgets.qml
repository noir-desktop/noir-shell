import QtQuick
import QtTest
import "../shell/lib/config.js" as ConfigModule
import "../shell/lib/widgetlimits.js" as WidgetLimits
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
      compare(config.widgetCalendar, false);
      compare(config.widgetMusic, false);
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
    for (const key of ["enabled", "clock", "weather", "system", "calendar", "music"]) {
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
    compare(rects.clock, { x: 42, y: 106, width: 320, height: 114 });
    compare(rects.system, { x: 386, y: 106, width: 336, height: 144 });
    compare(rects.weather, { x: 42, y: 302, width: 320, height: 120 });
    compare(rects.calendar, { x: 746, y: 106, width: 320, height: 264 });
    compare(rects.music, { x: 1090, y: 106, width: 340, height: 224 });
    const zero = Widgets.cardRects({ x: 0, y: 0 });
    compare(zero.clock.x, 32);
    compare(zero.clock.y, 86);
    compare(zero.system.x, 376);
    compare(zero.weather.y, 282);
    compare(zero.calendar.x, 736);
    compare(zero.music.y, 86);
  }

  function test_visible_cards() {
    compare(Widgets.visibleCards({ enabled: true, clock: true, system: true, weather: true }), ["clock", "system", "weather"]);
    compare(Widgets.visibleCards({ enabled: false, clock: true, system: true, weather: true }), []);
    compare(Widgets.visibleCards({ enabled: true, clock: false, system: true, weather: false }), ["system"]);
    compare(Widgets.visibleCards({ enabled: true, clock: false, system: false, weather: false }), []);
    compare(Widgets.visibleCards({ enabled: true, clock: true, system: true, weather: true, calendar: true, music: true }),
      ["clock", "system", "weather", "calendar", "music"]);
    compare(Widgets.visibleCards({ enabled: true, calendar: true, music: true }), ["calendar", "music"]);
  }

  function test_calendar_today_rect() {
    const origin = { x: 736, y: 86 };
    // Shown month only: previous and next month buttons.
    compare(Widgets.interactiveRects("calendar", origin), [
      { x: 980, y: 102, width: 28, height: 28 },
      { x: 1012, y: 102, width: 28, height: 28 }
    ]);
    compare(Widgets.interactiveRects("calendar", origin, 0), Widgets.interactiveRects("calendar", origin));
    // Off month: the Today button joins them at its fixed slot.
    compare(Widgets.interactiveRects("calendar", origin, 1), [
      { x: 980, y: 102, width: 28, height: 28 },
      { x: 1012, y: 102, width: 28, height: 28 },
      { x: 920, y: 102, width: 56, height: 28 }
    ]);
    compare(Widgets.interactiveRects("calendar", origin, -2).length, 3);
  }

  function test_interactive_rects() {
    // Click-through everywhere except music controls and calendar month buttons.
    compare(Widgets.interactiveRects("clock", { x: 0, y: 0 }), []);
    compare(Widgets.interactiveRects("system", { x: 376, y: 86 }), []);
    compare(Widgets.interactiveRects("calendar", null), []);
    compare(Widgets.interactiveRects("calendar", { x: 736, y: 86 }), [
      { x: 980, y: 102, width: 28, height: 28 },
      { x: 1012, y: 102, width: 28, height: 28 }
    ]);
    compare(Widgets.interactiveRects("music", null), []);
    compare(Widgets.interactiveRects("music", undefined), []);
    // Music rects are the card place plus the control offsets.
    compare(Widgets.interactiveRects("music", { x: 1080, y: 86 }), [
      { x: 1097, y: 205, width: 306, height: 16 },
      { x: 1172, y: 254, width: 36, height: 36 },
      { x: 1228, y: 250, width: 44, height: 44 },
      { x: 1292, y: 254, width: 36, height: 36 }
    ]);
  }

  function test_layout_defaults() {
    const config = ConfigModule.parseConfig('{"widgets":{}}');
    compare(config.valid, true);
    compare(config.widgetLayout.clock, { monitor: "", x: 32, y: 86, width: 320, height: 114, docked: false, dockOrder: 0 });
    compare(config.widgetLayout.system, { monitor: "", x: 376, y: 86, width: 336, height: 144, docked: false, dockOrder: 0 });
    compare(config.widgetLayout.weather, { monitor: "", x: 32, y: 282, width: 320, height: 120, docked: false, dockOrder: 0 });
    compare(config.widgetLayout.calendar, { monitor: "", x: 736, y: 86, width: 320, height: 264, docked: false, dockOrder: 0 });
    compare(config.widgetLayout.music, { monitor: "", x: 1080, y: 86, width: 340, height: 224, docked: false, dockOrder: 0 });
  }

  function test_layout_values() {
    const config = ConfigModule.parseConfig('{"widgets":{"layout":{"clock":{"monitor":"DP-1","x":100,"y":40}}}}');
    compare(config.valid, true);
    compare(config.widgetLayout.clock, { monitor: "DP-1", x: 100, y: 40, width: 320, height: 114, docked: false, dockOrder: 0 });
    compare(config.widgetLayout.system, { monitor: "", x: 376, y: 86, width: 336, height: 144, docked: false, dockOrder: 0 });
  }

  function test_layout_bad_values() {
    for (const x of [-5, "a", 20001, 1.5]) {
      const config = ConfigModule.parseConfig(JSON.stringify({ widgets: { layout: { clock: { x: x } } } }));
      compare(config.widgetLayout.clock.x, 32);
      compare(config.valid, false);
    }
    for (const monitor of [5, "x".repeat(65)]) {
      const config = ConfigModule.parseConfig(JSON.stringify({ widgets: { layout: { clock: { monitor: monitor } } } }));
      compare(config.widgetLayout.clock.monitor, "");
      compare(config.valid, false);
    }
  }

  function test_snap() {
    compare(Widgets.snap(13), 16);
    compare(Widgets.snap(12), 16);
    compare(Widgets.snap(11), 8);
    compare(Widgets.snap(-11), -8);
    compare(Widgets.snap(0), 0);
  }

  function test_clamp_position() {
    compare(Widgets.clampPosition(10, 20, 100, 50, 800, 600), { x: 10, y: 20 });
    compare(Widgets.clampPosition(-30, 700, 100, 50, 800, 600), { x: 0, y: 550 });
    compare(Widgets.clampPosition(790, 590, 100, 50, 800, 600), { x: 700, y: 550 });
    compare(Widgets.clampPosition(10, 10, 900, 700, 800, 600), { x: 0, y: 0 });
  }

  function test_screen_at() {
    const screens = [
      { name: "DP-1", x: 0, y: 0, width: 1920, height: 1080 },
      { name: "HDMI-A-1", x: 1920, y: 0, width: 2560, height: 1080 }
    ];
    compare(Widgets.screenAt(3000, 500, screens).name, "HDMI-A-1");
    compare(Widgets.screenAt(100, 100, screens).name, "DP-1");
    compare(Widgets.screenAt(-10, 5, screens), null);
    compare(Widgets.screenAt(100, 100, []), null);
  }

  function test_placement() {
    const screens = [
      { name: "DP-1", x: 0, y: 0, width: 1920, height: 1080 },
      { name: "HDMI-A-1", x: 1920, y: 0, width: 2560, height: 1080 }
    ];
    const saved = Widgets.placement({ monitor: "HDMI-A-1", x: 200, y: 120 }, "system", screens, "");
    compare(saved.screen.name, "HDMI-A-1");
    compare(saved.x, 200);
    const gone = Widgets.placement({ monitor: "eDP-1", x: 10, y: 10 }, "clock", screens, "");
    compare(gone.screen.name, "DP-1");
    compare(Widgets.placement({ monitor: "", x: 0, y: 0 }, "clock", [], ""), null);
  }

  function test_drag_card() {
    const card = { x: 32, y: 86, width: 320, height: 172 };
    compare(Widgets.dragCard(card, 10, 10, 100, 100, 800, 600), { x: 88, y: 88 });
    compare(Widgets.dragCard(card, 0, 0, 900, 100, 800, 600), { x: 480, y: 104 });
    compare(Widgets.dragCard(card, 0, 0, -50, -50, 800, 600), { x: 0, y: 0 });
  }

  function test_usable_position() {
    const screen = { name: "HDMI-A-1", x: 1920, y: 0, width: 2560, height: 1080 };
    const insets = { left: 8, right: 8, top: 8, bottom: 8 };
    compare(Widgets.usablePosition(2000, 100, screen, insets, 320, 172), { x: 72, y: 96 });
    compare(Widgets.usablePosition(5000, 2000, screen, insets, 320, 172), { x: 2224, y: 892 });
    compare(Widgets.usablePosition(0, 0, screen, insets, 320, 172), { x: 0, y: 0 });
  }

  function test_drop_placement() {
    const screen = { name: "DP-1", x: 0, y: 0, width: 1920, height: 1080 };
    const insets = { left: 8, right: 8, top: 8, bottom: 8 };
    // Grabbed at (100, 50) inside the card, released at global (508, 258):
    // card origin must be (400, 200) inside usable area, not (500, 250).
    compare(Widgets.dropPlacement(508, 258, 100, 50, screen, insets, 320, 172), { x: 400, y: 200 });
    // Cross-monitor drop keeps the grab offset and clamps inside the target output.
    const second = { name: "HDMI-A-1", x: 1920, y: 0, width: 2560, height: 1080 };
    compare(Widgets.dropPlacement(2008, 158, 100, 50, second, insets, 320, 172), { x: 0, y: 104 });
  }

  function test_surface_configured_offset() {
    // Entering edit mode before Wayland configures the full-screen surface:
    // keep normalOffset so cards stay inside the old bounds without clipping.
    compare(Widgets.effectiveOffset(true, false, 32), 32);
    // Once configured at full size, drop the offset to 0.
    compare(Widgets.effectiveOffset(true, true, 32), 0);
    // Exiting edit mode before Wayland shrinks the surface back:
    // keep 0 so cards stay at their global spot until the window moves.
    compare(Widgets.effectiveOffset(false, false, 32), 0);
    // Once shrunk back to bounds, restore normalOffset.
    compare(Widgets.effectiveOffset(false, true, 32), 32);
  }

  function test_group_by_screen() {
    const screens = [
      { name: "DP-1", x: 0, y: 0, width: 1920, height: 1080 },
      { name: "HDMI-A-1", x: 1920, y: 0, width: 2560, height: 1080 }
    ];
    const grouped = Widgets.groupByScreen([
      { id: "clock", screen: screens[0], x: 32, y: 86 },
      { id: "system", screen: screens[1], x: 200, y: 120 }
    ]);
    compare(grouped["DP-1"].cards.length, 1);
    compare(grouped["DP-1"].cards[0].id, "clock");
    compare(grouped["DP-1"].bounds, { x: 32, y: 86, width: 320, height: 114 });
    compare(grouped["HDMI-A-1"].cards[0].id, "system");
  }

  function test_screen_lists_accept_qml_sequences() {
    // Quickshell.screens is a sequence, not a JS Array: length and
    // indexed access work, Array.isArray is false.
    const seq = {
      0: { name: "eDP-1", x: 4480, y: 0, width: 1920, height: 1080 },
      1: { name: "HDMI-A-1", x: 1920, y: 0, width: 2560, height: 1080 },
      2: { name: "DP-1", x: 0, y: 0, width: 1920, height: 1080 },
      length: 3
    };
    verify(!Array.isArray(seq));
    compare(Widgets.widgetScreen(seq, "").name, "DP-1");
    compare(Widgets.screenAt(100, 100, seq).name, "DP-1");
    compare(Widgets.screenAt(5000, 100, seq).name, "eDP-1");
    verify(Widgets.screenAt(-10, -10, seq) === null);
    const placed = Widgets.placement({ monitor: "", x: 32, y: 86 }, "clock", seq, "");
    verify(placed !== null);
    compare(placed.screen.name, "DP-1");
    const grouped = Widgets.groupByScreen([{ id: "clock", screen: seq[2], x: 32, y: 86 }]);
    compare(grouped["DP-1"].cards.length, 1);
  }

  function test_group_by_screen_prefers_explicit_sizes() {
    const screens = [{ name: "DP-1", x: 0, y: 0, width: 1920, height: 1080 }];
    const grouped = Widgets.groupByScreen([
      { id: "local.cava", screen: screens[0], x: 10, y: 20, width: 400, height: 240 },
      { id: "unknown", screen: screens[0], x: 10, y: 20 }
    ]);
    compare(grouped["DP-1"].cards.length, 1);
    compare(grouped["DP-1"].cards[0], { id: "local.cava", x: 10, y: 20, width: 400, height: 240 });
    compare(grouped["DP-1"].bounds, { x: 10, y: 20, width: 400, height: 240 });
  }

  function test_plugin_widget_position_stays_inside_usable_screen() {
    const screen = { name: "DP-1", x: 0, y: 0, width: 1920, height: 1080 };
    const size = { width: 240, height: 288 };
    const insets = { left: 4, right: 4, top: 4, bottom: 36 };
    const placed = Widgets.clampPluginPlacement(
      Widgets.placement({ monitor: "", x: 32, y: 1266 }, "local.pomodoro", [screen], "DP-1"), size, insets);
    compare(placed.screen.name, "DP-1");
    compare(placed.x, 32);
    compare(placed.y, 752);
  }

  function resetConfig(visible, defaults, areas, original) {
    const entries = Widgets.resetEntries(visible, defaults, areas);
    const result = ConfigModule.setConfigValues(original || '{}', entries);
    verify(result.ok);
    const config = ConfigModule.parseConfig(result.text);
    verify(config.valid);
    return config;
  }

  function verifyResetLayout(layout, ids, areas) {
    for (let i = 0; i < ids.length; i++) {
      const card = layout[ids[i]];
      const area = areas.find(item => item.monitor === card.monitor);
      verify(area !== undefined, ids[i]);
      verify(card.x >= 0 && card.y >= 0, ids[i]);
      verify(card.x + card.width <= area.width && card.y + card.height <= area.height, ids[i]);
      for (let j = 0; j < i; j++) {
        const other = layout[ids[j]];
        if (card.monitor === other.monitor) {
          verify(card.x + card.width <= other.x || other.x + other.width <= card.x
            || card.y + card.height <= other.y || other.y + other.height <= card.y,
            ids[i] + " overlaps " + ids[j]);
        }
      }
    }
  }

  function test_reset_arranges_builtin_and_plugin_cards() {
    const defaults = {
      "local.pomodoro": { width: 272, height: 260 },
      "local.usage": { width: 320, height: 164 },
      "local.light": { width: 320, height: 120 },
      "local.cava": { width: 340, height: 120 }
    };
    const areas = [{ monitor: "", width: 1852, height: 1012 }];
    const visible = Widgets.CARD_IDS;
    const previous = JSON.stringify({ widgets: {
      plugins: Object.keys(defaults),
      layout: {
        "local.pomodoro": { monitor: "DP-2", x: 1500, y: 800, width: 400, height: 400 },
        "local.usage": { monitor: "DP-2", x: 1500, y: 800, width: 400, height: 400 }
      },
      style: { "local.pomodoro": { background: "translucent", opacity: 0.8, scale: 1.2 } }
    } });
    const config = resetConfig(visible, defaults, areas, previous);
    compare(config.widgetsPlugins, Object.keys(defaults));
    verifyResetLayout(config.widgetLayout, visible.concat(Object.keys(defaults)), areas);
    for (const id of visible) {
      compare(config.widgetLayout[id], Object.assign({ monitor: "", docked: false, dockOrder: 0 }, Widgets.DEFAULT_LAYOUT[id]));
    }
    for (const id of Object.keys(defaults)) {
      compare(config.widgetLayout[id].width, defaults[id].width);
      compare(config.widgetLayout[id].height, defaults[id].height);
      compare(config.widgetStyle[id], WidgetLimits.STYLE_DEFAULTS);
    }
    compare(Widgets.resetEntries(visible, defaults, areas), Widgets.resetEntries(visible, defaults, areas));
  }

  function test_reset_restores_heights_for_system_and_weather() {
    const previous = '{"widgets":{"layout":{"system":{"height":128},"weather":{"height":100}}}}';
    const config = resetConfig(["system", "weather"], {}, [{ monitor: "", width: 1852, height: 1012 }], previous);
    compare(config.widgetLayout.system.height, 144);
    compare(config.widgetLayout.weather.height, 120);
  }

  function test_reset_uses_other_outputs_when_primary_is_full() {
    const areas = [
      { monitor: "", width: 800, height: 600 },
      { monitor: "DP-2", width: 800, height: 600 }
    ];
    const defaults = { "local.one": { width: 320, height: 200 }, "local.two": { width: 320, height: 200 } };
    const config = resetConfig(Widgets.CARD_IDS, defaults, areas);
    const ids = Widgets.CARD_IDS.concat(Object.keys(defaults));
    verifyResetLayout(config.widgetLayout, ids, areas);
    verify(ids.some(id => config.widgetLayout[id].monitor === "DP-2"));
  }

  function test_reset_ignores_hidden_cards_and_limits_plugin_sizes() {
    const areas = [{ monitor: "", width: 400, height: 350 }];
    const defaults = { "local.small": { width: 200, height: 80 } };
    const config = resetConfig(["clock"], defaults, areas);
    verifyResetLayout(config.widgetLayout, ["clock", "local.small"], areas);
    compare(config.widgetLayout["local.small"].height, WidgetLimits.PLUGIN_SIZE_LIMITS.minHeight);
    compare(config.widgetLayout.music, Object.assign({ monitor: "", docked: false, dockOrder: 0 }, Widgets.DEFAULT_LAYOUT.music));
  }

  function test_next_card_spot_takes_first_free_top_cell() {
    const area = { width: 1852, height: 1012 };
    const layout = {
      clock: { monitor: "", x: 32, y: 86, width: 320, height: 114, docked: false },
      system: { monitor: "", x: 376, y: 86, width: 336, height: 144, docked: false }
    };
    const spot = Widgets.nextCardSpot({ width: 344, height: 420 }, layout, ["clock", "system"], [], {}, area);
    compare(spot, { x: 736, y: 86 });
  }

  function test_next_card_spot_starts_top_left_on_empty_desktop() {
    const area = { width: 1852, height: 1012 };
    const spot = Widgets.nextCardSpot({ width: 344, height: 420 }, {}, [], [], {}, area);
    compare(spot, { x: 32, y: 86 });
  }

  function test_next_card_spot_skips_docked_and_sizeless_entries() {
    const area = { width: 1852, height: 1012 };
    const layout = {
      clock: { monitor: "", x: 32, y: 86, width: 320, height: 114, docked: true },
      "local.old": { monitor: "", x: 32, y: 86 }
    };
    const spot = Widgets.nextCardSpot({ width: 344, height: 420 }, layout, ["clock"], ["local.old"], {}, area);
    compare(spot, { x: 32, y: 86 });
  }

  function test_next_card_spot_returns_null_when_full() {
    const area = { width: 400, height: 300 };
    const layout = {
      clock: { monitor: "", x: 32, y: 86, width: 320, height: 114, docked: false }
    };
    const spot = Widgets.nextCardSpot({ width: 344, height: 420 }, layout, ["clock"], [], {}, area);
    verify(spot === null);
  }

  function test_widget_card_size_clamps_and_falls_back() {
    compare(Widgets.widgetCardSize(400, 240), { width: 400, height: 240 });
    compare(Widgets.widgetCardSize(undefined, undefined), { width: 320, height: 200 });
    compare(Widgets.widgetCardSize(0, 10000), { width: 200, height: 10000 });
    compare(Widgets.widgetCardSize(1800, 1200), { width: 1800, height: 1200 });
    compare(Widgets.widgetCardSize(100, 80), { width: 200, height: 120 });
    compare(Widgets.widgetCardSize(Infinity, 1e100), { width: 320, height: 200 });
    compare(Widgets.widgetCardSize("wide", NaN), { width: 320, height: 200 });
  }

  function test_plugin_keyboard_focus() {
    compare(Widgets.pluginKeyboardFocus(false, false), "none");
    compare(Widgets.pluginKeyboardFocus(false, undefined), "none");
    compare(Widgets.pluginKeyboardFocus(false, 1), "none");
    compare(Widgets.pluginKeyboardFocus(false, "true"), "none");
    compare(Widgets.pluginKeyboardFocus(false, true), "ondemand");
    compare(Widgets.pluginKeyboardFocus(true, false), "ondemand");
    compare(Widgets.pluginKeyboardFocus(true, undefined), "ondemand");
    compare(Widgets.pluginKeyboardFocus(true, true), "ondemand");
  }

  function test_plugin_layer() {
    compare(Widgets.pluginLayer(false), "bottom");
    compare(Widgets.pluginLayer(undefined), "bottom");
    compare(Widgets.pluginLayer(0), "bottom");
    compare(Widgets.pluginLayer("true"), "bottom");
    compare(Widgets.pluginLayer(true), "top");
  }

  function test_plugin_mask_rects() {
    const live = { x: 32, y: 86, width: 320, height: 152 };
    // Click-through unless the plugin asks for clicks.
    compare(Widgets.pluginMaskRects(false, undefined, live), []);
    compare(Widgets.pluginMaskRects(false, false, live), []);
    compare(Widgets.pluginMaskRects(false, 1, live), []);
    compare(Widgets.pluginMaskRects(false, "true", live), []);
    // An interactive card takes the whole card rectangle.
    compare(Widgets.pluginMaskRects(false, true, live), [live]);
    // Edit mode covers the card plus the edit controls, whatever the flag.
    const edit = { x: 28, y: 72, width: 334, height: 170 };
    compare(Widgets.pluginMaskRects(true, undefined, live), [edit]);
    compare(Widgets.pluginMaskRects(true, true, live), [edit]);
    compare(Widgets.pluginMaskRects(true, false, live), [edit]);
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

  function test_widget_style_validators() {
    verify(WidgetLimits.isBackground("solid"));
    verify(WidgetLimits.isBackground("translucent"));
    verify(WidgetLimits.isBackground("none"));
    verify(!WidgetLimits.isBackground("glass"));
    verify(!WidgetLimits.isBackground(""));
    verify(WidgetLimits.isOpacity(0.2));
    verify(WidgetLimits.isOpacity(0.95));
    verify(!WidgetLimits.isOpacity(0.1));
    verify(!WidgetLimits.isOpacity(2));
    verify(!WidgetLimits.isOpacity("0.5"));
    verify(WidgetLimits.isScale(0.75));
    verify(WidgetLimits.isScale(1.5));
    verify(!WidgetLimits.isScale(3));
    verify(!WidgetLimits.isScale(0.5));
    verify(!WidgetLimits.isScale("1"));
  }

  function test_responsive_widget_font_has_no_fixed_ceiling() {
    compare(WidgetLimits.responsiveFontSize(44, 288, 56, 288, 56), 44);
    compare(WidgetLimits.responsiveFontSize(44, 576, 112, 288, 56), 88);
    compare(WidgetLimits.responsiveFontSize(32, 360, 180, 180, 60), 64);
    compare(WidgetLimits.responsiveFontSize(44, 600, 280, 288, 56), 92);
    compare(WidgetLimits.responsiveFontSize(32, 90, 30, 180, 60), 16);
    compare(WidgetLimits.responsiveFontSize(44, 0, 0, 288, 56), 12);
  }

  function test_widget_limits_cover_defaults() {
    for (const id of Widgets.CARD_IDS) {
      const limits = WidgetLimits.SIZE_LIMITS[id];
      verify(limits !== undefined);
      const fallback = Widgets.DEFAULT_LAYOUT[id];
      verify(WidgetLimits.isLayoutWidth(id, fallback.width));
      verify(WidgetLimits.isLayoutHeight(id, fallback.height));
    }
    compare(WidgetLimits.STYLE_DEFAULTS, { background: "solid", opacity: 0.6, scale: 1 });
  }

  function test_clamp_size() {
    compare(Widgets.clampSize("clock", 400, 200, 32, 86, 1920, 1080), { width: 400, height: 200 });
    // Past the output edge the card shrinks to fit without moving;
    // the minimum wins when the room is smaller than the limits.
    compare(Widgets.clampSize("clock", 400, 200, 1700, 900, 1920, 1080), { width: 240, height: 180 });
    // Below the minimum the minimum wins even when the area is smaller.
    compare(Widgets.clampSize("clock", 100, 50, 0, 0, 1920, 1080), { width: 240, height: 96 });
    compare(Widgets.clampSize("clock", 400, 200, 0, 0, 100, 60), { width: 240, height: 96 });
    // Plugin ids use the plugin range.
    compare(Widgets.clampSize("local.cava", 100, 90, 0, 0, 1920, 1080), { width: 200, height: 120 });
    compare(Widgets.clampSize("local.cava", 900, 900, 0, 0, 1920, 1080), { width: 900, height: 900 });
    compare(Widgets.clampSize("clock", 1600, 900, 32, 86, 1920, 1080), { width: 1600, height: 900 });
  }

  function test_large_widget_surfaces_fit_smaller_output() {
    const screen = { name: "DP-1", width: 1280, height: 720 };
    const insets = { left: 20, top: 20, right: 20, bottom: 20 };
    const saved = { screen: screen, x: 32, y: 86 };
    const size = { width: 2000, height: 1000 };
    const native = Widgets.fitWidgetPlacement("clock", saved, size, insets);
    compare(native, { screen: screen, x: 32, y: 86, width: 1208, height: 594 });
    const plugin = Widgets.fitWidgetPlacement("local.cava",
      Widgets.clampPluginPlacement(saved, size, insets), size, insets);
    compare(plugin, { screen: screen, x: 0, y: 0, width: 1240, height: 680 });
    const grouped = Widgets.groupByScreen([Object.assign({ id: "clock" }, native)]);
    compare(grouped["DP-1"].bounds, { x: 32, y: 86, width: 1208, height: 594 });
    compare(size, { width: 2000, height: 1000 });
  }

  function test_reset_keeps_large_plugin_default_size() {
    const defaults = { "local.large": { width: 1000, height: 950 } };
    const config = resetConfig([], defaults, [{ monitor: "", width: 1920, height: 1200 }]);
    compare(config.widgetLayout["local.large"].width, 1000);
    compare(config.widgetLayout["local.large"].height, 950);
  }

  function test_resize_card() {
    const area = { width: 1920, height: 1080 };
    const card = { id: "clock", x: 32, y: 86, width: 320, height: 114 };
    compare(Widgets.resizeCard(card, "right", 17, 0, area), { width: 336, height: 114 });
    compare(Widgets.resizeCard(card, "bottom", 0, 20, area), { width: 320, height: 136 });
    compare(Widgets.resizeCard(card, "corner", 17, 20, area), { width: 336, height: 136 });
    compare(Widgets.resizeCard(card, "corner", 2000, 2000, area), { width: 1888, height: 994 });
    // Shrinking past the minimum stops at the limits.
    compare(Widgets.resizeCard(card, "corner", -500, -500, area), { width: 240, height: 96 });
    // An unknown edge leaves the size alone.
    compare(Widgets.resizeCard(card, "left", 17, 20, area), { width: 320, height: 114 });
    // Growing past the output edge stops inside the area, and the
    // minimum wins when the room is smaller than the limits.
    const edge = { id: "clock", x: 1700, y: 900, width: 200, height: 100 };
    compare(Widgets.resizeCard(edge, "corner", 500, 500, area), { width: 240, height: 180 });
  }

  function test_align_guides_card_to_card() {
    const area = { width: 1920, height: 1080 };
    const active = { x: ["start", "center", "end"], y: ["start", "center", "end"] };
    const others = [{ x: 428, y: 100, width: 320, height: 200 }];
    // Left edge 4 px right of the other card's left edge: snaps left.
    const res = Widgets.alignGuides({ x: 432, y: 100, width: 320, height: 114 }, active, others, area, 6);
    compare(res.dx, -4);
    compare(res.dy, 0);
    compare(res.guides, [{ orientation: "v", pos: 428, from: 76, to: 324 }]);
    // Exactly 6 px away still snaps; past it the grid keeps the position.
    const edge = Widgets.alignGuides({ x: 434, y: 100, width: 320, height: 114 }, active, others, area, 6);
    compare(edge.dx, -6);
    const past = Widgets.alignGuides({ x: 435, y: 100, width: 320, height: 114 }, active, others, area, 6);
    compare(past.dx, 0);
    compare(past.guides, []);
  }

  function test_align_guides_nearest_wins_and_center() {
    const area = { width: 1920, height: 1080 };
    const active = { x: ["start", "center", "end"], y: ["start", "center", "end"] };
    const others = [
      { x: 100, y: 0, width: 200, height: 200 },
      { x: 500, y: 0, width: 200, height: 200 }
    ];
    // Only the center pair is close: the center line 3 px off the
    // second card's center snaps while start and end stay free.
    const others2 = [
      { x: 100, y: 0, width: 200, height: 200 },
      { x: 500, y: 0, width: 100, height: 200 }
    ];
    const res = Widgets.alignGuides({ x: 447, y: 0, width: 200, height: 100 }, active, others2, area, 6);
    compare(res.dx, 3);
    compare(res.guides, [{ orientation: "v", pos: 550, from: -24, to: 224 }]);
  }

  function test_align_guides_area_lines() {
    const area = { width: 1920, height: 1080 };
    const active = { x: ["start", "center", "end"], y: ["start", "center", "end"] };
    // Near the usable area's left edge and vertical center with no cards.
    const res = Widgets.alignGuides({ x: 4, y: 480, width: 320, height: 114 }, active, [], area, 6);
    compare(res.dx, -4);
    compare(res.dy, 3);
    compare(res.guides, [
      { orientation: "v", pos: 0, from: 0, to: 1080 },
      { orientation: "h", pos: 540, from: 0, to: 1920 }
    ]);
  }

  function test_popover_placement() {
    const area = { width: 1920, height: 1080 };
    const size = { width: 264, height: 380 };
    // Room below: under the card, left-aligned.
    compare(Widgets.popoverPlacement({ x: 32, y: 86, width: 320, height: 114 }, size, area),
      { x: 32, y: 208, above: false });
    // No room below: above the card.
    compare(Widgets.popoverPlacement({ x: 32, y: 800, width: 320, height: 200 }, size, area),
      { x: 32, y: 412, above: true });
    // Clamped inside the area on the right edge.
    compare(Widgets.popoverPlacement({ x: 1800, y: 86, width: 200, height: 114 }, size, area),
      { x: 1656, y: 208, above: false });
    // Neither side fits: clamped below.
    compare(Widgets.popoverPlacement({ x: 0, y: 400, width: 320, height: 400 },
      { width: 264, height: 1000 }, area), { x: 0, y: 80, above: false });
  }

  function test_align_guides_resize_only_moving_edge() {
    const area = { width: 1920, height: 1080 };
    // A right-edge resize lets only the moving edge snap: the fixed
    // left edge stays even next to another card's line.
    const others = [{ x: 32, y: 300, width: 200, height: 200 }];
    const res = Widgets.alignGuides(
      { x: 36, y: 86, width: 320, height: 114 },
      { x: ["end"], y: [] }, others, area, 6);
    compare(res.dx, 0);
    compare(res.dy, 0);
    // The moving edge 4 px past the other card's right edge snaps back.
    const snap = Widgets.alignGuides(
      { x: 36, y: 86, width: 200, height: 114 },
      { x: ["end"], y: [] }, others, area, 6);
    compare(snap.dx, -4);
    compare(snap.guides, [{ orientation: "v", pos: 232, from: 62, to: 524 }]);
  }

  function test_filter_widget_rows_by_kind() {
    const rows = [
      { id: "clock", kind: "native" },
      { id: "local.foo", kind: "plugin" },
      { id: "weather", kind: "native" }
    ];
    compare(Widgets.filterWidgetRows(rows, "all").length, 3);
    compare(Widgets.filterWidgetRows(rows, "native").map(row => row.id), ["clock", "weather"]);
    compare(Widgets.filterWidgetRows(rows, "plugin").map(row => row.id), ["local.foo"]);
    compare(Widgets.filterWidgetRows(rows, "unknown").length, 3);
    compare(Widgets.filterWidgetRows(rows, "native").length, 2);
    compare(Widgets.filterWidgetRows(null, "all"), []);
  }

  function test_count_widget_rows_matches_filter() {
    const rows = [
      { id: "clock", kind: "native" },
      { id: "local.foo", kind: "plugin" }
    ];
    compare(Widgets.countWidgetRows(rows, "all"), 2);
    compare(Widgets.countWidgetRows(rows, "native"), 1);
    compare(Widgets.countWidgetRows(rows, "plugin"), 1);
  }

  function test_next_free_spot_avoids_occupied() {
    const layout = {
      clock: { x: 32, y: 86, width: 320, height: 114, docked: false, dock_order: 0 },
      weather: { x: 32, y: 282, width: 320, height: 120, docked: false, dock_order: 0 }
    };
    const spot = Widgets.nextFreeSpot(layout, "system", { width: 1920, height: 1080 });
    verify(spot !== null);
    compare(spot.x >= 0 && spot.y >= 0, true);
  }

  function test_next_free_spot_skips_docked_and_self() {
    const layout = {
      clock: { x: 32, y: 86, width: 320, height: 114, docked: true, dock_order: 1 },
      system: { x: 376, y: 86, width: 336, height: 144, docked: false, dock_order: 0 }
    };
    // Undocking clock ignores its own entry and the docked flag: the
    // desktop slot it would take is where system is not.
    const spot = Widgets.nextFreeSpot(layout, "clock", { width: 1920, height: 1080 });
    verify(spot !== null);
  }

  function test_next_free_spot_null_when_full() {
    const layout = {
      clock: { x: 0, y: 0, width: 200, height: 120, docked: false, dock_order: 0 }
    };
    compare(Widgets.nextFreeSpot(layout, "system", { width: 100, height: 100 }), null);
  }

  function test_next_free_spot_unknown_size_uses_minimum() {
    const spot = Widgets.nextFreeSpot({}, "local.foo", { width: 1920, height: 1080 });
    verify(spot !== null);
    compare(spot.x >= 0 && spot.y >= 0, true);
  }

  function test_interactive_rects_sized() {
    // A resized calendar keeps the buttons on the right edge.
    compare(Widgets.interactiveRects("calendar", { x: 0, y: 0 }, { width: 400, height: 300 }, 1), [
      { x: 324, y: 16, width: 28, height: 28 },
      { x: 356, y: 16, width: 28, height: 28 }
    ]);
    // A resized music card keeps the seek bar and buttons anchored.
    const music = Widgets.interactiveRects("music", { x: 0, y: 0 }, { width: 400, height: 300 }, 1);
    compare(music[0], { x: 17, y: 195, width: 366, height: 16 });
    compare(music[1], { x: 122, y: 244, width: 36, height: 36 });
    compare(music[2], { x: 178, y: 240, width: 44, height: 44 });
    compare(music[3], { x: 242, y: 244, width: 36, height: 36 });
    // Scale 2 doubles every rectangle about the 16 px content slot origin.
    const scaled = Widgets.interactiveRects("music", { x: 1080, y: 86 }, { width: 340, height: 224 }, 2);
    compare(scaled[0], { x: 1098, y: 116, width: 304, height: 32 });
    compare(scaled[2], { x: 1206, y: 206, width: 88, height: 88 });
  }

  function test_cards_for_screen_native_first() {
    const placements = [
      { id: "local.stats", screen: { name: "DP-1" }, x: 32, y: 86, width: 320, height: 200 },
      { id: "clock", screen: { name: "DP-1" }, x: 376, y: 86, width: 320, height: 114 },
      { id: "local.notes", screen: "HDMI-1", x: 32, y: 86, width: 320, height: 200 },
      { id: "music", screen: { name: "DP-1" }, x: 1080, y: 86, width: 340, height: 224 }
    ];
    const cards = Widgets.cardsForScreen(placements, "DP-1");
    compare(cards.length, 3);
    compare(cards[0].id, "clock");
    compare(cards[0].kind, "native");
    compare(cards[1].id, "music");
    compare(cards[1].kind, "native");
    compare(cards[2].id, "local.stats");
    compare(cards[2].kind, "plugin");
    // Placement order and fields survive, whatever the screen shape.
    compare(cards[2].x, 32);
    compare(cards[1].width, 340);
    compare(Widgets.cardsForScreen(placements, "HDMI-1").length, 1);
    compare(Widgets.cardsForScreen(placements, "UNKNOWN").length, 0);
    compare(Widgets.cardsForScreen(null, "DP-1").length, 0);
  }

  function test_mask_rects_normal_mode() {
    const cards = [
      { id: "clock", kind: "native", x: 0, y: 0, width: 320, height: 114,
        interactiveRects: [] },
      { id: "music", kind: "native", x: 100, y: 0, width: 340, height: 224,
        interactiveRects: [{ x: 117, y: 119, width: 306, height: 16 }] },
      { id: "local.stats", kind: "plugin", x: 0, y: 300, width: 320, height: 200 },
      { id: "local.notes", kind: "plugin", x: 400, y: 300, width: 320, height: 200 }
    ];
    const rects = Widgets.maskRects(cards, ["local.stats"], false, 0);
    compare(rects.length, 2);
    compare(rects[0], { x: 117, y: 119, width: 306, height: 16 });
    compare(rects[1], { x: 0, y: 300, width: 320, height: 200 });
    // No interactive plugin id means only the native controls remain.
    compare(Widgets.maskRects(cards, [], false, 0).length, 1);
    compare(Widgets.maskRects([], [], false, 0).length, 0);
  }

  function test_mask_rects_edit_mode() {
    const cards = [
      { id: "clock", kind: "native", x: 0, y: 40, width: 320, height: 114 },
      { id: "local.stats", kind: "plugin", x: 0, y: 300, width: 320, height: 200,
        liveRect: { x: 8, y: 308, width: 320, height: 200 } }
    ];
    // chipsHeight 24 extends every rectangle 24 px upward.
    const rects = Widgets.maskRects(cards, [], true, 24);
    compare(rects.length, 2);
    compare(rects[0], { x: -4, y: 16, width: 334, height: 142 });
    compare(rects[1], { x: 4, y: 284, width: 334, height: 228 });
    // The live rectangle wins over the placement while dragging.
    const placed = Widgets.maskRects([cards[1]], ["local.stats"], false, 0);
    compare(placed.length, 1);
    compare(placed[0], { x: 8, y: 308, width: 320, height: 200 });
  }

  function test_group_bounds_union() {
    const cards = [
      { id: "clock", kind: "native", x: 376, y: 86, width: 320, height: 114 },
      { id: "local.stats", kind: "plugin", x: 32, y: 86, width: 320, height: 200 }
    ];
    compare(Widgets.groupBounds(cards), { x: 32, y: 86, width: 664, height: 200 });
    compare(Widgets.groupBounds([]), null);
    compare(Widgets.groupBounds(null), null);
    compare(Widgets.groupBounds([cards[0]]),
      { x: 376, y: 86, width: 320, height: 114 });
  }
}
