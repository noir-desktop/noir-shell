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

  function edgeModesSingle(edge) {
    const modes = { top: "hidden", bottom: "hidden", left: "hidden", right: "hidden" };
    modes[edge] = "visible";
    return modes;
  }

  function test_single_edge_insets_and_bands() {
    const geom = FrameLogic.computeInsets({
      screenWidth: 1920,
      screenHeight: 1080,
      style: "edge",
      edgeModes: edgeModesSingle("bottom"),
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
    compare(geom.barEdges, ["bottom"]);
  }

  function test_border_zero_removes_bands_and_keeps_radius() {
    const geom = FrameLogic.computeInsets({
      screenWidth: 1920,
      screenHeight: 1080,
      style: "edge",
      edgeModes: edgeModesSingle("top"),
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
      edgeModes: edgeModesSingle("top"),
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
      edgeModes: edgeModesSingle("left"),
      barHeight: 34,
      barHeightExplicit: false,
      frameBorder: 8,
      frameRadius: 26
    });
    compare(geom.barEdges, ["left"]);
    compare(geom.insets.top, 0);
    compare(geom.insets.bottom, 0);
    compare(geom.insets.left, 34);
    compare(geom.insets.right, 0);
    compare(geom.radius, 0);
    compare(geom.bandEdges, []);
  }

  function test_mixed_edge_modes_insets_and_render_edges() {
    const modes = { top: "visible", bottom: "auto-hide", left: "visible", right: "hidden" };
    const geom = FrameLogic.computeInsets({
      screenWidth: 1920,
      screenHeight: 1080,
      style: "edge",
      edgeModes: modes,
      barHeight: 34,
      barHeightExplicit: false,
      frameBorder: 8,
      frameRadius: 26
    });
    compare(geom.insets.top, 36);
    compare(geom.insets.bottom, 8);
    compare(geom.insets.left, 44);
    compare(geom.insets.right, 8);
    compare(geom.barEdges, ["top", "left"]);
    compare(FrameLogic.renderEdges(modes, "edge"), ["top", "bottom", "left"]);
    compare(geom.bandEdges, ["bottom", "right"]);
  }

  function test_floating_all_hidden_still_draws_bottom_bar() {
    const modes = { top: "hidden", bottom: "hidden", left: "hidden", right: "hidden" };
    compare(FrameLogic.renderEdges(modes, "floating"), ["bottom"]);
    const geom = FrameLogic.computeInsets({
      screenWidth: 1920,
      screenHeight: 1080,
      style: "floating",
      edgeModes: modes,
      barHeight: 34,
      barHeightExplicit: false,
      frameBorder: 8,
      frameRadius: 26
    });
    compare(geom.barEdges, ["bottom"]);
    compare(geom.insets.bottom, 34);
    compare(geom.insets.top, 0);
  }

  function test_edge_all_hidden_draws_frame_only() {
    const modes = { top: "hidden", bottom: "hidden", left: "hidden", right: "hidden" };
    compare(FrameLogic.renderEdges(modes, "edge"), []);
    const geom = FrameLogic.computeInsets({
      screenWidth: 1920,
      screenHeight: 1080,
      style: "edge",
      edgeModes: modes,
      barHeight: 34,
      barHeightExplicit: false,
      frameBorder: 8,
      frameRadius: 26
    });
    compare(geom.barEdges, []);
    compare(geom.bandEdges, ["top", "bottom", "left", "right"]);
  }

  function test_auto_hide_bar_rect_keeps_full_thickness() {
    const modes = { top: "visible", bottom: "auto-hide", left: "hidden", right: "hidden" };
    const s = FrameLogic.computeSurfaceRects({
      screenWidth: 1920,
      screenHeight: 1080,
      style: "edge",
      edgeModes: modes,
      barHeight: 34,
      barHeightExplicit: false,
      frameBorder: 8,
      frameRadius: 26
    });
    compare(s.insets.bottom, 8);
    compare(s.barRects.length, 2);
    compare(s.barRects[1], { edge: "bottom", vertical: false, x: 0, y: 1080 - 36, width: 1920, height: 36, exclusiveZone: 8 });
    compare(s.bandRects.length, 3);
    compare(s.exclusionStrips[1].edge, "bottom");
    compare(s.exclusionStrips[1].exclusiveZone, 8);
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
      edgeModes: { top: "visible", bottom: "visible", left: "visible", right: "visible" },
      barHeight: 34,
      barHeightExplicit: false,
      frameBorder: 8,
      frameRadius: 26
    });
    compare(geom.insets.top, 36);
    compare(geom.insets.bottom, 36);
    compare(geom.insets.left, 44);
    compare(geom.insets.right, 44);
    compare(geom.freeWidth, 1832);
    compare(geom.freeHeight, 1008);
    compare(geom.bandEdges, []);
    compare(geom.barEdges, ["top", "bottom", "left", "right"]);
  }

  function test_attach_edge_prefers_owner_then_first_drawn() {
    const modes = { top: "visible", bottom: "visible", left: "hidden", right: "hidden" };
    const items = {
      top: { leading: ["clock"], center: [], trailing: [] },
      bottom: { leading: ["settings"], center: [], trailing: [] },
      left: { leading: [], center: [], trailing: [] },
      right: { leading: [], center: [], trailing: [] }
    };
    compare(FrameLogic.attachEdge(modes, "edge", items, "clock"), "top");
    compare(FrameLogic.attachEdge(modes, "edge", items, "settings"), "bottom");
    compare(FrameLogic.attachEdge(modes, "edge", items, "tray"), "top");
    compare(FrameLogic.attachEdge(modes, "floating", items, "tray"), "top");
    compare(FrameLogic.attachEdge(
      { top: "hidden", bottom: "hidden", left: "hidden", right: "hidden" }, "edge", items, "tray"), "bottom");
  }

  function test_compute_surface_rects_single_edge() {
    const s = FrameLogic.computeSurfaceRects({
      screenWidth: 1920,
      screenHeight: 1080,
      style: "edge",
      edgeModes: edgeModesSingle("bottom"),
      barHeight: 34,
      barHeightExplicit: false,
      frameBorder: 8,
      frameRadius: 26
    });
    compare(s.insets.top, 8);
    compare(s.insets.bottom, 36);
    compare(s.insets.left, 8);
    compare(s.insets.right, 8);
    compare(s.freeWidth, 1904);
    compare(s.freeHeight, 1036);
    compare(s.radius, 26);

    compare(s.barRects.length, 1);
    compare(s.barRects[0].edge, "bottom");
    compare(s.barRects[0].vertical, false);
    compare(s.barRects[0].x, 0);
    compare(s.barRects[0].y, 1080 - 36);
    compare(s.barRects[0].width, 1920);
    compare(s.barRects[0].height, 36);
    compare(s.barRects[0].exclusiveZone, 36);

    compare(s.bandRects.length, 3);
    compare(s.bandRects[0], { edge: "top", vertical: false, x: 0, y: 0, width: 1920, height: 8, exclusiveZone: 8 });
    compare(s.bandRects[1], { edge: "left", vertical: true, x: 0, y: 8, width: 8, height: 1036, exclusiveZone: 8 });
    compare(s.bandRects[2], { edge: "right", vertical: true, x: 1912, y: 8, width: 8, height: 1036, exclusiveZone: 8 });

    compare(s.exclusionStrips.length, 4);
    compare(s.exclusionStrips[0].edge, "top");
    compare(s.exclusionStrips[0].exclusiveZone, 8);
    compare(s.exclusionStrips[1].edge, "bottom");
    compare(s.exclusionStrips[1].exclusiveZone, 36);
    compare(s.exclusionStrips[2].edge, "left");
    compare(s.exclusionStrips[2].exclusiveZone, 8);
    compare(s.exclusionStrips[3].edge, "right");
    compare(s.exclusionStrips[3].exclusiveZone, 8);
  }

  function test_compute_surface_rects_four_bars_no_corner_overlap() {
    const s = FrameLogic.computeSurfaceRects({
      screenWidth: 1920,
      screenHeight: 1080,
      style: "edge",
      edgeModes: { top: "visible", bottom: "visible", left: "visible", right: "visible" },
      barHeight: 34,
      barHeightExplicit: false,
      frameBorder: 8,
      frameRadius: 26
    });
    compare(s.bandRects.length, 0);
    compare(s.barRects.length, 4);
    compare(s.barRects[0], { edge: "top", vertical: false, x: 0, y: 0, width: 1920, height: 36, exclusiveZone: 36 });
    compare(s.barRects[1], { edge: "bottom", vertical: false, x: 0, y: 1080 - 36, width: 1920, height: 36, exclusiveZone: 36 });
    compare(s.barRects[2], { edge: "left", vertical: true, x: 0, y: 36, width: 44, height: 1008, exclusiveZone: 44 });
    compare(s.barRects[3], { edge: "right", vertical: true, x: 1920 - 44, y: 36, width: 44, height: 1008, exclusiveZone: 44 });
    compare(s.exclusionStrips.length, 4);
  }

  function test_attached_panel_screen_rect_all_edges() {
    const fg = FrameLogic.computeInsets({
      screenWidth: 1920,
      screenHeight: 1080,
      style: "edge",
      edgeModes: { top: "visible", bottom: "visible", left: "visible", right: "visible" },
      barHeight: 34,
      barHeightExplicit: false,
      frameBorder: 8,
      frameRadius: 26
    });
    // top
    const agTop = FrameLogic.computeAttachedPanelGeometry({
      barEdge: "top", freeWidth: fg.freeWidth, freeHeight: fg.freeHeight, radius: fg.radius,
      panelWidth: 300, panelHeight: 200, triggerCenter: 500
    });
    compare(FrameLogic.attachedPanelScreenRect({ barEdge: "top", frameGeom: fg, attachedGeom: agTop }), {
      x: fg.insets.left + agTop.clampedStart - agTop.leadingFillet,
      y: fg.insets.top,
      width: agTop.popupWidth,
      height: agTop.popupHeight
    });

    // bottom
    const agBottom = FrameLogic.computeAttachedPanelGeometry({
      barEdge: "bottom", freeWidth: fg.freeWidth, freeHeight: fg.freeHeight, radius: fg.radius,
      panelWidth: 300, panelHeight: 200, triggerCenter: 500
    });
    compare(FrameLogic.attachedPanelScreenRect({ barEdge: "bottom", frameGeom: fg, attachedGeom: agBottom }), {
      x: fg.insets.left + agBottom.clampedStart - agBottom.leadingFillet,
      y: fg.insets.top + fg.freeHeight - agBottom.popupHeight,
      width: agBottom.popupWidth,
      height: agBottom.popupHeight
    });

    // left
    const agLeft = FrameLogic.computeAttachedPanelGeometry({
      barEdge: "left", freeWidth: fg.freeWidth, freeHeight: fg.freeHeight, radius: fg.radius,
      panelWidth: 300, panelHeight: 200, triggerCenter: 400
    });
    compare(FrameLogic.attachedPanelScreenRect({ barEdge: "left", frameGeom: fg, attachedGeom: agLeft }), {
      x: fg.insets.left,
      y: fg.insets.top + agLeft.clampedStart - agLeft.leadingFillet,
      width: agLeft.popupWidth,
      height: agLeft.popupHeight
    });

    // right
    const agRight = FrameLogic.computeAttachedPanelGeometry({
      barEdge: "right", freeWidth: fg.freeWidth, freeHeight: fg.freeHeight, radius: fg.radius,
      panelWidth: 300, panelHeight: 200, triggerCenter: 400
    });
    compare(FrameLogic.attachedPanelScreenRect({ barEdge: "right", frameGeom: fg, attachedGeom: agRight }), {
      x: fg.insets.left + fg.freeWidth - agRight.popupWidth,
      y: fg.insets.top + agRight.clampedStart - agRight.leadingFillet,
      width: agRight.popupWidth,
      height: agRight.popupHeight
    });
  }

  function test_attached_panel_snaps_fractional_trigger_to_pixel_grid() {
    var g = FrameLogic.computeAttachedPanelGeometry({
      barEdge: "top",
      freeWidth: 1920,
      freeHeight: 1000,
      radius: 16,
      panelWidth: 301,
      panelHeight: 200,
      triggerCenter: 500.25,
      scale: 1
    });
    compare(g.clampedStart, Math.round(g.clampedStart));

    var gHiDpi = FrameLogic.computeAttachedPanelGeometry({
      barEdge: "top",
      freeWidth: 1280,
      freeHeight: 720,
      radius: 16,
      panelWidth: 301,
      panelHeight: 200,
      triggerCenter: 500.1,
      scale: 1.5
    });
    compare(Math.round(gHiDpi.clampedStart * 1.5), gHiDpi.clampedStart * 1.5);
  }

  function test_frame_only_covers_every_edge_without_bars() {
    const geom = FrameLogic.computeInsets({screenWidth: 1920, screenHeight: 1080, style: "edge", edgeModes: edgeModesSingle("bottom"), barHeight: 28, frameBorder: 8, frameRadius: 20, frameOnly: true});
    compare(geom.insets.top, 8);
    compare(geom.insets.bottom, 8);
    compare(geom.insets.left, 8);
    compare(geom.insets.right, 8);
    compare(geom.barEdges.length, 0);
    compare(geom.radius, 20);
    const rects = FrameLogic.computeSurfaceRects({screenWidth: 1920, screenHeight: 1080, style: "edge", edgeModes: edgeModesSingle("bottom"), barHeight: 28, frameBorder: 8, frameRadius: 20, frameOnly: true});
    compare(rects.barRects.length, 0);
    compare(rects.bandRects.length, 4);
  }

  function test_radius_push_value() {
    compare(FrameLogic.radiusPushValue(20, 20), null);
    compare(FrameLogic.radiusPushValue(-1, 20), 20);
    compare(FrameLogic.radiusPushValue(20, 26), 26);
    compare(FrameLogic.radiusPushValue(26, 0), 0);
    // Range validation lives in the daemon model now; only stale
    // values skip the push here.
    compare(FrameLogic.radiusPushValue(26, "x"), "x");
    compare(FrameLogic.radiusPushValue(26, -1), -1);
    compare(FrameLogic.radiusPushValue(26, null), null);
  }

  function test_usable_area_for_sequence() {
    const seq = {
      0: { name: "DP-1", x: 0, y: 0, width: 1920, height: 1080 },
      1: { name: "HDMI-1", x: 1920, y: 0, width: 2560, height: 1080 },
      length: 2
    };
    verify(!Array.isArray(seq));
    const args = { style: "edge", edgeModes: edgeModesSingle("bottom"), barHeight: 28, frameBorder: 8, frameRadius: 20 };
    const area = FrameLogic.usableAreaFor(seq, "HDMI-1", args);
    compare(area.x, 1920);
    compare(area.width, 2560);
  }

  function test_usable_area_for() {
    const screens = [
      { name: "DP-1", x: 0, y: 0, width: 1920, height: 1080 },
      { name: "HDMI-1", x: 1920, y: 0, width: 2560, height: 1080 }
    ];
    const args = { style: "edge", edgeModes: edgeModesSingle("bottom"), barHeight: 28, frameBorder: 8, frameRadius: 20 };
    const area = FrameLogic.usableAreaFor(screens, "HDMI-1", args);
    compare(area.x, 1920);
    compare(area.width, 2560);
    compare(area.areaW, 2560 - area.insets.left - area.insets.right);
    compare(area.areaH, 1080 - area.insets.top - area.insets.bottom);
    compare(FrameLogic.usableAreaFor(screens, "missing", args), null);
    compare(FrameLogic.usableAreaFor([], "DP-1", args), null);
  }
}
