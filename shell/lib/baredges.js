.pragma library

var EDGES = ["top", "bottom", "left", "right"];
var EDGE_MODES = ["hidden", "visible", "auto-hide"];
var DEFAULT_EDGE = "bottom";

function isEdgeMode(value) {
  return typeof value === "string" && EDGE_MODES.indexOf(value) !== -1;
}

function checkedEdge(singleEdge) {
  return EDGES.indexOf(singleEdge) !== -1 ? singleEdge : DEFAULT_EDGE;
}

function defaultEdges(singleEdge) {
  var anchor = checkedEdge(singleEdge);
  var edges = {};
  for (var i = 0; i < EDGES.length; i++) {
    edges[EDGES[i]] = EDGES[i] === anchor ? "visible" : "hidden";
  }
  return edges;
}

function legacyEdges(layout, singleEdge) {
  if (layout === "four") {
    return { top: "visible", bottom: "visible", left: "visible", right: "visible" };
  }
  return defaultEdges(singleEdge);
}

function isPlainObject(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

// A key that is present and valid wins; an absent edge falls back to the
// legacy-derived value. Only a present mode with a wrong value (or a
// non-object bar.edges) marks the result invalid.
function normalizeEdges(raw, legacyFallback) {
  var fallback = {};
  for (var f = 0; f < EDGES.length; f++) {
    var fallbackMode = legacyFallback && legacyFallback[EDGES[f]];
    fallback[EDGES[f]] = isEdgeMode(fallbackMode) ? fallbackMode : defaultEdges(DEFAULT_EDGE)[EDGES[f]];
  }
  if (raw === undefined) {
    return { value: fallback, valid: true };
  }
  if (!isPlainObject(raw)) {
    return { value: fallback, valid: false };
  }
  var value = {};
  var valid = true;
  for (var i = 0; i < EDGES.length; i++) {
    var edge = EDGES[i];
    var entry = raw[edge];
    if (entry === undefined) {
      value[edge] = fallback[edge];
      continue;
    }
    if (!isPlainObject(entry) || entry.mode === undefined) {
      value[edge] = fallback[edge];
      continue;
    }
    if (isEdgeMode(entry.mode)) {
      value[edge] = entry.mode;
    } else {
      value[edge] = fallback[edge];
      valid = false;
    }
  }
  return { value: value, valid: valid };
}

function normalizeMonitors(raw) {
  if (raw === undefined) {
    return { value: [], valid: true };
  }
  if (!Array.isArray(raw)) {
    return { value: [], valid: false };
  }
  for (var i = 0; i < raw.length; i++) {
    if (typeof raw[i] !== "string" || raw[i] === "") {
      return { value: [], valid: false };
    }
  }
  return { value: raw.slice(), valid: true };
}

// Edges with a bar, in top, bottom, left, right order. Floating shows at
// most the first non-hidden edge.
function visibleEdges(edges, style) {
  var out = [];
  for (var i = 0; i < EDGES.length; i++) {
    if (edges && edges[EDGES[i]] !== "hidden") {
      out.push(EDGES[i]);
      if (style === "floating") {
        break;
      }
    }
  }
  return out;
}

function autoHideEdges(edges) {
  var out = [];
  for (var i = 0; i < EDGES.length; i++) {
    if (edges && edges[EDGES[i]] === "auto-hide") {
      out.push(EDGES[i]);
    }
  }
  return out;
}
