import QtQuick
import QtTest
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
}
