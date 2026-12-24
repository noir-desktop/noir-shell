.pragma library

// Pure helpers for the full-screen wallpaper carousel (variant B).
// Tested by tst_carousel.qml. Indexes are 0-based.

var FITS = ["fill", "fit", "center", "tile"];

function wrapIndex(index, delta, count) {
  var n = Math.max(0, Math.floor(Number(count) || 0));
  if (n === 0) {
    return 0;
  }
  var base = Math.floor(Number(index) || 0) + Math.floor(Number(delta) || 0);
  var mod = base % n;
  if (mod < 0) {
    mod += n;
  }
  return mod;
}

function stripExtension(name) {
  if (typeof name !== "string") {
    return "";
  }
  var dot = name.lastIndexOf(".");
  if (dot <= 0) {
    return name;
  }
  return name.slice(0, dot);
}

function displayName(file) {
  return stripExtension(file);
}

function basename(path) {
  if (typeof path !== "string") {
    return "";
  }
  var clean = path.replace(/\/+$/, "");
  if (clean === "") {
    return "";
  }
  var slash = clean.lastIndexOf("/");
  return slash >= 0 ? clean.slice(slash + 1) : clean;
}

function filterFiles(files, query) {
  if (!(files instanceof Array)) {
    return [];
  }
  var q = typeof query === "string" ? query.trim().toLowerCase() : "";
  if (q === "") {
    return files.slice();
  }
  var out = [];
  for (var i = 0; i < files.length; i++) {
    var name = files[i];
    if (typeof name !== "string") {
      continue;
    }
    if (stripExtension(name).toLowerCase().indexOf(q) !== -1) {
      out.push(name);
    }
  }
  return out;
}

function keepSelection(files, current) {
  if (!(files instanceof Array) || files.length === 0) {
    return 0;
  }
  var idx = files.indexOf(current);
  return idx >= 0 ? idx : 0;
}

function slots(count, index) {
  var n = Math.max(0, Math.floor(Number(count) || 0));
  var out = [-1, -1, -1, -1, -1];
  if (n === 0) {
    return out;
  }
  var base = Math.floor(Number(index) || 0);
  if (n >= 5) {
    for (var k = 0; k < 5; k++) {
      var wrapped = (base + (k - 2)) % n;
      if (wrapped < 0) {
        wrapped += n;
      }
      out[k] = wrapped;
    }
    return out;
  }
  for (var j = 0; j < 5; j++) {
    var pos = base + (j - 2);
    out[j] = (pos >= 0 && pos < n) ? pos : -1;
  }
  return out;
}

function counterText(index, count) {
  var n = Math.max(0, Math.floor(Number(count) || 0));
  if (n === 0) {
    return "";
  }
  return (Math.floor(Number(index) || 0) + 1) + " / " + n;
}

function nextFit(current) {
  var idx = FITS.indexOf(current);
  if (idx < 0) {
    return "fill";
  }
  return FITS[(idx + 1) % FITS.length];
}
