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
