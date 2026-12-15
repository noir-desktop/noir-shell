.pragma library

// Pure screenshot helpers: region math, umbriel output parsing, filenames,
// annotation history and directory expansion. Every parser returns a neutral
// value on malformed input, never a throw.
// Tested without a compositor by tst_screenshot.qml.

var GEOMETRY = /(\d+)x(\d+)([+-]\d+)([+-]\d+)/;
var FOCUSED_LINE = /^\s*\*?\s*([A-Za-z0-9._:-]+)\s*:/;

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

// Parses one `umbriel focused-window` line (`*<id>\t<title>\t[tile WxH+X+Y]`)
// and returns { x, y, width, height }, or null on invalid/empty input.
function parseWindowGeometry(line) {
  if (typeof line !== "string") {
    return null;
  }
  var clean = line.trim();
  if (clean === "") {
    return null;
  }
  var bracket = clean.match(/\[([^\[\]]*)\]\s*$/);
  if (bracket === null) {
    return null;
  }
  var geometry = bracket[1].match(GEOMETRY);
  if (geometry === null) {
    return null;
  }
  return {
    x: parseInt(geometry[3], 10),
    y: parseInt(geometry[4], 10),
    width: parseInt(geometry[1], 10),
    height: parseInt(geometry[2], 10)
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

// Output name of the `(focused)` line of `umbriel workspaces` text output,
// or "" when no line is focused.
function parseFocusedOutput(text) {
  if (typeof text !== "string" || text === "") {
    return "";
  }
  var lines = text.split(/\r?\n/);
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].indexOf("(focused)") === -1) {
      continue;
    }
    var match = lines[i].match(FOCUSED_LINE);
    if (match !== null) {
      return match[1];
    }
  }
  return "";
}
