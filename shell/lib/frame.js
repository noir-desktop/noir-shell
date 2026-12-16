.pragma library

var EDGES = ["top", "bottom", "left", "right"];
var EDGE_BAR_HORIZONTAL = 36;
var EDGE_BAR_VERTICAL = 44;
var FLOATING_BAR_HEIGHT = 34;

function isVertical(edge) {
  return edge === "left" || edge === "right";
}

function barThickness(edge, style, height, heightExplicit) {
  if (heightExplicit) {
    return height;
  }
  if (style === "edge") {
    return isVertical(edge) ? EDGE_BAR_VERTICAL : EDGE_BAR_HORIZONTAL;
  }
  return FLOATING_BAR_HEIGHT;
}

function effectiveLayout(style, layout) {
  if (style === "edge" && layout === "four") {
    return "four";
  }
  return "single";
}

function computeInsets(params) {
  var screenWidth = Math.max(0, Number(params && params.screenWidth) || 0);
  var screenHeight = Math.max(0, Number(params && params.screenHeight) || 0);
  var style = params && params.style === "floating" ? "floating" : "edge";
  var layout = effectiveLayout(style, params && params.layout);
  var singleEdge = EDGES.indexOf(params && params.singleEdge) !== -1 ? params.singleEdge : "bottom";
  var barHeight = Number(params && params.barHeight) || FLOATING_BAR_HEIGHT;
  var barHeightExplicit = Boolean(params && params.barHeightExplicit);
  var frameBorder = Math.max(0, Number(params && params.frameBorder) || 0);
  var frameRadius = Math.max(0, Number(params && params.frameRadius) || 0);

  var insets = { top: 0, bottom: 0, left: 0, right: 0 };
  var bandEdges = [];
  var barEdges = [];

  if (style === "floating") {
    insets[singleEdge] = barThickness(singleEdge, "floating", barHeight, barHeightExplicit);
    barEdges = [singleEdge];
  } else if (layout === "four") {
    for (var i = 0; i < EDGES.length; i++) {
      var e = EDGES[i];
      insets[e] = barThickness(e, "edge", barHeight, barHeightExplicit);
      barEdges.push(e);
    }
  } else {
    barEdges = [singleEdge];
    for (var j = 0; j < EDGES.length; j++) {
      var edge = EDGES[j];
      if (edge === singleEdge) {
        insets[edge] = barThickness(edge, "edge", barHeight, barHeightExplicit);
      } else {
        insets[edge] = frameBorder;
        if (frameBorder > 0) {
          bandEdges.push(edge);
        }
      }
    }
  }

  var freeWidth = Math.max(0, screenWidth - insets.left - insets.right);
  var freeHeight = Math.max(0, screenHeight - insets.top - insets.bottom);
  var maxRadius = Math.floor(Math.min(freeWidth, freeHeight) / 2);
  var radius = style === "edge" ? Math.max(0, Math.min(frameRadius, maxRadius)) : 0;

  return {
    style: style,
    layout: layout,
    insets: insets,
    freeWidth: freeWidth,
    freeHeight: freeHeight,
    radius: radius,
    bandEdges: bandEdges,
    barEdges: barEdges
  };
}
