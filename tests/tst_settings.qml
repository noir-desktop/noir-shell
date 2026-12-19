import QtQuick
import QtTest
import "../shell/lib/settings.js" as Settings

// Unit tests for the settings page registry, theme listing and bar height
// helpers. Pure logic, no compositor needed.
TestCase {
  name: "SettingsRegistry"

  function validPage() {
    return { id: "bar", label: "Bar", icon: "panel-top", component: {}, placement: "top" };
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
}
