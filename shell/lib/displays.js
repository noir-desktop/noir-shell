.pragma library

// Pure display arrangement helpers for the floating display editor.
// Every parser returns a neutral value on malformed input, never a throw.
// Tested without a compositor by tst_displays.

function toFinite(value) {
  var number = Number(value);
  return isFinite(number) ? number : 0;
}

function isValidEntry(entry) {
  if (entry === null || typeof entry !== "object" || entry instanceof Array) {
    return false;
  }
  if (typeof entry.name !== "string" || entry.name === "") {
    return false;
  }
  if (typeof entry.configName !== "string" || entry.configName === "") {
    return false;
  }
  if (!isFinite(entry.width) || entry.width <= 0) {
    return false;
  }
  if (!isFinite(entry.height) || entry.height <= 0) {
    return false;
  }
  if (!isFinite(entry.x) || !isFinite(entry.y)) {
    return false;
  }
  return true;
}

// Parses one `umbriel subscribe outputs` JSON line into output entries:
// [{ name, configName, width, height, x, y }]. Returns [] on malformed
// input; an entry with an empty name, an empty config name or a
// non-positive size is dropped, and [] wins when any entry is unusable.
function parseOutputs(line) {
  if (typeof line !== "string" || line === "") {
    return [];
  }
  var parsed;
  try {
    parsed = JSON.parse(line);
  } catch (_) {
    return [];
  }
  if (parsed === null || typeof parsed !== "object" || parsed instanceof Array) {
    return [];
  }
  if (parsed.event !== "outputs" || !(parsed.data instanceof Array)) {
    return [];
  }
  var result = [];
  for (var i = 0; i < parsed.data.length; i++) {
    var raw = parsed.data[i];
    if (raw === null || typeof raw !== "object" || raw instanceof Array) {
      return [];
    }
    var size = raw.logical_size;
    var position = raw.position;
    if (size === null || typeof size !== "object" || size instanceof Array) {
      return [];
    }
    if (position === null || typeof position !== "object" || position instanceof Array) {
      return [];
    }
    var entry = {
      name: raw.name,
      configName: raw.config_name,
      width: toFinite(size.width),
      height: toFinite(size.height),
      x: toFinite(position.x),
      y: toFinite(position.y)
    };
    if (typeof raw.name !== "string" || raw.name === "") {
      return [];
    }
    if (typeof raw.config_name !== "string" || raw.config_name === "") {
      return [];
    }
    if (!(entry.width > 0) || !(entry.height > 0)) {
      return [];
    }
    result.push(entry);
  }
  return result;
}

// Editable copy of parsed outputs. Mutating the draft never touches the
// snapshot it came from.
function buildDraft(outputs) {
  if (!(outputs instanceof Array)) {
    return [];
  }
  var draft = [];
  for (var i = 0; i < outputs.length; i++) {
    var entry = outputs[i];
    if (!isValidEntry(entry)) {
      continue;
    }
    draft.push({
      name: entry.name,
      configName: entry.configName,
      width: entry.width,
      height: entry.height,
      x: entry.x,
      y: entry.y
    });
  }
  return draft;
}

// Union box of every draft entry: { x, y, width, height }.
// Null when the draft is empty or holds no usable entry.
function layoutBounds(draft) {
  if (!(draft instanceof Array) || draft.length === 0) {
    return null;
  }
  var first = true;
  var minX = 0;
  var minY = 0;
  var maxX = 0;
  var maxY = 0;
  for (var i = 0; i < draft.length; i++) {
    var entry = draft[i];
    if (!isValidEntry(entry)) {
      continue;
    }
    if (first) {
      minX = entry.x;
      minY = entry.y;
      maxX = entry.x + entry.width;
      maxY = entry.y + entry.height;
      first = false;
    } else {
      if (entry.x < minX) {
        minX = entry.x;
      }
      if (entry.y < minY) {
        minY = entry.y;
      }
      if (entry.x + entry.width > maxX) {
        maxX = entry.x + entry.width;
      }
      if (entry.y + entry.height > maxY) {
        maxY = entry.y + entry.height;
      }
    }
  }
  if (first) {
    return null;
  }
  return { x: minX, y: minY, width: maxX - minX, height: maxY - minY };
}

// Largest scale that fits bounds into the canvas without distortion.
// 0 when the bounds or the canvas are degenerate.
function fitScale(bounds, canvasW, canvasH) {
  if (bounds === null || typeof bounds !== "object" || bounds instanceof Array) {
    return 0;
  }
  var w = toFinite(bounds.width);
  var h = toFinite(bounds.height);
  var cw = toFinite(canvasW);
  var ch = toFinite(canvasH);
  if (!(w > 0) || !(h > 0) || !(cw > 0) || !(ch > 0)) {
    return 0;
  }
  var scale = Math.min(cw / w, ch / h);
  return isFinite(scale) && scale > 0 ? scale : 0;
}

// Umbriel clamps output positions to this range (output.<name>.position
// is an int_array with min -100000 and max 100000).
var POSITION_MIN = -100000;
var POSITION_MAX = 100000;

// Edges within this many layout pixels pull together, so exact abutment
// is reachable by pointer: a near miss snaps instead of overlapping.
var SNAP_PX = 20;

function clampPosition(value) {
  var rounded = Math.round(toFinite(value));
  if (rounded < POSITION_MIN) {
    return POSITION_MIN;
  }
  if (rounded > POSITION_MAX) {
    return POSITION_MAX;
  }
  return rounded;
}

function copyEntry(entry) {
  return {
    name: entry.name,
    configName: entry.configName,
    width: entry.width,
    height: entry.height,
    x: entry.x,
    y: entry.y
  };
}

// Nearest edge of another entry to value, when within SNAP_PX.
// Otherwise value comes back unchanged.
function snapAxis(value, size, edges) {
  var best = value;
  var bestDistance = SNAP_PX + 1;
  for (var i = 0; i < edges.length; i++) {
    var distance = Math.abs(value - edges[i]);
    if (distance < bestDistance) {
      bestDistance = distance;
      best = edges[i];
    }
    var far = edges[i] - size;
    var farDistance = Math.abs(value - far);
    if (farDistance < bestDistance) {
      bestDistance = farDistance;
      best = far;
    }
  }
  return bestDistance <= SNAP_PX ? best : value;
}

// Snapped top-left for one output: each axis pulls to the nearest
// same-axis edge of another entry (own left/top to their left/top, own
// left/top offset by own size to their right/bottom). Unknown names and
// empty drafts return the position unchanged.
function snapPos(draft, name, x, y) {
  if (!(draft instanceof Array)) {
    return { x: x, y: y };
  }
  var moving = null;
  for (var i = 0; i < draft.length; i++) {
    if (isValidEntry(draft[i]) && draft[i].name === name) {
      moving = draft[i];
      break;
    }
  }
  if (moving === null) {
    return { x: x, y: y };
  }
  var vertical = [];
  var horizontal = [];
  for (var j = 0; j < draft.length; j++) {
    var other = draft[j];
    if (!isValidEntry(other) || other.name === name) {
      continue;
    }
    vertical.push(other.x, other.x + other.width);
    horizontal.push(other.y, other.y + other.height);
  }
  if (vertical.length === 0) {
    return { x: x, y: y };
  }
  return {
    x: snapAxis(x, moving.width, vertical),
    y: snapAxis(y, moving.height, horizontal)
  };
}

function placeEntry(copy, draft, x, y) {
  var snapped = snapPos(draft, copy.name, x, y);
  copy.x = clampPosition(snapped.x);
  copy.y = clampPosition(snapped.y);
}

// New draft with one output shifted by (dx, dy). Nearby edges snap
// together. The input is never mutated; an unknown name returns an
// unchanged copy.
function moveEntry(draft, name, dx, dy) {
  if (!(draft instanceof Array)) {
    return [];
  }
  var next = [];
  for (var i = 0; i < draft.length; i++) {
    var entry = draft[i];
    if (!isValidEntry(entry)) {
      continue;
    }
    var copy = copyEntry(entry);
    if (copy.name === name) {
      placeEntry(copy, draft, copy.x + toFinite(dx), copy.y + toFinite(dy));
    }
    next.push(copy);
  }
  return next;
}

// New draft with one output at an absolute position. Nearby edges snap
// together. The input is never mutated; an unknown name returns an
// unchanged copy.
function setEntryPos(draft, name, x, y) {
  if (!(draft instanceof Array)) {
    return [];
  }
  var next = [];
  for (var i = 0; i < draft.length; i++) {
    var entry = draft[i];
    if (!isValidEntry(entry)) {
      continue;
    }
    var copy = copyEntry(entry);
    if (copy.name === name) {
      placeEntry(copy, draft, x, y);
    }
    next.push(copy);
  }
  return next;
}

function usableEntries(draft) {
  var entries = [];
  if (!(draft instanceof Array)) {
    return entries;
  }
  for (var i = 0; i < draft.length; i++) {
    if (isValidEntry(draft[i])) {
      entries.push(draft[i]);
    }
  }
  return entries;
}

// True when two outputs share a display area (edge-touching does not
// count: abutting outputs are the normal case).
function entriesOverlap(a, b) {
  var xOverlap = Math.min(a.x + a.width, b.x + b.width) - Math.max(a.x, b.x);
  var yOverlap = Math.min(a.y + a.height, b.y + b.height) - Math.max(a.y, b.y);
  return xOverlap > 0 && yOverlap > 0;
}

// True when two outputs share an edge segment of positive length.
// Corner-only contact does not connect: the pointer cannot cross there.
function entriesTouch(a, b) {
  var vertical = (a.x + a.width === b.x || b.x + b.width === a.x)
    && Math.min(a.y + a.height, b.y + b.height) - Math.max(a.y, b.y) > 0;
  var horizontal = (a.y + a.height === b.y || b.y + b.height === a.y)
    && Math.min(a.x + a.width, b.x + b.width) - Math.max(a.x, b.x) > 0;
  return vertical || horizontal;
}

// True when any two outputs share a display area.
function hasOverlap(draft) {
  var entries = usableEntries(draft);
  for (var i = 0; i < entries.length; i++) {
    for (var j = i + 1; j < entries.length; j++) {
      if (entriesOverlap(entries[i], entries[j])) {
        return true;
      }
    }
  }
  return false;
}

// True when every output reaches every other through shared edges.
// A single output (or none) is trivially connected.
function isConnected(draft) {
  var entries = usableEntries(draft);
  if (entries.length < 2) {
    return true;
  }
  var reached = [entries[0]];
  var expanded = true;
  while (expanded) {
    expanded = false;
    for (var i = 0; i < entries.length; i++) {
      var known = false;
      for (var k = 0; k < reached.length; k++) {
        if (reached[k] === entries[i]) {
          known = true;
          break;
        }
      }
      if (known) {
        continue;
      }
      for (var m = 0; m < reached.length; m++) {
        if (entriesTouch(entries[i], reached[m])) {
          reached.push(entries[i]);
          expanded = true;
          break;
        }
      }
    }
  }
  return reached.length === entries.length;
}

// Layout verdict: overlap wins over gap, so the editor names the more
// destructive problem first.
function validate(draft) {
  if (hasOverlap(draft)) {
    return { ok: false, reason: "overlap" };
  }
  if (!isConnected(draft)) {
    return { ok: false, reason: "gap" };
  }
  return { ok: true, reason: "" };
}

// Seconds the applied layout stays on screen before the editor reverts
// it without an explicit keep.
var CONFIRM_SECONDS = 15;

// Config key holding one output position: output."<config name>".position.
// "" when the config name is missing or would break the key quoting.
function positionKey(configName) {
  if (typeof configName !== "string" || configName === "") {
    return "";
  }
  if (configName.indexOf('"') !== -1 || configName.indexOf("\\") !== -1) {
    return "";
  }
  return 'output."' + configName + '".position';
}

// umbriel config set commands applying every drafted position, ordered by
// output name so repeated applies run in the same order. Entries without
// a usable config name are skipped.
function applyCommands(draft) {
  var entries = usableEntries(draft).slice();
  entries.sort(function (a, b) {
    return a.name < b.name ? -1 : (a.name > b.name ? 1 : 0);
  });
  var commands = [];
  for (var i = 0; i < entries.length; i++) {
    var key = positionKey(entries[i].configName);
    if (key === "") {
      continue;
    }
    commands.push(["umbriel", "config", "set", key,
      "[" + entries[i].x + ", " + entries[i].y + "]"]);
  }
  return commands;
}

// Plain { name: { x, y } } copy of drafted positions, for the revert path.
function snapshotPositions(draft) {
  var snapshot = {};
  var entries = usableEntries(draft);
  for (var i = 0; i < entries.length; i++) {
    snapshot[entries[i].name] = { x: entries[i].x, y: entries[i].y };
  }
  return snapshot;
}

// New draft with positions taken from a snapshot where names match.
// Unknown names keep their drafted position; the input is never mutated.
function restorePositions(draft, snapshot) {
  if (!(draft instanceof Array)) {
    return [];
  }
  var next = [];
  for (var i = 0; i < draft.length; i++) {
    var entry = draft[i];
    if (!isValidEntry(entry)) {
      continue;
    }
    var copy = copyEntry(entry);
    if (snapshot !== null && typeof snapshot === "object" && !(snapshot instanceof Array)) {
      var saved = snapshot[copy.name];
      if (saved !== null && typeof saved === "object" && !(saved instanceof Array)) {
        copy.x = clampPosition(saved.x);
        copy.y = clampPosition(saved.y);
      }
    }
    next.push(copy);
  }
  return next;
}

// Canvas pixels of one draft entry. originX/originY is the canvas point
// where the layout bounds origin lands (used to center the layout).
// Geometry only: the config name is irrelevant on the canvas.
function entryRect(entry, bounds, scale, originX, originY) {
  if (entry === null || typeof entry !== "object" || entry instanceof Array) {
    return { x: 0, y: 0, width: 0, height: 0 };
  }
  var w = toFinite(entry.width);
  var h = toFinite(entry.height);
  var x = toFinite(entry.x);
  var y = toFinite(entry.y);
  if (!(w > 0) || !(h > 0) || !isFinite(entry.x) || !isFinite(entry.y)) {
    return { x: 0, y: 0, width: 0, height: 0 };
  }
  var s = toFinite(scale);
  var ox = toFinite(originX);
  var oy = toFinite(originY);
  if (!(s > 0)) {
    return { x: 0, y: 0, width: 0, height: 0 };
  }
  var bx = (bounds && isFinite(bounds.x)) ? Number(bounds.x) : 0;
  var by = (bounds && isFinite(bounds.y)) ? Number(bounds.y) : 0;
  return {
    x: Math.round(ox + (x - bx) * s),
    y: Math.round(oy + (y - by) * s),
    width: Math.max(1, Math.round(w * s)),
    height: Math.max(1, Math.round(h * s))
  };
}
