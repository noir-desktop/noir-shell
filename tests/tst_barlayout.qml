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

  function test_move_item_single_within_and_across_groups() {
    var layout = BarLayout.defaultSingleLayout();
    // Move "launcher" (leading[0]) to index 2 in leading (after "workspaces")
    var moved = BarLayout.moveItemSingle(layout, "launcher", "leading", 2);
    compare(moved.leading[0], "workspaces");
    compare(moved.leading[1], "launcher");
    compare(moved.leading[2], "media");

    // Move "clock" from center to leading[0]
    var moved2 = BarLayout.moveItemSingle(moved, "clock", "leading", 0);
    compare(moved2.leading[0], "clock");
    compare(moved2.center.length, 0);
  }

  function test_move_item_four_across_bars() {
    var layout = BarLayout.defaultFourLayout();
    // Move "media" from left.leading to right.trailing[0]
    var moved = BarLayout.moveItemFour(layout, "media", "right", "trailing", 0);
    compare(moved.left.leading.indexOf("media"), -1);
    compare(moved.right.trailing[0], "media");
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
}
