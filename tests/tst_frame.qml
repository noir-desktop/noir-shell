import QtQuick
import QtTest
import "../shell/lib/frame.js" as FrameLogic
import "../shell/ui" as Ui

TestCase {
  name: "FrameLogic"

  function test_tokens_match_defaults() {
    compare(Ui.Tokens.radiusFrame, 26);
    compare(Ui.Tokens.radiusCard, 16);
    compare(Ui.Tokens.radiusPill, 9999);
    compare(Ui.Tokens.frameBorder, 8);
    compare(Ui.Tokens.frameBorderMax, 24);
    compare(Ui.Tokens.frameRadiusMax, 40);
  }

  function test_bar_thickness_by_orientation() {
    compare(FrameLogic.barThickness("top", "edge", 34, false), 36);
    compare(FrameLogic.barThickness("bottom", "edge", 34, false), 36);
    compare(FrameLogic.barThickness("left", "edge", 34, false), 44);
    compare(FrameLogic.barThickness("right", "edge", 34, false), 44);
    compare(FrameLogic.barThickness("top", "edge", 48, true), 48);
    compare(FrameLogic.barThickness("left", "edge", 48, true), 48);
    compare(FrameLogic.barThickness("top", "floating", 34, false), 34);
    compare(FrameLogic.barThickness("left", "floating", 34, false), 34);
    compare(FrameLogic.barThickness("left", "floating", 40, true), 40);
  }

  function test_single_edge_insets_and_bands() {
    const geom = FrameLogic.computeInsets({
      screenWidth: 1920,
      screenHeight: 1080,
      style: "edge",
      layout: "single",
      singleEdge: "bottom",
      barHeight: 34,
      barHeightExplicit: false,
      frameBorder: 8,
      frameRadius: 26
    });
    compare(geom.insets.top, 8);
    compare(geom.insets.bottom, 36);
    compare(geom.insets.left, 8);
    compare(geom.insets.right, 8);
    compare(geom.freeWidth, 1904);
    compare(geom.freeHeight, 1036);
    compare(geom.radius, 26);
    compare(geom.bandEdges, ["top", "left", "right"]);
  }

  function test_border_zero_removes_bands_and_keeps_radius() {
    const geom = FrameLogic.computeInsets({
      screenWidth: 1920,
      screenHeight: 1080,
      style: "edge",
      layout: "single",
      singleEdge: "top",
      barHeight: 34,
      barHeightExplicit: false,
      frameBorder: 0,
      frameRadius: 26
    });
    compare(geom.insets.top, 36);
    compare(geom.insets.bottom, 0);
    compare(geom.insets.left, 0);
    compare(geom.insets.right, 0);
    compare(geom.radius, 26);
    compare(geom.bandEdges, []);
  }

  function test_radius_clamped_to_half_smaller_free_dimension() {
    const geom = FrameLogic.computeInsets({
      screenWidth: 100,
      screenHeight: 80,
      style: "edge",
      layout: "single",
      singleEdge: "top",
      barHeight: 34,
      barHeightExplicit: false,
      frameBorder: 8,
      frameRadius: 40
    });
    // freeWidth = 100 - 16 = 84, freeHeight = 80 - 36 - 8 = 36 -> floor(36/2) = 18
    compare(geom.freeWidth, 84);
    compare(geom.freeHeight, 36);
    compare(geom.radius, 18);
  }

  function test_floating_style_has_no_bands_or_radius() {
    const geom = FrameLogic.computeInsets({
      screenWidth: 1920,
      screenHeight: 1080,
      style: "floating",
      layout: "four",
      singleEdge: "left",
      barHeight: 34,
      barHeightExplicit: false,
      frameBorder: 8,
      frameRadius: 26
    });
    compare(geom.layout, "single");
    compare(geom.insets.top, 0);
    compare(geom.insets.bottom, 0);
    compare(geom.insets.left, 34);
    compare(geom.insets.right, 0);
    compare(geom.radius, 0);
    compare(geom.bandEdges, []);
  }

  function test_attached_panel_centered_has_both_fillets() {
    const p = FrameLogic.computeAttachedPanelGeometry({
      barEdge: "top",
      freeWidth: 1904,
      freeHeight: 1036,
      radius: 26,
      panelWidth: 332,
      panelHeight: 400,
      triggerCenter: 952
    });
    compare(p.panelWidth, 332);
    compare(p.panelHeight, 400);
    compare(p.leadingFillet, 26);
    compare(p.trailingFillet, 26);
    compare(p.touchesLeadingBand, false);
    compare(p.touchesTrailingBand, false);
    compare(p.popupWidth, 332 + 52);
    compare(p.popupHeight, 400);
    compare(p.panelX, 26);
    compare(p.panelY, 0);
  }

  function test_attached_panel_reaches_trailing_band_merges() {
    const p = FrameLogic.computeAttachedPanelGeometry({
      barEdge: "top",
      freeWidth: 1904,
      freeHeight: 1036,
      radius: 26,
      panelWidth: 728,
      panelHeight: 320,
      triggerCenter: 1750
    });
    compare(p.touchesLeadingBand, false);
    compare(p.touchesTrailingBand, true);
    compare(p.leadingFillet, 26);
    compare(p.trailingFillet, 0);
    compare(p.popupWidth, 728 + 26);
    compare(p.popupHeight, 320 + 26);
    compare(p.panelX, 26);
    compare(p.panelY, 0);
  }

  function test_attached_panel_left_bar_reaches_bottom_band_merges() {
    const p = FrameLogic.computeAttachedPanelGeometry({
      barEdge: "left",
      freeWidth: 1868,
      freeHeight: 1064,
      radius: 26,
      panelWidth: 728,
      panelHeight: 420,
      triggerCenter: 990
    });
    compare(p.touchesLeadingBand, false);
    compare(p.touchesTrailingBand, true);
    compare(p.leadingFillet, 26);
    compare(p.trailingFillet, 0);
    compare(p.popupWidth, 728 + 26);
    compare(p.popupHeight, 420 + 26);
    compare(p.panelX, 0);
    compare(p.panelY, 26);
  }

  function test_attached_panel_clamps_to_narrow_free_area() {
    const p = FrameLogic.computeAttachedPanelGeometry({
      barEdge: "bottom",
      freeWidth: 600,
      freeHeight: 350,
      radius: 26,
      panelWidth: 728,
      panelHeight: 420,
      triggerCenter: 300
    });
    compare(p.panelWidth, 600);
    compare(p.panelHeight, 350);
    compare(p.touchesLeadingBand, true);
    compare(p.touchesTrailingBand, true);
    compare(p.leadingFillet, 0);
    compare(p.trailingFillet, 0);
  }

  function test_four_bar_insets_and_no_bands() {
    const geom = FrameLogic.computeInsets({
      screenWidth: 1920,
      screenHeight: 1080,
      style: "edge",
      layout: "four",
      singleEdge: "bottom",
      barHeight: 34,
      barHeightExplicit: false,
      frameBorder: 8,
      frameRadius: 26
    });
    compare(geom.layout, "four");
    compare(geom.insets.top, 36);
    compare(geom.insets.bottom, 36);
    compare(geom.insets.left, 44);
    compare(geom.insets.right, 44);
    compare(geom.freeWidth, 1832);
    compare(geom.freeHeight, 1008);
    compare(geom.bandEdges, []);
    compare(geom.barEdges, ["top", "bottom", "left", "right"]);
  }

  function test_four_bar_item_ownership_is_unique() {
    const items = [
      "launcher", "media", "clock", "weather", "notifications",
      "workspaces", "wallpaper", "settings",
      "tray", "brightness", "bluetooth", "wifi", "audio",
      "metrics", "ai", "updates", "session"
    ];
    const edges = ["top", "bottom", "left", "right"];
    for (const id of items) {
      let owners = 0;
      for (const edge of edges) {
        if (FrameLogic.barOwnsItem("four", edge, "bottom", id)) {
          owners++;
        }
      }
      compare(owners, 1);
    }
    compare(FrameLogic.barOwnsItem("four", "bottom", "bottom", "settings"), true);
    compare(FrameLogic.barOwnsItem("four", "bottom", "bottom", "wallpaper"), true);
    compare(FrameLogic.barOwnsItem("four", "top", "bottom", "workspaces"), true);
    compare(FrameLogic.barOwnsItem("four", "left", "bottom", "media"), true);
    compare(FrameLogic.barOwnsItem("four", "top", "bottom", "wifi"), true);
    compare(FrameLogic.barOwnsItem("four", "top", "bottom", "clock"), true);
    compare(FrameLogic.barOwnsItem("four", "bottom", "bottom", "session"), true);
    compare(FrameLogic.barOwnsItem("single", "bottom", "bottom", "wifi"), true);
    compare(FrameLogic.barOwnsItem("single", "top", "bottom", "wifi"), false);
  }
}
