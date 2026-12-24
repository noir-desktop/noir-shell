import QtQuick
import QtTest
import "../shell/lib/settings.js" as Settings

// Unit tests for the settings page registry, theme listing and bar height
// helpers. Pure logic, no compositor needed.
TestCase {
  name: "SettingsRegistry"

  function validPage() {
    return { id: "bar", label: "Bar", icon: "panel-top", component: {}, placement: "top", group: "desktop" };
  }

  function test_add_page_valid_appends() {
    const input = [];
    const page = validPage();
    const result = Settings.addPage(input, page);
    verify(result.ok);
    compare(result.error, "");
    compare(result.pages.length, 1);
    compare(result.pages[0].id, "bar");
    compare(input.length, 0);
  }

  function test_plugin_page_id_accepts_local_plugin_suffix() {
    const page = validPage();
    page.id = "plugin-local.fixture";
    verify(Settings.addPage([], page).ok);
  }

  function test_add_page_rejects_bad_ids() {
    for (const id of ["Bar", "1x", "", "a".repeat(33), 7]) {
      const page = validPage();
      page.id = id;
      const result = Settings.addPage([], page);
      verify(!result.ok);
      compare(result.error, "invalid id");
      compare(result.pages.length, 0);
    }
  }

  function test_add_page_rejects_bad_labels() {
    for (const label of ["", "   ", 42, "x".repeat(41)]) {
      const page = validPage();
      page.label = label;
      const result = Settings.addPage([], page);
      verify(!result.ok);
      compare(result.error, "invalid label");
    }
  }

  function test_add_page_rejects_bad_icons() {
    for (const icon of ["", "   ", 7]) {
      const page = validPage();
      page.icon = icon;
      const result = Settings.addPage([], page);
      verify(!result.ok);
      compare(result.error, "invalid icon");
    }
  }

  function test_add_page_rejects_missing_component() {
    for (const component of [null, undefined]) {
      const page = validPage();
      page.component = component;
      const result = Settings.addPage([], page);
      verify(!result.ok);
      compare(result.error, "missing component");
    }
  }

  function test_add_page_rejects_bad_placement() {
    for (const placement of ["left", undefined]) {
      const page = validPage();
      page.placement = placement;
      const result = Settings.addPage([], page);
      verify(!result.ok);
      compare(result.error, "invalid placement");
    }
  }

  function test_add_page_rejects_bad_group() {
    for (const group of ["unknown", "", undefined, 7]) {
      const page = validPage();
      page.group = group;
      const result = Settings.addPage([], page);
      verify(!result.ok);
      compare(result.error, "invalid group");
      compare(result.pages.length, 0);
    }
  }

  function test_add_page_rejects_bad_keywords() {
    const tooMany = ["a", "b", "c", "d", "e", "f", "g", "h", "i"];
    const badLists = [tooMany, ["Bar"], ["ok", ""], ["ok", "x".repeat(21)], "panel", [7]];
    for (const keywords of badLists) {
      const page = validPage();
      page.keywords = keywords;
      const result = Settings.addPage([], page);
      verify(!result.ok);
      compare(result.error, "invalid keywords");
      compare(result.pages.length, 0);
    }
  }

  function test_add_page_accepts_missing_keywords() {
    const page = validPage();
    const result = Settings.addPage([], page);
    verify(result.ok);
    compare(JSON.stringify(result.pages[0].keywords), "[]");
  }

  function test_add_page_reports_group_after_placement() {
    const page = validPage();
    page.placement = "left";
    page.group = "unknown";
    compare(Settings.addPage([], page).error, "invalid placement");
    const page2 = validPage();
    page2.group = "unknown";
    page2.keywords = ["Bad"];
    compare(Settings.addPage([], page2).error, "invalid group");
  }

  function test_nav_groups_orders_and_omits_empty() {
    const mk = (id, group, placement) => ({ id: id, label: id, icon: "x", component: {}, placement: placement || "top", group: group });
    const pages = [
      mk("about", "extensions", "bottom"),
      mk("power", "system"),
      mk("bar", "desktop"),
      mk("widgets", "desktop"),
      mk("theme", "look"),
      mk("home", "home")
    ];
    const groups = Settings.navGroups(pages);
    const ids = groups.map(g => g.group);
    compare(JSON.stringify(ids), '["home","look","desktop","system"]');
    compare(groups[2].pages.length, 2);
    compare(groups[2].pages[0].id, "bar");
    compare(groups[2].pages[1].id, "widgets");
    compare(groups[1].label, "Look and feel");
    compare(groups[0].label, "");
  }

  function test_bottom_pages_returns_bottom_only() {
    const mk = (id, group, placement) => ({ id: id, label: id, icon: "x", component: {}, placement: placement, group: group });
    const pages = [mk("bar", "desktop", "top"), mk("about", "extensions", "bottom")];
    const bottom = Settings.bottomPages(pages);
    compare(bottom.length, 1);
    compare(bottom[0].id, "about");
  }

  function test_filter_pages_matches_label_or_keywords() {
    const pages = [
      { id: "bar", label: "Bar", icon: "x", component: {}, placement: "top", group: "desktop", keywords: ["panel", "taskbar", "clock"] },
      { id: "theme", label: "Theme and Colors", icon: "x", component: {}, placement: "top", group: "look", keywords: ["color"] }
    ];
    compare(Settings.filterPages(pages, "wid").length, 0);
    compare(Settings.filterPages(pages, "col").length, 1);
    compare(Settings.filterPages(pages, "COL").length, 1);
    compare(Settings.filterPages(pages, "task").length, 1);
    compare(Settings.filterPages(pages, "task")[0].id, "bar");
    compare(Settings.filterPages(pages, "").length, 2);
    compare(Settings.filterPages(pages, "   ").length, 2);
  }

  function test_config_target_routes_plugin_and_widget() {
    compare(JSON.stringify(Settings.configTarget("plugin-local.light")), '{"kind":"plugin","id":"local.light"}');
    compare(JSON.stringify(Settings.configTarget("widget-clock")), '{"kind":"widget","id":"clock"}');
    compare(JSON.stringify(Settings.configTarget("widget-system")), '{"kind":"widget","id":"system"}');
    compare(Settings.configTarget("widget-unknown"), null);
    compare(Settings.configTarget("plugin-weather"), null);
    compare(Settings.configTarget("plugin-local.Bad"), null);
    compare(Settings.configTarget("bar"), null);
    compare(Settings.configTarget(""), null);
    compare(Settings.configTarget(null), null);
  }

  function test_filter_pages_matches_registered_keywords() {
    const pages = [
      { id: "bar", label: "Bar", icon: "panel-top", component: {}, placement: "top", group: "desktop", keywords: ["panel", "taskbar", "clock"] },
      { id: "clock", label: "Time and Date", icon: "history", component: {}, placement: "top", group: "system", keywords: ["time", "date", "24h"] },
      { id: "media", label: "Media", icon: "volume-2", component: {}, placement: "top", group: "desktop", keywords: ["audio", "cava", "visualizer"] }
    ];
    compare(Settings.filterPages(pages, "cava").length, 1);
    compare(Settings.filterPages(pages, "cava")[0].id, "media");
    compare(Settings.filterPages(pages, "24h").length, 1);
    compare(Settings.filterPages(pages, "24h")[0].id, "clock");
    compare(Settings.filterPages(pages, "task").length, 1);
    compare(Settings.filterPages(pages, "task")[0].id, "bar");
    compare(Settings.filterPages(pages, "TIME").length, 1);
  }

  function test_next_nav_id_moves_and_wraps() {
    const ids = ["home", "bar", "power"];
    compare(Settings.nextNavId(ids, "bar", 1), "power");
    compare(Settings.nextNavId(ids, "power", 1), "home");
    compare(Settings.nextNavId(ids, "home", -1), "power");
    compare(Settings.nextNavId(ids, "missing", 1), "home");
    compare(Settings.nextNavId(ids, "missing", -1), "power");
    compare(Settings.nextNavId([], "home", 1), "");
  }

  function test_add_page_rejects_duplicate_id() {
    const first = Settings.addPage([], validPage());
    const again = validPage();
    const result = Settings.addPage(first.pages, again);
    verify(!result.ok);
    compare(result.error, "duplicate id");
    compare(result.pages.length, 1);
  }

  function test_remove_page() {
    const first = Settings.addPage([], validPage());
    const result = Settings.removePage(first.pages, "bar");
    verify(result.ok);
    compare(result.pages.length, 0);
    compare(Settings.removePage(first.pages, "missing").ok, false);
  }

  function test_plugin_page_id_length_and_newline() {
    const maxSlug = "a" + "b".repeat(47);
    verify(Settings.isValidId("plugin-local." + maxSlug));
    verify(!Settings.isValidId("plugin-local.ai-usage\n"));
  }

  function test_add_page_reports_first_error() {
    const page = { id: "Bar", label: "", icon: "", component: null, placement: "left" };
    compare(Settings.addPage([], page).error, "invalid id");
    const badLabel = validPage();
    badLabel.label = "";
    badLabel.icon = "";
    compare(Settings.addPage([], badLabel).error, "invalid label");
  }

  function test_ordered_pages_groups_top_first() {
    const input = [
      { id: "a", placement: "bottom" },
      { id: "b", placement: "top" },
      { id: "c", placement: "top" }
    ];
    const result = Settings.orderedPages(input);
    compare(result.length, 3);
    compare(result[0].id, "b");
    compare(result[1].id, "c");
    compare(result[2].id, "a");
    compare(input[0].id, "a");
  }

  function test_first_page_id_prefers_top() {
    compare(Settings.firstPageId([{ id: "a", placement: "bottom" }, { id: "b", placement: "top" }, { id: "c", placement: "top" }]), "b");
    compare(Settings.firstPageId([{ id: "a", placement: "bottom" }]), "a");
    compare(Settings.firstPageId([]), "");
  }

  function test_start_page_id_honors_request() {
    const pages = [{ id: "a", placement: "bottom" }, { id: "b", placement: "top" }, { id: "c", placement: "top" }];
    compare(Settings.startPageId(pages, "c"), "c");
    compare(Settings.startPageId(pages, "a"), "a");
    compare(Settings.startPageId(pages, ""), "b");
    compare(Settings.startPageId(pages, "zz"), "b");
    compare(Settings.startPageId(pages, undefined), "b");
    compare(Settings.startPageId([], "a"), "");
  }

  function test_next_index_moves_and_wraps() {
    compare(Settings.nextIndex(0, 1, 4), 1);
    compare(Settings.nextIndex(3, 1, 4), 0);
    compare(Settings.nextIndex(0, -1, 4), 3);
    compare(Settings.nextIndex(0, 1, 0), -1);
    compare(Settings.nextIndex(-1, 1, 3), 0);
    compare(Settings.nextIndex(7, -1, 3), 2);
  }

  function test_parse_theme_names_lists_stems() {
    compare(Settings.parseThemeNames("noir.json\nnoir-light.json\nREADME.md\nBad Name.json\n.hidden.json\nnoir.json\n"), ["noir", "noir-light"]);
  }

  function test_parse_theme_names_rejects_empty() {
    compare(Settings.parseThemeNames(""), []);
    compare(Settings.parseThemeNames(null), []);
    compare(Settings.parseThemeNames(42), []);
    compare(Settings.parseThemeNames("README.md\nnotes.txt\n"), []);
  }

  function test_merge_themes_prefers_user() {
    const result = Settings.mergeThemes(["noir", "noir-light"], ["sunrise", "noir"]);
    compare(JSON.stringify(result), '[{"name":"noir","source":"user"},{"name":"noir-light","source":"shipped"},{"name":"sunrise","source":"user"}]');
  }

  function test_clamp_height_rounds_and_clamps() {
    compare(Settings.clampHeight(34), 34);
    compare(Settings.clampHeight(15), 16);
    compare(Settings.clampHeight(121), 120);
    compare(Settings.clampHeight(33.6), 34);
    compare(Settings.clampHeight("34"), 34);
    compare(Settings.clampHeight(" 34 "), 34);
  }

  function test_clamp_height_rejects_non_numbers() {
    for (const value of [NaN, "x", "", Infinity, true, false, null, undefined]) {
      compare(Settings.clampHeight(value), null);
    }
  }

  function test_height_label_formats_value() {
    compare(Settings.heightLabel(34), "34 px");
    compare(Settings.heightLabel(null), "--");
  }

  function test_clamp_visualizer_intensity_rounds_and_clamps() {
    compare(Settings.clampVisualizerIntensity(150), 150);
    compare(Settings.clampVisualizerIntensity(153), 150);
    compare(Settings.clampVisualizerIntensity(155), 160);
    compare(Settings.clampVisualizerIntensity(10), 50);
    compare(Settings.clampVisualizerIntensity(250), 200);
    compare(Settings.clampVisualizerIntensity("150"), 150);
    compare(Settings.clampVisualizerIntensity(" 160 "), 160);
  }

  function test_clamp_visualizer_intensity_rejects_non_numbers() {
    for (const value of [NaN, "x", "", Infinity, true, false, null, undefined]) {
      compare(Settings.clampVisualizerIntensity(value), null);
    }
  }

  function test_visualizer_intensity_label_formats_value() {
    compare(Settings.intensityLabel(150), "150%");
    compare(Settings.intensityLabel(null), "--");
  }

  function test_edge_rows_list_modes_in_order() {
    var rows = Settings.edgeRows("edge", { top: "auto-hide", bottom: "visible", left: "hidden", right: "hidden" });
    compare(rows.length, 4);
    compare(rows[0], { edge: "top", mode: "auto-hide", primary: true });
    compare(rows[1], { edge: "bottom", mode: "visible", primary: true });
    compare(rows[2], { edge: "left", mode: "hidden", primary: false });
    compare(rows[3], { edge: "right", mode: "hidden", primary: false });
    var floating = Settings.edgeRows("floating", { top: "hidden", bottom: "hidden", left: "hidden", right: "hidden" });
    compare(floating[1], { edge: "bottom", mode: "hidden", primary: true });
    compare(floating[0].primary, false);
    var two = Settings.edgeRows("floating", { top: "visible", bottom: "visible", left: "hidden", right: "hidden" });
    compare(two[0].primary, true);
    compare(two[1].primary, false);
    var bad = Settings.edgeRows("edge", { top: { mode: "x" } });
    compare(bad[0], { edge: "top", mode: "hidden", primary: false });
    compare(bad[1].mode, "hidden");
  }

  // Quickshell.screens reaches JS as a list wrapper, not an Array:
  // Array.isArray is false for it, so the rows must read it by length.
  function test_monitor_rows_read_array_like_screen_lists() {
    var screens = {
      length: 2,
      0: { name: "eDP-1", model: "", width: 1920, height: 1080 },
      1: { name: "DP-1", model: "Dell U2720Q", width: 2560, height: 1440 }
    };
    var rows = Settings.monitorRows(screens, []);
    compare(rows.length, 2);
    compare(rows[1].name, "DP-1");
    compare(Settings.toggleMonitor(screens, [], "eDP-1", false), ["DP-1"]);
  }

  function test_monitor_rows_show_connected_outputs() {
    var screens = [
      { name: "eDP-1", model: "", width: 1920, height: 1080 },
      { name: "DP-1", model: "Dell U2720Q", width: 2560, height: 1440 }
    ];
    var rows = Settings.monitorRows(screens, []);
    compare(rows.length, 2);
    compare(rows[0].name, "eDP-1");
    compare(rows[0].detail, "Built-in, 1920x1080");
    compare(rows[0].enabled, true);
    compare(rows[0].locked, false);
    compare(rows[1].detail, "Dell U2720Q, 2560x1440");
    var one = Settings.monitorRows(screens, ["DP-1"]);
    compare(one[0].enabled, false);
    compare(one[0].locked, false);
    compare(one[1].enabled, true);
    compare(one[1].locked, true);
    var gone = Settings.monitorRows([screens[0]], ["DP-1"]);
    compare(gone.length, 1);
    compare(gone[0].name, "eDP-1");
    compare(gone[0].enabled, true);
    var lvds = Settings.monitorRows([{ name: "LVDS-1", model: "", width: 1366, height: 768 }], []);
    compare(lvds[0].detail, "Built-in, 1366x768");
    var hdmi = Settings.monitorRows([{ name: "HDMI-1", model: "", width: 1920, height: 1080 }], []);
    compare(hdmi[0].detail, "External, 1920x1080");
  }

  function test_toggle_monitor_writes_explicit_list() {
    var screens = [{ name: "eDP-1" }, { name: "DP-1" }];
    compare(Settings.toggleMonitor(screens, [], "eDP-1", false), ["DP-1"]);
    compare(Settings.toggleMonitor(screens, ["DP-1"], "DP-1", false), ["DP-1"]);
    compare(Settings.toggleMonitor(screens, [], "DP-1", true), ["eDP-1", "DP-1"]);
    compare(Settings.toggleMonitor(screens, ["DP-1", "HDMI-1"], "eDP-1", true), ["eDP-1", "DP-1", "HDMI-1"]);
    compare(Settings.toggleMonitor(screens, ["DP-1"], "eDP-1", false), ["DP-1"]);
    compare(Settings.toggleMonitor(screens, ["DP-1"], "HDMI-9", true), ["DP-1"]);
  }

  // The collapsed navigation rail lists every visible page in nav order,
  // with a separator mark before each group after the first and before the
  // bottom pages.
  function test_rail_entries_flatten_groups_and_bottom() {
    var groups = [
      { group: "home", label: "", pages: [{ id: "home", icon: "layout-dashboard", label: "Home" }] },
      { group: "look", label: "Look", pages: [
        { id: "theme", icon: "palette", label: "Theme" },
        { id: "wallpaper", icon: "image", label: "Wallpaper" }] }
    ];
    var bottom = [{ id: "about", icon: "circle-help", label: "About" }];
    var rail = Settings.railEntries(groups, bottom);
    compare(rail.map(function (e) { return e.id; }), ["home", "theme", "wallpaper", "about"]);
    compare(rail.map(function (e) { return e.separator; }), [false, true, false, true]);
    compare(rail[1].icon, "palette");
    compare(rail[1].label, "Theme");
    compare(Settings.railEntries([], []), []);
    compare(Settings.railEntries(null, undefined), []);
  }

  // How open the navigation is while it springs between the rail and the
  // full list: 0 at the rail width, 1 at the full width, clamped so the
  // overshoot of the spring never goes past either end.
  function test_nav_progress_follows_the_width_and_clamps() {
    compare(Settings.navProgress(56, 56, 248), 0);
    compare(Settings.navProgress(248, 56, 248), 1);
    compare(Settings.navProgress(152, 56, 248), 0.5);
    compare(Settings.navProgress(270, 56, 248), 1);
    compare(Settings.navProgress(40, 56, 248), 0);
    compare(Settings.navProgress(100, 100, 100), 1);
    compare(Settings.navProgress("x", 56, 248), 0);
  }
}
