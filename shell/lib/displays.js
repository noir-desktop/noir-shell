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
