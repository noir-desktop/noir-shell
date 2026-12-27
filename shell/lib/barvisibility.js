.pragma library

// Pure visibility rules for per-edge bars, tested without a compositor.
// entries is an array of { fullscreen, minimized, screens } with screens
// an array of output names. Never reads titles or app ids.

function outputHasFullscreen(entries, name) {
  if (!Array.isArray(entries) || typeof name !== "string" || name === "") {
    return false;
  }
  for (var i = 0; i < entries.length; i++) {
    var entry = entries[i];
    if (entry && entry.fullscreen === true && entry.minimized !== true
      && Array.isArray(entry.screens) && entry.screens.indexOf(name) !== -1) {
      return true;
    }
  }
  return false;
}

// Output names that have a fullscreen window, each once, in first-seen order.
function fullscreenOutputs(entries) {
  var names = [];
  if (!Array.isArray(entries)) {
    return names;
  }
  for (var i = 0; i < entries.length; i++) {
    var entry = entries[i];
    if (!entry || entry.fullscreen !== true || entry.minimized === true || !Array.isArray(entry.screens)) {
      continue;
    }
    for (var j = 0; j < entry.screens.length; j++) {
      if (names.indexOf(entry.screens[j]) === -1) {
        names.push(entry.screens[j]);
      }
    }
  }
  return names;
}

// Output names with a fullscreen window on a workspace that is on screen,
// from one `umbriel subscribe windows` line (a full snapshot per line).
// Wayland toplevels do not say which workspace a window is on, so a
// fullscreen window left on another workspace would keep the bars away;
// `visible` is false for such windows; anyWorkspace true counts them too.
// Null when the line is not a snapshot.
function umbrielFullscreenOutputs(line, anyWorkspace) {
  var parsed;
  try {
    parsed = JSON.parse(line);
  } catch (error) {
    return null;
  }
  if (parsed === null || typeof parsed !== "object" || !Array.isArray(parsed.data)) {
    return null;
  }
  var names = [];
  for (var i = 0; i < parsed.data.length; i++) {
    var entry = parsed.data[i];
    if (!entry || entry.fullscreen !== true || (entry.visible !== true && anyWorkspace !== true) || entry.minimized === true
      || typeof entry.output !== "string" || entry.output === "") {
      continue;
    }
    if (names.indexOf(entry.output) === -1) {
      names.push(entry.output);
    }
  }
  return names;
}

// The mode a bar follows right now. A visible bar on an output with a
// fullscreen window, with the switch on, acts as auto-hide there: it slides
// out and the pointer or an open panel brings it back. Other outputs and
// workspaces keep the configured mode.
function effectiveMode(mode, hideOnFullscreen, fullscreen) {
  return mode === "visible" && hideOnFullscreen === true && fullscreen === true ? "auto-hide" : mode;
}

// True when the bar is slid out. Hidden mode is always out; auto-hide is
// out unless the pointer is over it or a panel of that bar is open.
function barHidden(mode, hideOnFullscreen, fullscreen, pointerOver, panelOpen) {
  var effective = effectiveMode(mode, hideOnFullscreen, fullscreen);
  if (effective === "hidden") {
    return true;
  }
  if (effective === "auto-hide") {
    return !(pointerOver === true || panelOpen === true);
  }
  return false;
}

// True when some edge is auto-hide, or visible and able to turn into
// auto-hide on fullscreen (hideOnFullscreen on).
function hasAutoHide(edgeModes, hideOnFullscreen) {
  if (!edgeModes) {
    return false;
  }
  var edges = ["top", "bottom", "left", "right"];
  for (var i = 0; i < edges.length; i++) {
    var mode = edgeModes[edges[i]];
    if (mode === "auto-hide" || (hideOnFullscreen === true && mode === "visible")) {
      return true;
    }
  }
  return false;
}

// The surface layer for one output: overlay only while a fullscreen window
// is on an output that has an auto-hide bar (so the reveal strip still
// works), else top.
function surfaceLayer(hasAutoHideBar, fullscreen) {
  return hasAutoHideBar === true && fullscreen === true ? "overlay" : "top";
}

// Slide vector for a hidden bar: bottom {0, +t}, top {0, -t},
// right {+t, 0}, left {-t, 0}; both 0 when not hidden.
function slideOffset(edge, thickness, hidden) {
  if (hidden !== true) {
    return { x: 0, y: 0 };
  }
  var amount = Math.max(0, Number(thickness) || 0);
  if (edge === "bottom") {
    return { x: 0, y: amount };
  }
  if (edge === "top") {
    return { x: 0, y: -amount };
  }
  if (edge === "right") {
    return { x: amount, y: 0 };
  }
  if (edge === "left") {
    return { x: -amount, y: 0 };
  }
  return { x: 0, y: 0 };
}

// The px thick rect on the bar's own edge, used as the settled-hidden mask.
function stripRect(edge, barRect, px) {
  var rect = barRect || {};
  var x = Number(rect.x) || 0;
  var y = Number(rect.y) || 0;
  var width = Math.max(0, Number(rect.width) || 0);
  var height = Math.max(0, Number(rect.height) || 0);
  var depth = Math.max(0, Math.min(Number(px) || 0, edge === "left" || edge === "right" ? width : height));
  if (edge === "top") {
    return { x: x, y: y, width: width, height: depth };
  }
  if (edge === "left") {
    return { x: x, y: y, width: depth, height: height };
  }
  if (edge === "right") {
    return { x: x + width - depth, y: y, width: depth, height: height };
  }
  return { x: x, y: y + height - depth, width: width, height: depth };
}

// Concave joins of a revealed auto-hide bar, in the bar's own coordinates.
// They sit at both ends of its inner side, where the bar meets the
// neighbouring bars or the frame border band, and use the frame radius so
// the window corners keep the same curve. insets is the frame insets
// { left, right, top, bottom }; each flare is { arcCenter, x, y } for a
// radius x radius square (see ConcaveFlare). Empty without a radius.
function joinFlares(edge, size, insets, radius) {
  var r = Math.max(0, Number(radius) || 0);
  if (r <= 0 || !size || !insets) {
    return [];
  }
  var width = Math.max(0, Number(size.width) || 0);
  var height = Math.max(0, Number(size.height) || 0);
  var left = Math.max(0, Number(insets.left) || 0);
  var right = Math.max(0, Number(insets.right) || 0);
  if (edge === "top") {
    return [
      { arcCenter: "br", x: left, y: height },
      { arcCenter: "bl", x: width - right - r, y: height }
    ];
  }
  if (edge === "bottom") {
    return [
      { arcCenter: "tr", x: left, y: -r },
      { arcCenter: "tl", x: width - right - r, y: -r }
    ];
  }
  if (edge === "left") {
    return [
      { arcCenter: "br", x: width, y: 0 },
      { arcCenter: "tr", x: width, y: height - r }
    ];
  }
  if (edge === "right") {
    return [
      { arcCenter: "bl", x: -r, y: 0 },
      { arcCenter: "tl", x: -r, y: height - r }
    ];
  }
  return [];
}

// Extra plate length past the screen edge for an auto-hide bar. The slide
// spring overshoots on reveal, and this keeps the plate flush with the edge
// while the bar is briefly further in than its rest position.
function platePad(mode, thickness) {
  return mode === "auto-hide" ? Math.max(0, Number(thickness) || 0) : 0;
}

// How far an auto-hide bar is revealed, 0 (out) to 1 (in), from its slide
// value (1 out, 0 in, below 0 while overshooting). Other modes give 0.
function reveal(mode, slide) {
  if (mode !== "auto-hide") {
    return 0;
  }
  return Math.max(0, Math.min(1, 1 - (Number(slide) || 0)));
}

// Opacity of a frame corner fillet between two edges: it fades while either
// edge's auto-hide bar covers the corner.
function cornerOpacity(revealA, revealB) {
  return 1 - Math.max(Number(revealA) || 0, Number(revealB) || 0);
}
