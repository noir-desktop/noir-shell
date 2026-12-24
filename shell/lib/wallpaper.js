.pragma library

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

function isImageFile(name) {
  if (typeof name !== "string" || name === "" || name[0] === ".") {
    return false;
  }
  if (name.indexOf("/") !== -1 || hasUnsafeSegment(name)) {
    return false;
  }
  var lower = name.toLowerCase();
  var exts = [".png", ".jpg", ".jpeg", ".webp", ".svg", ".bmp"];
  for (var i = 0; i < exts.length; i++) {
    var ext = exts[i];
    if (lower.length > ext.length && lower.slice(-ext.length) === ext) {
      return true;
    }
  }
  return false;
}

function filterImages(lsStdout) {
  if (typeof lsStdout !== "string" || lsStdout === "") {
    return [];
  }
  var lines = lsStdout.split(/\r?\n/);
  var out = [];
  for (var i = 0; i < lines.length; i++) {
    var name = lines[i].trim();
    if (isImageFile(name)) {
      out.push(name);
    }
  }
  out.sort(function (a, b) {
    var la = a.toLowerCase();
    var lb = b.toLowerCase();
    if (la < lb) {
      return -1;
    }
    if (la > lb) {
      return 1;
    }
    return 0;
  });
  return out;
}

function fillModeFor(fit) {
  if (fit === "fit") {
    return "PreserveAspectFit";
  }
  if (fit === "center") {
    return "Pad";
  }
  if (fit === "tile") {
    return "Tile";
  }
  return "PreserveAspectCrop";
}

function nextWallpaper(files, current) {
  if (!(files instanceof Array) || files.length === 0) {
    return "";
  }
  var idx = files.indexOf(current);
  if (idx < 0 || idx + 1 >= files.length) {
    return files[0];
  }
  return files[idx + 1];
}

function resolvePath(dir, filename, home) {
  var base = expandDirectory(dir, home);
  if (base === "" || !isImageFile(filename)) {
    return "";
  }
  return base + "/" + filename;
}

// ---- wallpaper daemon (noir-wallpaper) ----

var ENGINE_RESTART_LIMIT = 3;
var ENGINE_RESTART_WINDOW_MS = 30000;
var DEFAULT_BACKGROUND = "#0B0B0C";
var FITS = ["fill", "fit", "center", "tile"];

// One JSON line for the daemon, or "" when there is nothing to send.
// state.kind is "set", "hide" or "show"; "set" also needs path, fit,
// background (#RRGGBB) and fadeMs.
function engineCommand(state) {
  if (!state || typeof state !== "object") {
    return "";
  }
  if (state.kind === "hide") {
    return JSON.stringify({ cmd: "hide" });
  }
  if (state.kind === "show") {
    return JSON.stringify({ cmd: "show" });
  }
  if (state.kind !== "set" || typeof state.path !== "string" || state.path === "") {
    return "";
  }
  var fit = FITS.indexOf(state.fit) !== -1 ? state.fit : "fill";
  var background = typeof state.background === "string" && /^#[0-9a-fA-F]{6}$/.test(state.background) ? state.background : DEFAULT_BACKGROUND;
  var fade = typeof state.fadeMs === "number" && state.fadeMs > 0 ? Math.round(state.fadeMs) : 0;
  return JSON.stringify({ cmd: "set", path: state.path, fit: fit, background: background, fade_ms: fade });
}

// True while fewer than 3 restarts happened in the last 30 seconds.
function allowRestart(timestamps, nowMs) {
  if (!(timestamps instanceof Array)) {
    return true;
  }
  var recent = 0;
  for (var i = 0; i < timestamps.length; i++) {
    if (nowMs - timestamps[i] < ENGINE_RESTART_WINDOW_MS) {
      recent++;
    }
  }
  return recent < ENGINE_RESTART_LIMIT;
}

// The Qt wallpaper windows run when the config asks for them, when the daemon
// binary is missing, or after the daemon crashed too often.
function useQtEngine(engine, binaryMissing, gaveUp) {
  return engine === "qt" || binaryMissing === true || gaveUp === true;
}

function isSvg(path) {
  return typeof path === "string" && /\.svg$/i.test(path);
}

// The carousel can preview an SVG only when the Qt engine paints it: the
// noir-wallpaper daemon has no SVG support, so a daemon-backed session
// blocks SVG selection and keeps the saved wallpaper.
function selectable(path, daemonActive) {
  if (daemonActive === true && isSvg(path)) {
    return false;
  }
  return true;
}
