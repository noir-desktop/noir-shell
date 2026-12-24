import QtQuick
import QtTest
import "../shell/lib/barlayout.js" as BarLayout

TestCase {
  id: testCase
  name: "BarLayout"

  function test_default_layouts_contain_all_items_once() {
    var single = BarLayout.defaultSingleLayout();
    var seenSingle = {};
    var groups = ["leading", "center", "trailing"];
    for (var g = 0; g < groups.length; g++) {
      var list = single[groups[g]];
      for (var i = 0; i < list.length; i++) {
        verify(!seenSingle[list[i]], "duplicate in single: " + list[i]);
        seenSingle[list[i]] = true;
      }
    }
    compare(Object.keys(seenSingle).length, BarLayout.ITEM_IDS.length);

    var four = BarLayout.defaultFourLayout();
    var seenFour = {};
    var edges = ["top", "bottom", "left", "right"];
    for (var e = 0; e < edges.length; e++) {
      for (var g2 = 0; g2 < groups.length; g2++) {
        var list2 = four[edges[e]][groups[g2]];
        for (var j = 0; j < list2.length; j++) {
          verify(!seenFour[list2[j]], "duplicate in four: " + list2[j]);
          seenFour[list2[j]] = true;
        }
      }
    }
    compare(Object.keys(seenFour).length, BarLayout.ITEM_IDS.length);
  }

  function test_normalize_deduplicates_and_recovers_missing_items() {
    var rawSingle = {
      leading: ["clock", "clock", "unknown-widget"],
      center: ["launcher"],
      trailing: []
    };
    var norm = BarLayout.normalizeSingleLayout(rawSingle);
    compare(norm.leading[0], "clock");
    compare(norm.leading.indexOf("unknown-widget"), -1);
    compare(norm.center[0], "launcher");
    // Missing items are restored to their default groups.
    verify(norm.leading.indexOf("workspaces") !== -1);
    verify(norm.trailing.indexOf("session") !== -1);

    var total = norm.leading.length + norm.center.length + norm.trailing.length;
    compare(total, BarLayout.ITEM_IDS.length);
  }

  function test_legacy_usage_placement_migrates() {
    const layout = BarLayout.normalizeFourLayout({ right: { leading: ["ai"] } }, ["local.ai-usage"]);
    compare(layout.right.leading[0], "local.ai-usage");
    verify(!layout.bottom.center.includes("local.ai-usage"));
    compare(BarLayout.normalizeHiddenItems(["ai"]), ["local.ai-usage"]);
  }

  function test_independent_local_plugins() {
    const ids = ["local.counter", "local.timer"];
    const legacy = BarLayout.normalizeFourLayout({ bottom: { leading: ["settings", "plugins"], center: [], trailing: [] } });
    const expanded = BarLayout.normalizeFourLayout(legacy, ids);
    compare(expanded.bottom.leading.slice(0, 3), ["settings", "local.counter", "local.timer"]);
    const moved = BarLayout.moveItemFour(expanded, "local.timer", "top", "center", 0);
    compare(moved.top.center[0], "local.timer");
    verify(moved.bottom.leading.indexOf("local.counter") >= 0);
    verify(moved.bottom.leading.indexOf("local.timer") < 0);
    const restored = BarLayout.normalizeFourLayout(moved, ids);
    compare(restored.top.center[0], "local.timer");
    verify(BarLayout.toggleHiddenItem([], "local.timer").includes("local.timer"));
    verify(!BarLayout.isKnownItem("local../bad"));
  }

  function test_local_plugin_layout_round_trip() {
    const raw = { leading: ["local.counter", "plugins"], center: ["local.timer"], trailing: [] };
    const layout = BarLayout.normalizeSingleLayout(raw, ["local.counter", "local.timer", "local.new"]);
    compare(layout.leading.slice(0, 2), ["local.counter", "local.new"]);
    compare(layout.center[0], "local.timer");
    verify(!layout.leading.includes("plugins"));
    const perEdge = {
      top: { leading: [], center: [], trailing: [] },
      bottom: layout,
      left: { leading: [], center: [], trailing: [] },
      right: { leading: [], center: [], trailing: [] }
    };
    const entries = BarLayout.boardEntries(perEdge);
    compare(entries.length, 12);
    const bottomLeading = entries.filter(entry => entry.path[2] === "bottom" && entry.path[3] === "leading")[0];
    compare(bottomLeading.value.slice(0, 2), ["local.counter", "local.new"]);
    verify(BarLayout.normalizeSingleLayout(layout, []).center.includes("local.timer"));
  }

  function test_move_item_single_within_and_across_groups() {
    var items = BarLayout.normalizeBarItems(undefined, { layout: "single", singleEdge: "bottom" });
    // Move "launcher" (leading[0]) to index 2 in leading (after "workspaces")
    var moved = BarLayout.moveItem(items, "launcher", { edge: "bottom", group: "leading", index: 2 });
    verify(moved.ok);
    compare(moved.layout.bottom.leading[0], "workspaces");
    compare(moved.layout.bottom.leading[1], "launcher");
    compare(moved.layout.bottom.leading[2], "media");

    // Move "clock" from center to leading[0]
    var moved2 = BarLayout.moveItem(moved.layout, "clock", { edge: "bottom", group: "leading", index: 0 });
    verify(moved2.ok);
    compare(moved2.layout.bottom.leading[0], "clock");
    compare(moved2.layout.bottom.center.length, 0);
  }

  function test_move_item_four_across_bars() {
    var layout = BarLayout.defaultFourLayout();
    // Move "media" from left.leading to right.trailing[0]
    var moved = BarLayout.moveItemFour(layout, "media", "right", "trailing", 0);
    compare(moved.left.leading.indexOf("media"), -1);
    compare(moved.right.trailing[0], "media");
  }

  function test_drop_index_accounts_for_hidden_items() {
    const bar = { edge: "bottom", x: 0, y: 0, width: 1000, height: 36, vertical: false,
      groups: { leading: { x: 0, y: 0, width: 100, height: 36, items: [
        { id: "local.counter", index: 2, x: 10, y: 2, width: 28, height: 28 },
        { id: "local.timer", index: 5, x: 43, y: 2, width: 28, height: 28 }
      ] } } };
    compare(BarLayout.hitTestTarget({ pointerX: 45, pointerY: 15, bars: [bar] }).insertIndex, 5);
    compare(BarLayout.hitTestTarget({ pointerX: 80, pointerY: 15, bars: [bar] }).insertIndex, 6);
  }

  function test_hit_test_target_selects_bar_group_and_index() {
    var bars = [
      {
        edge: "top",
        x: 0, y: 0, width: 1000, height: 36, vertical: false,
        groups: {
          leading: {
            x: 12, y: 0, width: 120, height: 36,
            items: [
              { id: "launcher", x: 12, y: 4, width: 28, height: 28 },
              { id: "workspaces", x: 48, y: 4, width: 84, height: 28 }
            ]
          },
          center: {
            x: 450, y: 0, width: 100, height: 36,
            items: [
              { id: "clock", x: 450, y: 4, width: 100, height: 28 }
            ]
          },
          trailing: {
            x: 800, y: 0, width: 188, height: 36,
            items: [
              { id: "wifi", x: 800, y: 4, width: 28, height: 28 },
              { id: "audio", x: 832, y: 4, width: 28, height: 28 }
            ]
          }
        }
      },
      {
        edge: "bottom",
        x: 0, y: 764, width: 1000, height: 36, vertical: false,
        groups: {
          leading: { x: 12, y: 764, width: 100, height: 36, items: [] },
          center: { x: 500, y: 764, width: 0, height: 36, items: [] },
          trailing: { x: 900, y: 764, width: 88, height: 36, items: [] }
        }
      }
    ];

    // Drop before workspaces on top bar
    var hit1 = BarLayout.hitTestTarget({
      pointerX: 55, pointerY: 18, bars: bars
    });
    verify(hit1 !== null);
    compare(hit1.edge, "top");
    compare(hit1.group, "leading");
    compare(hit1.insertIndex, 1);

    // Drop into empty center of bottom bar
    var hit2 = BarLayout.hitTestTarget({
      pointerX: 500, pointerY: 780, bars: bars
    });
    verify(hit2 !== null);
    compare(hit2.edge, "bottom");
    compare(hit2.group, "center");
    compare(hit2.insertIndex, 0);

    // Drop in the middle of the screen -> null
    var hit3 = BarLayout.hitTestTarget({
      pointerX: 500, pointerY: 400, bars: bars
    });
    compare(hit3, null);
  }

  function test_item_labels_and_step_in_group() {
    compare(BarLayout.itemLabel("launcher"), "Launcher");
    compare(BarLayout.itemLabel("local.ai-usage"), "local.ai-usage");
    compare(BarLayout.itemLabel("wifi"), "Wi-Fi");

    var single = BarLayout.normalizeBarItems(undefined, { layout: "single", singleEdge: "bottom" });
    var movedDown = BarLayout.stepItem(single, "bottom", "launcher", "right");
    verify(movedDown.ok);
    compare(movedDown.layout.bottom.leading[0], "workspaces");
    compare(movedDown.layout.bottom.leading[1], "launcher");

    var movedUp = BarLayout.stepItem(movedDown.layout, "bottom", "launcher", "left");
    verify(movedUp.ok);
    compare(movedUp.layout.bottom.leading[0], "launcher");

    // Moving past start/end stays unchanged
    var atStart = BarLayout.stepItem(single, "bottom", "launcher", "left");
    verify(!atStart.ok);
    compare(atStart.layout.bottom.leading[0], "launcher");

    var four = BarLayout.defaultFourLayout();
    var movedFour = BarLayout.stepItemFour(four, "top", "workspaces", -1);
    compare(movedFour.top.leading[0], "workspaces");
    compare(movedFour.top.leading[1], "launcher");

    var boarded = BarLayout.boardEntries(single);
    compare(boarded.length, 12);
    compare(boarded[0].path, ["bar", "items", "top", "leading"]);
    var bottomLeading = boarded.filter(entry => entry.path[2] === "bottom" && entry.path[3] === "leading")[0];
    compare(bottomLeading.value[0], "launcher");

    var fourEntries = BarLayout.configEntriesForFour(four);
    compare(fourEntries.length, 12);
    compare(fourEntries[0].path[2], "four");
  }

  function test_sidebar_item_in_defaults() {
    verify(BarLayout.ITEM_IDS.indexOf("sidebar") !== -1);
    compare(BarLayout.ITEM_LABELS.sidebar, "Widget sidebar");
    var single = BarLayout.defaultSingleLayout();
    compare(single.trailing[single.trailing.indexOf("sidebar") + 1], "plugins");
    var four = BarLayout.defaultFourLayout();
    var topTrailing = four.top.trailing;
    compare(topTrailing[topTrailing.indexOf("sidebar") - 1], "notifications");
    // Saved layouts without the item gain it at the default spot.
    var restored = BarLayout.normalizeSingleLayout({ leading: [], center: [], trailing: [] });
    verify(restored.trailing.indexOf("sidebar") !== -1);
    verify(BarLayout.isKnownItem("sidebar"));
  }

  function test_hidden_items_toggle_and_normalize() {
    compare(BarLayout.normalizeHiddenItems(undefined).length, 0);
    compare(BarLayout.normalizeHiddenItems(["weather", "weather", "unknown"]).length, 1);
    compare(BarLayout.normalizeHiddenItems(["weather", "weather", "unknown"])[0], "weather");

    var added = BarLayout.toggleHiddenItem([], "media");
    compare(added.length, 1);
    compare(added[0], "media");

    var removed = BarLayout.toggleHiddenItem(added, "media");
    compare(removed.length, 0);
  }

  function test_settings_page_for_item() {
    var pages = [
      { id: "bar" },
      { id: "widgets" },
      { id: "wallpaper" },
      { id: "media" },
      { id: "power" },
      { id: "plugins" },
      { id: "launcher" },
      { id: "plugin-local.tasks" }
    ];
    compare(BarLayout.settingsPageForItem("local.tasks", pages), "plugin-local.tasks");
    compare(BarLayout.settingsPageForItem("local.notes", pages), "plugin-local.notes");
    compare(BarLayout.settingsPageForItem("local.noir-launcher", pages), "launcher");
    compare(BarLayout.settingsPageForItem("wallpaper", pages), "wallpaper");
    compare(BarLayout.settingsPageForItem("media", pages), "media");
    compare(BarLayout.settingsPageForItem("battery", pages), "power");
    compare(BarLayout.settingsPageForItem("sidebar", pages), "widgets");
    compare(BarLayout.settingsPageForItem("settings", pages), "");
    compare(BarLayout.settingsPageForItem("clock", pages), "clock");
    compare(BarLayout.settingsPageForItem("weather", pages), "weather");
  }

  function test_disabled_local_plugins_filtered_from_bar_list() {
    var filtered = BarLayout.filterEnabledBarItems(
      ["launcher", "local.tasks", "local.disabled"],
      ["local.tasks"]
    );
    compare(filtered, ["launcher", "local.tasks"]);
    compare(BarLayout.filterEnabledBarItems(null, ["local.tasks"]), []);
  }

  function test_bar_owns_item_reads_one_edge() {
    var items = BarLayout.normalizeBarItems(undefined, { layout: "four", singleEdge: "bottom" });
    verify(BarLayout.barOwnsItem("top", "clock", items));
    verify(!BarLayout.barOwnsItem("bottom", "clock", items));
    verify(BarLayout.barOwnsItem("left", "media", items));
    verify(!BarLayout.barOwnsItem("top", "media", items));
    verify(!BarLayout.barOwnsItem("bottom", "bogus", items));
  }

  function test_move_item_between_bars_and_groups() {
    var items = BarLayout.normalizeBarItems(undefined, { layout: "four", singleEdge: "bottom" });
    var moved = BarLayout.moveItem(items, "clock", { edge: "bottom", group: "trailing", index: 0 });
    verify(moved.ok);
    compare(moved.layout.bottom.trailing[0], "clock");
    verify(moved.layout.top.center.indexOf("clock") === -1);
    // The input layout is unchanged.
    verify(items.top.center.indexOf("clock") !== -1);
  }

  function test_move_item_reorders_within_group_and_clamps() {
    var items = BarLayout.normalizeBarItems(undefined, { layout: "single", singleEdge: "bottom" });
    var first = items.bottom.leading[0];
    var reordered = BarLayout.moveItem(items, first, { edge: "bottom", group: "leading", index: 99 });
    verify(reordered.ok);
    compare(reordered.layout.bottom.leading[reordered.layout.bottom.leading.length - 1], first);
  }

  function test_move_item_rejects_unknown_id_and_bad_target() {
    var items = BarLayout.normalizeBarItems(undefined, { layout: "single", singleEdge: "bottom" });
    var unknown = BarLayout.moveItem(items, "bogus", { edge: "top", group: "leading", index: 0 });
    verify(!unknown.ok);
    var badEdge = BarLayout.moveItem(items, "clock", { edge: "diagonal", group: "leading", index: 0 });
    verify(!badEdge.ok);
    var badGroup = BarLayout.moveItem(items, "clock", { edge: "top", group: "middle", index: 0 });
    verify(!badGroup.ok);
  }

  function test_board_entries_cover_every_edge_and_group() {
    var items = BarLayout.normalizeBarItems(undefined, { layout: "single", singleEdge: "bottom" });
    var entries = BarLayout.boardEntries(items);
    compare(entries.length, 12);
    compare(entries[0].path, ["bar", "items", "top", "leading"]);
    compare(entries[11].path, ["bar", "items", "right", "trailing"]);
    var bottomLeading = entries.filter(entry => entry.path[2] === "bottom" && entry.path[3] === "leading")[0];
    compare(bottomLeading.value, ["launcher", "workspaces", "media"]);
  }

  function test_normalize_bar_items_defaults_to_single_on_bottom() {
    var items = BarLayout.normalizeBarItems(undefined, { layout: "single", singleEdge: "bottom" });
    compare(items.bottom.leading, ["launcher", "workspaces", "media"]);
    compare(items.bottom.center, ["clock"]);
    compare(items.top.leading, []);
    compare(items.left.leading, []);
    compare(items.right.leading, []);
  }

  function test_normalize_bar_items_legacy_four() {
    var items = BarLayout.normalizeBarItems(undefined, { layout: "four", singleEdge: "bottom" });
    var four = BarLayout.defaultFourLayout();
    compare(items.top, four.top);
    compare(items.bottom, four.bottom);
    compare(items.left, four.left);
    compare(items.right, four.right);
  }

  function test_normalize_bar_items_new_shape_wins() {
    var items = BarLayout.normalizeBarItems(
      { top: { leading: ["clock", "bogus"] } },
      { layout: "four", singleEdge: "bottom" }
    );
    compare(items.top.leading[0], "clock");
    verify(items.top.leading.indexOf("bogus") === -1);
    // Missing edges fall back to the legacy shape, then to the defaults.
    compare(items.bottom.leading[0], "settings");
    // The id appears only once across every edge and group.
    var seen = {};
    var total = 0;
    for (const edge of ["top", "bottom", "left", "right"]) {
      for (const group of ["leading", "center", "trailing"]) {
        for (const id of items[edge][group]) {
          verify(!seen[id], "duplicate: " + id);
          seen[id] = true;
          total++;
        }
      }
    }
    compare(total, BarLayout.ITEM_IDS.length);
  }

  function test_hide_and_show_keep_item_in_group() {
    var items = BarLayout.normalizeBarItems(undefined, { layout: "single", singleEdge: "bottom" });
    var hidden = BarLayout.hideItem(items, [], "wifi");
    verify(hidden.ok);
    compare(hidden.hidden, ["wifi"]);
    compare(hidden.layout.bottom.trailing.indexOf("wifi") !== -1, true);
    var shown = BarLayout.showItem(hidden.layout, hidden.hidden, "wifi");
    verify(shown.ok);
    compare(shown.hidden, []);
    compare(shown.layout.bottom.trailing.indexOf("wifi") !== -1, true);
    var unknown = BarLayout.hideItem(items, ["wifi"], "bogus");
    verify(!unknown.ok);
    compare(unknown.hidden, ["wifi"]);
    var unknownShow = BarLayout.showItem(items, [], "bogus");
    verify(!unknownShow.ok);
    // Plugin ids hide and show like built-in ids.
    var pluginHidden = BarLayout.hideItem(items, [], "local.timer");
    verify(pluginHidden.ok);
    compare(pluginHidden.hidden, ["local.timer"]);
    var pluginShown = BarLayout.showItem(pluginHidden.layout, pluginHidden.hidden, "local.timer");
    verify(pluginShown.ok);
    compare(pluginShown.hidden, []);
  }

  function test_step_item_moves_within_and_across_groups() {
    var items = BarLayout.normalizeBarItems(undefined, { layout: "four", singleEdge: "bottom" });
    // Right inside top.leading: launcher[0], workspaces[1].
    var right = BarLayout.stepItem(items, "top", "launcher", "right");
    verify(right.ok);
    compare(right.layout.top.leading, ["workspaces", "launcher"]);
    // Past the end of leading enters center at index 0.
    var across = BarLayout.stepItem(right.layout, "top", "launcher", "right");
    verify(across.ok);
    compare(across.layout.top.center[0], "launcher");
    verify(across.layout.top.leading.indexOf("launcher") === -1);
    // Past the start of center enters leading at its end.
    var back = BarLayout.stepItem(across.layout, "top", "launcher", "left");
    verify(back.ok);
    compare(back.layout.top.leading[back.layout.top.leading.length - 1], "launcher");
    // At the outer start nothing moves.
    var stuck = BarLayout.stepItem(items, "top", "launcher", "left");
    verify(!stuck.ok);
  }

  function test_step_item_jumps_between_bars() {
    var items = BarLayout.normalizeBarItems(undefined, { layout: "four", singleEdge: "bottom" });
    var down = BarLayout.stepItem(items, "top", "clock", "down");
    verify(down.ok);
    compare(down.layout.bottom.center[0], "clock");
    var up = BarLayout.stepItem(down.layout, "bottom", "clock", "up");
    verify(up.ok);
    compare(up.layout.top.center[0], "clock");
    var side = BarLayout.stepItem(items, "left", "media", "right");
    verify(side.ok);
    compare(side.layout.right.leading[0], "media");
    verify(side.layout.left.leading.indexOf("media") === -1);
    var unknown = BarLayout.stepItem(items, "top", "bogus", "right");
    verify(!unknown.ok);
  }

  function test_zone_index_at_counts_midpoints_before_point() {
    var rects = [
      { x: 0, y: 0, width: 28, height: 28 },
      { x: 33, y: 0, width: 28, height: 28 }
    ];
    compare(BarLayout.zoneIndexAt(rects, 0, 14, false), 0);
    compare(BarLayout.zoneIndexAt(rects, 20, 14, false), 1);
    compare(BarLayout.zoneIndexAt(rects, 100, 14, false), 2);
    compare(BarLayout.zoneIndexAt([], 10, 10, false), 0);
    var tall = [
      { x: 0, y: 0, width: 28, height: 28 },
      { x: 0, y: 33, width: 28, height: 28 }
    ];
    compare(BarLayout.zoneIndexAt(tall, 14, 10, true), 0);
    compare(BarLayout.zoneIndexAt(tall, 14, 20, true), 1);
    compare(BarLayout.zoneIndexAt(tall, 14, 50, true), 2);
    compare(BarLayout.zoneIndexAt(tall, 14, 100, true), 2);
  }

  function test_item_icons_match_shipped_files() {
    for (const id of BarLayout.ITEM_IDS) {
      const icon = BarLayout.itemIcon(id);
      verify(icon !== "", "missing icon for " + id);
      verify(iconFileExists(icon), "missing file for " + id + ": " + icon);
    }
    compare(BarLayout.itemIcon("local.tasks"), "package");
    verify(iconFileExists("package"));
  }

  function iconFileExists(name) {
    var xhr = new XMLHttpRequest();
    xhr.open("GET", "../shell/ui/icons/" + name + ".svg", false);
    try {
      xhr.send();
    } catch (e) {
      return false;
    }
    return xhr.status === 200 || xhr.responseText.length > 0;
  }

  // The Widget sidebar chip uses the same icon as the bar item, which
  // follows the edge the sidebar opens on.
  function test_item_icon_of_the_sidebar_follows_its_edge() {
    compare(BarLayout.itemIcon("sidebar", { sidebarEdge: "left" }), "panel-left");
    compare(BarLayout.itemIcon("sidebar", { sidebarEdge: "right" }), "panel-right");
    compare(BarLayout.itemIcon("sidebar"), "panel-right");
    compare(BarLayout.itemIcon("clock", { sidebarEdge: "left" }), "history");
  }
}
