import QtQuick
import QtTest
import "../shell/lib/config.js" as ConfigModule
import "../shell/lib/widgets.js" as Widgets
import "../shell/lib/widgetsidebar.js" as Sidebar

TestCase {
  name: "WidgetSidebar"

  function test_drop_zone_right() {
    compare(Sidebar.dropZone({ width: 1920, height: 1080 }, "right", 96),
      { x: 1920 - 96, y: 0, width: 96, height: 1080 });
  }

  function test_drop_zone_left() {
    compare(Sidebar.dropZone({ width: 1920, height: 1080 }, "left", 96),
      { x: 0, y: 0, width: 96, height: 1080 });
  }

  function test_drop_zone_invalid_edge_counts_as_right() {
    compare(Sidebar.dropZone({ width: 800, height: 600 }, "top", 96),
      { x: 800 - 96, y: 0, width: 96, height: 600 });
    compare(Sidebar.dropZone({ width: 800, height: 600 }, undefined, 96),
      { x: 800 - 96, y: 0, width: 96, height: 600 });
  }

  function test_hits_drop_zone() {
    var zone = { x: 1824, y: 0, width: 96, height: 1080 };
    verify(Sidebar.hitsDropZone({ x: 1700, y: 500, width: 320, height: 200 }, zone));
    verify(!Sidebar.hitsDropZone({ x: 100, y: 100, width: 320, height: 200 }, zone));
  }

  function test_docked_ids_sorted_with_tie_break() {
    var ids = ["clock", "system", "weather", "music"];
    var layout = {
      clock: { docked: true, dock_order: 2 },
      system: { docked: false, dock_order: 0 },
      weather: { docked: true, dock_order: 1 },
      music: { docked: true, dock_order: 1 }
    };
    compare(Sidebar.dockedIds(ids, layout), ["weather", "music", "clock"]);
  }

  function test_docked_ids_empty() {
    compare(Sidebar.dockedIds(["clock"], { clock: { docked: false, dock_order: 0 } }), []);
    compare(Sidebar.dockedIds([], {}), []);
  }

  function test_desktop_ids() {
    var ids = ["clock", "system", "weather"];
    var layout = {
      clock: { docked: true, dock_order: 1 },
      system: { docked: false, dock_order: 0 }
    };
    compare(Sidebar.desktopIds(ids, layout), ["system", "weather"]);
  }

  function test_next_dock_order() {
    compare(Sidebar.nextDockOrder([], {}), 1);
    compare(Sidebar.nextDockOrder(["clock"], { clock: { docked: false, dock_order: 5 } }), 1);
    var layout = {
      a: { docked: true, dock_order: 1 },
      b: { docked: true, dock_order: 3 },
      c: { docked: false, dock_order: 50 }
    };
    compare(Sidebar.nextDockOrder(["a", "b", "c"], layout), 4);
    compare(Sidebar.nextDockOrder(["a"], { a: { docked: true, dock_order: 999 } }), 999);
  }

  function test_panel_rect() {
    compare(Sidebar.panelRect({ width: 1920, height: 1080 }, "right", 376, 16),
      { x: 1920 - 16 - 376, y: 16, width: 376, height: 1080 - 32 });
    compare(Sidebar.panelRect({ width: 1920, height: 1080 }, "left", 376, 16),
      { x: 16, y: 16, width: 376, height: 1080 - 32 });
    compare(Sidebar.panelRect({ width: 800, height: 600 }, "top", 376, 16),
      { x: 800 - 16 - 376, y: 16, width: 376, height: 600 - 32 });
  }

  function test_sidebar_card_size_builtin() {
    compare(Sidebar.sidebarCardSize("music", 224, 344), { width: 344, height: 224 });
  }

  function test_sidebar_card_size_missing_height_uses_default() {
    compare(Sidebar.sidebarCardSize("clock", undefined, 344), { width: 344, height: 114 });
  }

  function test_sidebar_card_size_plugin_fallback() {
    var sized = Sidebar.sidebarCardSize("local.demo", undefined, 344);
    compare(sized.width, 344);
    verify(sized.height >= 120);
  }

  function test_sidebar_card_size_clamps_to_limits() {
    compare(Sidebar.sidebarCardSize("calendar", 100, 344), { width: 344, height: 240 });
  }

  function test_dock_drop_order() {
    var area = { width: 1920, height: 1080 };
    var layout = { music: { docked: true, dock_order: 2 } };
    // Card center inside the right-edge sidebar panel (1528..1904) docks when sidebar is open.
    compare(Sidebar.dockDropOrder({ x: 1450, y: 500 }, { width: 320, height: 200 },
      "DP-1", "DP-1", area, "right", ["music", "clock"], layout, true), 3);
    // Same drop while the sidebar is closed saves a desktop position instead of docking.
    compare(Sidebar.dockDropOrder({ x: 1450, y: 500 }, { width: 320, height: 200 },
      "DP-1", "DP-1", area, "right", ["music", "clock"], layout, false), -1);
    // Same drop on another output saves a position.
    compare(Sidebar.dockDropOrder({ x: 1450, y: 500 }, { width: 320, height: 200 },
      "DP-2", "DP-1", area, "right", ["music", "clock"], layout, true), -1);
    // Drop outside the panel on the host output saves a position.
    compare(Sidebar.dockDropOrder({ x: 100, y: 100 }, { width: 320, height: 200 },
      "DP-1", "DP-1", area, "right", ["music", "clock"], layout, true), -1);
    // Left edge mirrors the panel (16..392).
    compare(Sidebar.dockDropOrder({ x: 40, y: 500 }, { width: 320, height: 200 },
      "DP-1", "DP-1", area, "left", ["music"], {}, true), 1);
  }

  function test_reset_undocks_every_card() {
    var entries = Widgets.resetEntries(["clock", "system"], {}, [{ monitor: "", width: 1852, height: 1012 }]);
    var docked = entries.filter(function (entry) {
      return entry.path[3] === "docked";
    });
    verify(docked.length > 0);
    for (var i = 0; i < docked.length; i++) {
      compare(docked[i].value, false);
    }
    var orders = entries.filter(function (entry) {
      return entry.path[3] === "dock_order";
    });
    verify(orders.length > 0);
    for (var j = 0; j < orders.length; j++) {
      compare(orders[j].value, 0);
    }
    var result = ConfigModule.setConfigValues("{}", entries);
    verify(result.ok);
    verify(ConfigModule.parseConfig(result.text).valid);
  }

  function test_move_id_to() {
    compare(Sidebar.moveIdTo(["a", "b", "c"], 0, 2), ["b", "c", "a"]);
    compare(Sidebar.moveIdTo(["a", "b", "c"], 2, 0), ["c", "a", "b"]);
    compare(Sidebar.moveIdTo(["a", "b", "c"], 1, 1), ["a", "b", "c"]);
    compare(Sidebar.moveIdTo(["a", "b", "c"], 0, 9), ["b", "c", "a"]);
    compare(Sidebar.moveIdTo(["a", "b", "c"], 2, -4), ["c", "a", "b"]);
    compare(Sidebar.moveIdTo(["a", "b", "c"], -1, 1), ["a", "b", "c"]);
    compare(Sidebar.moveIdTo(["a", "b", "c"], 3, 0), ["a", "b", "c"]);
    compare(Sidebar.moveIdTo([], 0, 0), []);
  }

  function test_move_id() {
    compare(Sidebar.moveId(["a", "b", "c"], "b", 1), ["a", "c", "b"]);
    compare(Sidebar.moveId(["a", "b", "c"], "b", -1), ["b", "a", "c"]);
    compare(Sidebar.moveId(["a", "b", "c"], "a", -1), ["a", "b", "c"]);
    compare(Sidebar.moveId(["a", "b", "c"], "c", 1), ["a", "b", "c"]);
    compare(Sidebar.moveId(["a", "b", "c"], "x", 1), ["a", "b", "c"]);
    compare(Sidebar.moveId(["a"], "a", 1), ["a"]);
  }

  function test_dock_order_entries() {
    var entries = Sidebar.dockOrderEntries(["a", "b"]);
    compare(entries.length, 2);
    compare(entries[0].path, ["widgets", "layout", "a", "dock_order"]);
    compare(entries[0].value, 1);
    compare(entries[1].path, ["widgets", "layout", "b", "dock_order"]);
    compare(entries[1].value, 2);
    compare(Sidebar.dockOrderEntries([]), []);
  }

  function test_insert_index_at() {
    var heights = [100, 200, 150];
    compare(Sidebar.insertIndexAt(heights, 16, -10), 0);
    compare(Sidebar.insertIndexAt(heights, 16, 50), 0);
    compare(Sidebar.insertIndexAt(heights, 16, 107), 0);
    compare(Sidebar.insertIndexAt(heights, 16, 108), 1);
    compare(Sidebar.insertIndexAt(heights, 16, 200), 1);
    compare(Sidebar.insertIndexAt(heights, 16, 323), 1);
    compare(Sidebar.insertIndexAt(heights, 16, 324), 2);
    compare(Sidebar.insertIndexAt(heights, 16, 400), 2);
    compare(Sidebar.insertIndexAt(heights, 16, 481), 2);
    compare(Sidebar.insertIndexAt(heights, 16, 482), 3);
    compare(Sidebar.insertIndexAt(heights, 16, 900), 3);
    compare(Sidebar.insertIndexAt([], 16, 50), 0);
  }

  function test_reorder_offsets() {
    // Dragging the first card to the end shifts the siblings up by its
    // height plus spacing; the dragged slot follows the pointer instead.
    compare(Sidebar.reorderOffsets([100, 200, 150], 16, 0, 2), [0, -116, -116]);
    // Dragging the last card to the top shifts the siblings down.
    compare(Sidebar.reorderOffsets([100, 200, 150], 16, 2, 0), [166, 166, 0]);
    // No move, no offsets; invalid slots never move anything.
    compare(Sidebar.reorderOffsets([100, 200, 150], 16, 1, 1), [0, 0, 0]);
    compare(Sidebar.reorderOffsets([100, 200, 150], 16, -1, 2), [0, 0, 0]);
    compare(Sidebar.reorderOffsets([100, 200, 150], 16, 0, 9), [0, 0, 0]);
    compare(Sidebar.reorderOffsets([], 16, 0, 0), []);
  }

  function test_insert_offsets() {
    // Inserting an incoming 120 px card with 24 px spacing at slot 1
    // shifts items from index 1 onwards down by 144 px.
    compare(Sidebar.insertOffsets([100, 200, 150], 24, 1, 120), [0, 144, 144]);
    compare(Sidebar.insertOffsets([100, 200, 150], 24, 0, 120), [144, 144, 144]);
    compare(Sidebar.insertOffsets([100, 200, 150], 24, 3, 120), [0, 0, 0]);
    compare(Sidebar.insertOffsets([100, 200], 24, -1, 120), [0, 0]);
    compare(Sidebar.insertOffsets([], 24, 0, 120), []);
  }

  function test_insert_dock_order_entries() {
    var entries = Sidebar.insertDockOrderEntries(["a", "b", "c"], "new", 1);
    // new goes to slot 1: order becomes a(1), new(2), b(3), c(4) + docked=true for new
    var map = {};
    for (var i = 0; i < entries.length; i++) {
      map[entries[i].path.join(".")] = entries[i].value;
    }
    compare(map["widgets.layout.new.docked"], true);
    compare(map["widgets.layout.a.dock_order"], 1);
    compare(map["widgets.layout.new.dock_order"], 2);
    compare(map["widgets.layout.b.dock_order"], 3);
    compare(map["widgets.layout.c.dock_order"], 4);
  }

  function test_undock_entries_write_position_and_remove_dock() {
    var entries = Sidebar.undockEntries("clock", "HDMI-A-1", { x: 32.6, y: 86.2 });
    var map = {};
    for (var i = 0; i < entries.length; i++) {
      map[entries[i].path.join(".")] = entries[i].value;
    }
    compare(map["widgets.layout.clock.monitor"], "HDMI-A-1");
    compare(map["widgets.layout.clock.x"], 33);
    compare(map["widgets.layout.clock.y"], 86);
    compare(map["widgets.layout.clock.docked"], null);
    compare(map["widgets.layout.clock.dock_order"], null);
  }
}
