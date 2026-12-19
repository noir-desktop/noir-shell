.pragma library
.import "config.js" as ConfigLogic

// Settings page registry, theme listing and bar height helpers. Pure logic,
// tested without a compositor. The QML singleton SettingsPages keeps the
// state; this module holds the rules so they get tests first.

var ID_PATTERN = /^(?:[a-z][a-z0-9-]{0,31}|plugin-(?:local\.)?[a-z][a-z0-9-]{0,47})(?![\s\S])/;

function isValidId(value) {
  return typeof value === "string" && ID_PATTERN.test(value);
}

function isValidLabel(value) {
  return typeof value === "string" && value.length >= 1 && value.length <= 40 && value.trim() !== "";
}

function isValidIcon(value) {
  return typeof value === "string" && value.trim() !== "";
}

function hasId(pages, id) {
  for (var i = 0; i < pages.length; i++) {
    if (pages[i] && pages[i].id === id) {
      return true;
    }
  }
  return false;
}

// Appends a page without mutating the input array. On failure the input
// array is returned with the first matching error.
function addPage(pages, page) {
  var candidate = page || {};
  var error = "";
  if (!isValidId(candidate.id)) {
    error = "invalid id";
  } else if (!isValidLabel(candidate.label)) {
    error = "invalid label";
  } else if (!isValidIcon(candidate.icon)) {
    error = "invalid icon";
  } else if (candidate.component === null || candidate.component === undefined) {
    error = "missing component";
  } else if (candidate.placement !== "top" && candidate.placement !== "bottom") {
    error = "invalid placement";
  } else if (hasId(pages, candidate.id)) {
    error = "duplicate id";
  }
  if (error !== "") {
    return { ok: false, pages: pages, error: error };
  }
  return { ok: true, pages: pages.concat([page]), error: "" };
}

function removePage(pages, id) {
  var found = false;
  var next = [];
  for (var i = 0; i < (pages || []).length; i++) {
    if (pages[i] && pages[i].id === id) {
      found = true;
    } else {
      next.push(pages[i]);
    }
  }
  return {ok: found, pages: next};
}

// Top pages in registration order, then bottom pages in registration order.
function orderedPages(pages) {
  var top = [];
  var bottom = [];
  for (var i = 0; i < pages.length; i++) {
    if (pages[i] && pages[i].placement === "bottom") {
      bottom.push(pages[i]);
    } else {
      top.push(pages[i]);
    }
  }
  return top.concat(bottom);
}

function firstPageId(pages) {
  for (var i = 0; i < pages.length; i++) {
    if (pages[i] && pages[i].placement === "top") {
      return pages[i].id;
    }
  }
  if (pages.length > 0 && pages[0]) {
    return pages[0].id;
  }
  return "";
}

function startPageId(pages, requestedId) {
  if (hasId(pages, requestedId)) {
    return requestedId;
  }
  return firstPageId(pages);
}

// Index of the next navigation item, wrapping around. Returns -1 when there
// is nothing to move to. An index outside the list restarts at the edge the
// delta points away from.
function nextIndex(index, delta, count) {
  if (typeof count !== "number" || !isFinite(count) || count <= 0) {
    return -1;
  }
  var total = Math.floor(count);
  if (total <= 0) {
    return -1;
  }
  if (typeof index === "number" && isFinite(index) && Math.floor(index) === index && index >= 0 && index < total) {
    return (((index + delta) % total) + total) % total;
  }
  return delta > 0 ? 0 : total - 1;
}

// Theme file stems from an `ls -1` listing: every `.json` line whose stem is
// a valid theme name, deduplicated and sorted in code-unit order.
function parseThemeNames(text) {
  if (typeof text !== "string" || text === "") {
    return [];
  }
  var names = [];
  var lines = text.split("\n");
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i];
    if (line.length <= 5 || line.slice(-5) !== ".json") {
      continue;
    }
    var stem = line.slice(0, -5);
    if (!ConfigLogic.isThemeName(stem) || names.indexOf(stem) !== -1) {
      continue;
    }
    names.push(stem);
  }
  names.sort();
  return names;
}

// Merges the shipped and user theme lists into one sorted model. A name in
// both lists appears once as "user", because Theme.qml reads the user file.
function mergeThemes(shipped, user) {
  var shippedNames = Array.isArray(shipped) ? shipped : [];
  var userNames = Array.isArray(user) ? user : [];
  var all = [];
  for (var i = 0; i < shippedNames.length; i++) {
    if (all.indexOf(shippedNames[i]) === -1) {
      all.push(shippedNames[i]);
    }
  }
  for (var j = 0; j < userNames.length; j++) {
    if (all.indexOf(userNames[j]) === -1) {
      all.push(userNames[j]);
    }
  }
  all.sort();
  var merged = [];
  for (var k = 0; k < all.length; k++) {
    merged.push({ name: all[k], source: userNames.indexOf(all[k]) !== -1 ? "user" : "shipped" });
  }
  return merged;
}

// Bar height from any input: finite numbers round and clamp to 16..120,
// decimal strings parse first, everything else is null.
function clampHeight(value) {
  var num = value;
  if (typeof num === "string") {
    if (num.trim() === "") {
      return null;
    }
    num = Number(num);
  }
  if (typeof num !== "number" || !isFinite(num)) {
    return null;
  }
  var rounded = Math.round(num);
  if (rounded < ConfigLogic.MIN_HEIGHT) {
    return ConfigLogic.MIN_HEIGHT;
  }
  if (rounded > ConfigLogic.MAX_HEIGHT) {
    return ConfigLogic.MAX_HEIGHT;
  }
  return rounded;
}

function heightLabel(value) {
  if (typeof value !== "number" || !isFinite(value)) {
    return "--";
  }
  return Math.round(value) + " px";
}

var VISUALIZER_MIN_INTENSITY = 50;
var VISUALIZER_MAX_INTENSITY = 200;
var VISUALIZER_INTENSITY_STEP = 10;

function clampVisualizerIntensity(value) {
  var num = value;
  if (typeof num === "string") {
    if (num.trim() === "") {
      return null;
    }
    num = Number(num);
  }
  if (typeof num !== "number" || !isFinite(num)) {
    return null;
  }
  var stepped = Math.round(num / VISUALIZER_INTENSITY_STEP) * VISUALIZER_INTENSITY_STEP;
  if (stepped < VISUALIZER_MIN_INTENSITY) {
    return VISUALIZER_MIN_INTENSITY;
  }
  if (stepped > VISUALIZER_MAX_INTENSITY) {
    return VISUALIZER_MAX_INTENSITY;
  }
  return stepped;
}

function intensityLabel(value) {
  if (typeof value !== "number" || !isFinite(value)) {
    return "--";
  }
  return Math.round(value) + "%";
}
