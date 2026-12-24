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

// True when the bar is slid out. Hidden mode is always out; auto-hide is
// out unless the pointer is over it or a panel of that bar is open;
// visible is out only on fullscreen with the switch on and no panel open
// (pointerOver is ignored there).
function barHidden(mode, hideOnFullscreen, fullscreen, pointerOver, panelOpen) {
  if (mode === "hidden") {
    return true;
  }
  if (mode === "auto-hide") {
    return !(pointerOver === true || panelOpen === true);
  }
  return hideOnFullscreen === true && fullscreen === true && panelOpen !== true;
}

function hasAutoHide(edgeModes) {
  if (!edgeModes) {
    return false;
  }
  return edgeModes.top === "auto-hide" || edgeModes.bottom === "auto-hide"
    || edgeModes.left === "auto-hide" || edgeModes.right === "auto-hide";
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
