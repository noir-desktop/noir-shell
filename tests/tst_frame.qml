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
}
