.pragma library

// Pure screenshot helpers: region math, noir-compat shape parsing, filenames,
// annotation history and directory expansion. Every parser returns a neutral
// value on malformed input, never a throw.
// Tested without a compositor by tst_screenshot.qml.


function toFinite(value) {
  var number = Number(value);
  return isFinite(number) ? number : 0;
}

// Integer-rounded { x, y, width, height } with non-negative width/height,
// whatever direction the drag went.
function normalizeRect(x1, y1, x2, y2) {
  var ax = Math.round(toFinite(x1));
  var ay = Math.round(toFinite(y1));
  var bx = Math.round(toFinite(x2));
  var by = Math.round(toFinite(y2));
  return {
    x: Math.min(ax, bx),
    y: Math.min(ay, by),
    width: Math.abs(bx - ax),
    height: Math.abs(by - ay)
  };
}

// Reads the normalized `noir-compat` focused-window object
// (`{id, title, output, x, y, width, height}`) and returns
// { x, y, width, height }, or null when the geometry is missing or empty.
function parseWindowGeometry(window) {
  if (window === null || typeof window !== "object") {
    return null;
  }
  var keys = ["x", "y", "width", "height"];
  for (var i = 0; i < keys.length; i++) {
    if (typeof window[keys[i]] !== "number" || !isFinite(window[keys[i]])) {
      return null;
    }
  }
  if (window.width <= 0 || window.height <= 0) {
    return null;
  }
  return {
    x: Math.round(window.x),
    y: Math.round(window.y),
    width: Math.round(window.width),
    height: Math.round(window.height)
  };
}

var FORMATS = ["png", "jpg", "webp"];

function normalizeFormat(format) {
  return typeof format === "string" && FORMATS.indexOf(format) !== -1 ? format : "png";
}

// `screenshot-YYYY-MM-DD_HH-MM-SS.<format>` in local time, zero-padded.
function buildFilename(ms, format) {
  var date = new Date(toFinite(ms));
  var ext = normalizeFormat(format);
  function pad(value) {
    return value < 10 ? "0" + value : "" + value;
  }
  return "screenshot-" + date.getFullYear() + "-" + pad(date.getMonth() + 1) +
    "-" + pad(date.getDate()) + "_" + pad(date.getHours()) + "-" +
    pad(date.getMinutes()) + "-" + pad(date.getSeconds()) + "." + ext;
}

// Command argv to persist a temporary PNG to the chosen format on disk.
function saveCommand(src, dest, format) {
  var ext = normalizeFormat(format);
  if (ext === "png") {
    return ["cp", src, dest];
  }
  return ["magick", src, "-quality", "85", dest];
}

// New array without the last annotation; [] for empty input; the input is
// never mutated.
function undoAnnotation(list) {
  if (!(list instanceof Array) || list.length === 0) {
    return [];
  }
  return list.slice(0, list.length - 1);
}

function hasUnsafeSegment(path) {
  if (typeof path !== "string") {
    return true;
  }
  for (var i = 0; i < path.length; i++) {
    var code = path.charCodeAt(i);
    if (code < 32 || code === 127) {
      return true;
    }
  }
  var parts = path.split("/");
  for (var j = 0; j < parts.length; j++) {
    if (parts[j] === "..") {
      return true;
    }
  }
  return false;
}

// Expands a leading `~/` with home, mirroring wallpaper.js. Returns "" when
// the directory is empty, blank, or escapes with `..` or control chars.
function expandDirectory(dir, home) {
  if (typeof dir !== "string") {
    return "";
  }
  var clean = dir.trim();
  if (clean === "" || hasUnsafeSegment(clean)) {
    return "";
  }
  if (clean === "~") {
    clean = typeof home === "string" ? home : "";
  } else if (clean.indexOf("~/") === 0) {
    if (typeof home !== "string" || home === "") {
      return "";
    }
    clean = home.replace(/\/+$/, "") + clean.slice(1);
  }
  if (clean.length > 1) {
    clean = clean.replace(/\/+$/, "");
  }
  return clean;
}

// Name of the focused output in a `noir-compat` outputs snapshot line
// (`{"data":[{name, focused, ...}]}`), or "" when none is focused or the
// line is not a snapshot.
function parseFocusedOutput(line) {
  if (typeof line !== "string" || line === "") {
    return "";
  }
  var message = null;
  try {
    message = JSON.parse(line);
  } catch (error) {
    return "";
  }
  if (message === null || typeof message !== "object" || !(message.data instanceof Array)) {
    return "";
  }
  for (var i = 0; i < message.data.length; i++) {
    var entry = message.data[i];
    if (entry !== null && typeof entry === "object" && entry.focused === true
      && typeof entry.name === "string") {
      return entry.name;
    }
  }
  return "";
}
