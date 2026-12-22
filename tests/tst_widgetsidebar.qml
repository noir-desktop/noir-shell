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
    // Card center inside the right-edge strip docks at the next order.
    compare(Sidebar.dockDropOrder({ x: 1700, y: 500 }, { width: 320, height: 200 },
      "DP-1", "DP-1", area, "right", ["music", "clock"], layout), 3);
    // Same drop on another output saves a position.
    compare(Sidebar.dockDropOrder({ x: 1700, y: 500 }, { width: 320, height: 200 },
      "DP-2", "DP-1", area, "right", ["music", "clock"], layout), -1);
    // Drop outside the strip on the host output saves a position.
    compare(Sidebar.dockDropOrder({ x: 100, y: 100 }, { width: 320, height: 200 },
      "DP-1", "DP-1", area, "right", ["music", "clock"], layout), -1);
    // Left edge mirrors the strip; the check runs on the unclamped drop
    // point, since clamping keeps wide cards from ever centering inside.
    compare(Sidebar.dockDropOrder({ x: -64, y: 500 }, { width: 320, height: 200 },
      "DP-1", "DP-1", area, "left", ["music"], {}), 1);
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
}
