.pragma library
.import "baredges.js" as BarEdges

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

// Umbriel rounds every window (bars included) with its own
// appearance.corner_radius, so the shell pushes its frame radius there.
// Returns the value to push, or null when already in sync or invalid.
function radiusPushValue(pushed, current) {
  if (!Number.isInteger(current) || current < 0) {
    return null;
  }
  if (pushed === current) {
    return null;
  }
  return current;
}

function checkedEdgeModes(edgeModes) {
  var out = {};
  for (var i = 0; i < EDGES.length; i++) {
    var mode = edgeModes && edgeModes[EDGES[i]];
    out[EDGES[i]] = BarEdges.isEdgeMode(mode) ? mode : "hidden";
  }
  return out;
}

// Edges that get a bar window, in top, bottom, left, right order. Floating
// keeps one bar: the first non-hidden edge, or bottom when every edge is
// hidden (drawn as a visible bar so the output never loses its bar).
function renderEdges(edgeModes, style) {
  var modes = checkedEdgeModes(edgeModes);
  if (style === "floating") {
    var drawn = BarEdges.visibleEdges(modes, "floating");
    return drawn.length > 0 ? drawn : ["bottom"];
  }
  return BarEdges.visibleEdges(modes, "edge");
}

// The edge a panel or OSD attaches to: the first drawn edge (in renderEdges
// order) whose bar owns the item; when no drawn bar owns it, the first
// drawn edge; "bottom" when nothing is drawn.
function attachEdge(edgeModes, style, items, itemId) {
  var drawn = renderEdges(edgeModes, style);
  var groups = items || {};
  for (var i = 0; i < drawn.length; i++) {
    var entry = groups[drawn[i]] || {};
    if ((entry.leading || []).indexOf(itemId) !== -1
      || (entry.center || []).indexOf(itemId) !== -1
      || (entry.trailing || []).indexOf(itemId) !== -1) {
      return drawn[i];
    }
  }
  return drawn.length > 0 ? drawn[0] : "bottom";
}

function computeInsets(params) {
  var screenWidth = Math.max(0, Number(params && params.screenWidth) || 0);
  var screenHeight = Math.max(0, Number(params && params.screenHeight) || 0);
  var style = params && params.style === "floating" ? "floating" : "edge";
  var modes = checkedEdgeModes(params && params.edgeModes);
  var drawn = renderEdges(modes, style);
  var barHeight = Number(params && params.barHeight) || FLOATING_BAR_HEIGHT;
  var barHeightExplicit = Boolean(params && params.barHeightExplicit);
  var frameBorder = Math.max(0, Number(params && params.frameBorder) || 0);
  var frameRadius = Math.max(0, Number(params && params.frameRadius) || 0);

  var insets = { top: 0, bottom: 0, left: 0, right: 0 };
  var bandEdges = [];
  var barEdges = [];
  var frameOnly = !!(params && params.frameOnly);

  if (frameOnly) {
    for (var f = 0; f < EDGES.length; f++) {
      var frameEdge = EDGES[f];
      insets[frameEdge] = style === "edge" ? frameBorder : 0;
      if (insets[frameEdge] > 0) {
        bandEdges.push(frameEdge);
      }
    }
  } else if (style === "floating") {
    insets[drawn[0]] = barThickness(drawn[0], "floating", barHeight, barHeightExplicit);
    barEdges = [drawn[0]];
  } else {
    for (var i = 0; i < EDGES.length; i++) {
      var edge = EDGES[i];
      if (modes[edge] === "visible") {
        insets[edge] = barThickness(edge, "edge", barHeight, barHeightExplicit);
        barEdges.push(edge);
      } else {
        // Hidden and auto-hide edges keep the frame band so the frame never
        // jumps. An auto-hide bar still draws (it slides over the band):
        // renderEdges, not barEdges, lists the edges that get a bar window.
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
    edgeModes: modes,
    insets: insets,
    freeWidth: freeWidth,
    freeHeight: freeHeight,
    radius: radius,
    bandEdges: bandEdges,
    barEdges: barEdges
  };
}

function edgeRect(edge, screenWidth, screenHeight, insets, freeHeight, thickness) {
  var vertical = isVertical(edge);
  var x = 0;
  var y = 0;
  if (edge === "bottom") {
    y = Math.max(0, screenHeight - thickness);
  } else if (edge === "left") {
    y = insets.top;
  } else if (edge === "right") {
    x = Math.max(0, screenWidth - thickness);
    y = insets.top;
  }
  return {
    edge: edge,
    vertical: vertical,
    x: x,
    y: y,
    width: vertical ? thickness : screenWidth,
    height: vertical ? freeHeight : thickness,
    exclusiveZone: insets[edge]
  };
}

function computeSurfaceRects(params) {
  var screenWidth = Math.max(0, Number(params && params.screenWidth) || 0);
  var screenHeight = Math.max(0, Number(params && params.screenHeight) || 0);
  var geom = computeInsets(params);
  var barRects = [];
  var bandRects = [];
  var exclusionStrips = [];

  var drawn = params.frameOnly ? [] : renderEdges(geom.edgeModes, geom.style);
  for (var i = 0; i < drawn.length; i++) {
    var barEdge = drawn[i];
    // Bars always span their full thickness, even when the reserved inset
    // is only the frame border (auto-hide).
    barRects.push(edgeRect(barEdge, screenWidth, screenHeight, geom.insets, geom.freeHeight,
      barThickness(barEdge, geom.style, params.barHeight, params.barHeightExplicit)));
  }
  for (var j = 0; j < geom.bandEdges.length; j++) {
    var bandEdge = geom.bandEdges[j];
    bandRects.push(edgeRect(bandEdge, screenWidth, screenHeight, geom.insets, geom.freeHeight, geom.insets[bandEdge]));
  }
  for (var k = 0; k < EDGES.length; k++) {
    var edge = EDGES[k];
    if (geom.insets[edge] > 0) {
      exclusionStrips.push(edgeRect(edge, screenWidth, screenHeight, geom.insets, geom.freeHeight, 1));
    }
  }

  return {
    style: geom.style,
    edgeModes: geom.edgeModes,
    insets: geom.insets,
    freeWidth: geom.freeWidth,
    freeHeight: geom.freeHeight,
    radius: geom.radius,
    barRects: barRects,
    bandRects: bandRects,
    exclusionStrips: exclusionStrips
  };
}

function attachedPanelScreenRect(params) {
  var barEdge = EDGES.indexOf(params && params.barEdge) !== -1 ? params.barEdge : "bottom";
  var frameGeom = params && params.frameGeom;
  var attachedGeom = params && params.attachedGeom;
  var insets = frameGeom ? frameGeom.insets : { top: 0, bottom: 0, left: 0, right: 0 };
  var freeWidth = frameGeom ? frameGeom.freeWidth : 0;
  var freeHeight = frameGeom ? frameGeom.freeHeight : 0;
  var clampedStart = attachedGeom ? attachedGeom.clampedStart : 0;
  var leadingFillet = attachedGeom ? attachedGeom.leadingFillet : 0;
  var popupWidth = attachedGeom ? attachedGeom.popupWidth : 0;
  var popupHeight = attachedGeom ? attachedGeom.popupHeight : 0;

  var x = insets.left;
  var y = insets.top;
  if (barEdge === "top") {
    x = insets.left + clampedStart - leadingFillet;
    y = insets.top;
  } else if (barEdge === "bottom") {
    x = insets.left + clampedStart - leadingFillet;
    y = insets.top + freeHeight - popupHeight;
  } else if (barEdge === "left") {
    x = insets.left;
    y = insets.top + clampedStart - leadingFillet;
  } else if (barEdge === "right") {
    x = insets.left + freeWidth - popupWidth;
    y = insets.top + clampedStart - leadingFillet;
  }

  return {
    x: x,
    y: y,
    width: popupWidth,
    height: popupHeight
  };
}

function attachedPanelPadding(barEdge) {
  switch (barEdge) {
  case "top":
    return { top: 8, bottom: 20, left: 16, right: 16 };
  case "bottom":
    return { top: 20, bottom: 8, left: 16, right: 16 };
  case "left":
    return { top: 16, bottom: 16, left: 8, right: 20 };
  case "right":
    return { top: 16, bottom: 16, left: 20, right: 8 };
  default:
    return { top: 20, bottom: 8, left: 16, right: 16 };
  }
}

function snap(value, scale) {
  var s = Number(scale);
  if (!isFinite(s) || s <= 0) {
    s = 1;
  }
  return Math.round(value * s) / s;
}

function computeAttachedPanelGeometry(params) {
  var barEdge = EDGES.indexOf(params && params.barEdge) !== -1 ? params.barEdge : "bottom";
  var vertical = isVertical(barEdge);
  var freeWidth = Math.max(1, Number(params && params.freeWidth) || 1);
  var freeHeight = Math.max(1, Number(params && params.freeHeight) || 1);
  var radius = Math.max(0, Number(params && params.radius) || 0);
  var reqW = Math.max(1, Number(params && params.panelWidth) || 1);
  var reqH = Math.max(1, Number(params && params.panelHeight) || 1);
  var scale = Number(params && params.scale);
  if (!isFinite(scale) || scale <= 0) {
    scale = 1;
  }

  var panelWidth = Math.min(reqW, freeWidth);
  var panelHeight = Math.min(reqH, freeHeight);
  var freeSpan = vertical ? freeHeight : freeWidth;
  var panelSpan = vertical ? panelHeight : panelWidth;
  var freeDepth = vertical ? freeWidth : freeHeight;
  var panelDepth = vertical ? panelWidth : panelHeight;
  var triggerCenter = Number(params && params.triggerCenter);
  if (!isFinite(triggerCenter)) {
    triggerCenter = freeSpan / 2;
  }

  var rawStart = snap(triggerCenter - panelSpan / 2, scale);
  var clampedStart = Math.max(0, Math.min(freeSpan - panelSpan, rawStart));
  var touchesLeadingBand = clampedStart <= 0;
  var touchesTrailingBand = clampedStart + panelSpan >= freeSpan;
  var touchesFreeEdge = panelDepth >= freeDepth;

  var leadingFillet = touchesLeadingBand ? 0 : Math.min(radius, clampedStart);
  var trailingFillet = touchesTrailingBand ? 0 : Math.min(radius, freeSpan - (clampedStart + panelSpan));
  var freeEdgeLeadingExtension = (!touchesFreeEdge && touchesLeadingBand) ? Math.min(radius, freeDepth - panelDepth) : 0;
  var freeEdgeTrailingExtension = (!touchesFreeEdge && touchesTrailingBand) ? Math.min(radius, freeDepth - panelDepth) : 0;
  var freeEdgeExtension = Math.max(freeEdgeLeadingExtension, freeEdgeTrailingExtension);

  var popupWidth = vertical ? (panelWidth + freeEdgeExtension) : (panelWidth + leadingFillet + trailingFillet);
  var popupHeight = vertical ? (panelHeight + leadingFillet + trailingFillet) : (panelHeight + freeEdgeExtension);

  var panelX = 0;
  var panelY = 0;
  if (barEdge === "top") {
    panelX = leadingFillet;
    panelY = 0;
  } else if (barEdge === "bottom") {
    panelX = leadingFillet;
    panelY = freeEdgeExtension;
  } else if (barEdge === "left") {
    panelX = 0;
    panelY = leadingFillet;
  } else if (barEdge === "right") {
    panelX = freeEdgeExtension;
    panelY = leadingFillet;
  }

  return {
    barEdge: barEdge,
    vertical: vertical,
    panelWidth: panelWidth,
    panelHeight: panelHeight,
    clampedStart: clampedStart,
    touchesLeadingBand: touchesLeadingBand,
    touchesTrailingBand: touchesTrailingBand,
    touchesFreeEdge: touchesFreeEdge,
    leadingFillet: leadingFillet,
    trailingFillet: trailingFillet,
    freeEdgeLeadingExtension: freeEdgeLeadingExtension,
    freeEdgeTrailingExtension: freeEdgeTrailingExtension,
    freeEdgeExtension: freeEdgeExtension,
    popupWidth: popupWidth,
    popupHeight: popupHeight,
    panelX: panelX,
    panelY: panelY
  };
}

// Usable area of one output by name: global geometry plus usable size,
// so widget drops, chips and key moves clamp against the target output.
// Returns null when the output is not connected.
function usableAreaFor(screens, name, frameArgs) {
  var target = null;
  // Quickshell.screens is a sequence, not a JS Array.
  var list = (screens && typeof screens !== "string" && typeof screens.length === "number") ? screens : [];
  for (var i = 0; i < list.length; i++) {
    if (list[i] && list[i].name === name) {
      target = list[i];
      break;
    }
  }
  if (target === null) {
    return null;
  }
  var args = {
    screenWidth: target.width,
    screenHeight: target.height,
    style: frameArgs && frameArgs.style,
    edgeModes: frameArgs && frameArgs.edgeModes,
    barHeight: frameArgs && frameArgs.barHeight,
    barHeightExplicit: frameArgs && frameArgs.barHeightExplicit,
    frameBorder: frameArgs && frameArgs.frameBorder,
    frameRadius: frameArgs && frameArgs.frameRadius
  };
  var geom = computeInsets(args);
  return {
    x: target.x,
    y: target.y,
    width: target.width,
    height: target.height,
    insets: geom.insets,
    areaW: target.width - geom.insets.left - geom.insets.right,
    areaH: target.height - geom.insets.top - geom.insets.bottom
  };
}


