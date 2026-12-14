import QtQuick
import QtTest
import "../shell/lib/placement.js" as Placement

TestCase {
  name: "BarPlacement"

  function test_edge_defaults_to_bottom() {
    compare(Placement.barEdge(""), "bottom");
    compare(Placement.barEdge("middle"), "bottom");
  }

  function test_panel_opens_toward_the_screen_interior_data() {
    return [
      { tag: "top", bar: "top", panel: "bottom" },
      { tag: "bottom", bar: "bottom", panel: "top" },
      { tag: "left", bar: "left", panel: "right" },
      { tag: "right", bar: "right", panel: "left" }
    ];
  }

  function test_panel_opens_toward_the_screen_interior(data) {
    compare(Placement.barEdge(data.bar), data.bar);
    compare(Placement.panelEdge(data.bar), data.panel);
  }
}
