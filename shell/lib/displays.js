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
    var ua = raw.usable_area;
    var usableArea = null;
    if (ua !== null && typeof ua === "object" && !(ua instanceof Array)
      && toFinite(ua.width) > 0 && toFinite(ua.height) > 0) {
      usableArea = {
        x: toFinite(ua.x),
        y: toFinite(ua.y),
        width: toFinite(ua.width),
        height: toFinite(ua.height)
      };
    }
    var entry = {
      name: raw.name,
      configName: raw.config_name,
      model: typeof raw.model === "string" ? raw.model : "",
      serial: typeof raw.serial === "string" ? raw.serial : "",
      scale: (isFinite(Number(raw.scale)) && Number(raw.scale) > 0) ? Number(raw.scale) : 1,
      transform: typeof raw.transform === "string" ? raw.transform : "normal",
      powered: raw.powered !== false,
      enabled: raw.enabled !== false,
      focused: raw.focused === true,
      usableArea: usableArea,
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

// Editable copy of enabled parsed outputs. Mutating the draft never touches
// the snapshot it came from.
function buildDraft(outputs) {
  if (!(outputs instanceof Array)) {
    return [];
  }
  var draft = [];
  for (var i = 0; i < outputs.length; i++) {
    var entry = outputs[i];
    if (!isValidEntry(entry) || entry.enabled === false) {
      continue;
    }
    draft.push(copyEntry(entry));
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

// Edges within this many canvas pixels pull together on pointer drop.
var SNAP_CANVAS_PX = 12;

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
    model: typeof entry.model === "string" ? entry.model : "",
    serial: typeof entry.serial === "string" ? entry.serial : "",
    scale: (isFinite(entry.scale) && entry.scale > 0) ? entry.scale : 1,
    transform: typeof entry.transform === "string" ? entry.transform : "normal",
    powered: entry.powered !== false,
    enabled: entry.enabled !== false,
    focused: entry.focused === true,
    usableArea: entry.usableArea || null,
    width: entry.width,
    height: entry.height,
    x: entry.x,
    y: entry.y
  };
}

function candidateHasOverlap(moving, candX, candY, others) {
  var testBox = { x: candX, y: candY, width: moving.width, height: moving.height };
  for (var i = 0; i < others.length; i++) {
    if (entriesOverlap(testBox, others[i])) {
      return true;
    }
  }
  return false;
}

// Pointer-drop snap within SNAP_CANVAS_PX canvas pixels.
// Finds nearest eligible edge creating a shared segment without overlap,
// breaking ties by connector name and then horizontal axis.
function dropPos(draft, name, x, y, scale) {
  if (!(draft instanceof Array) || !(scale > 0)) {
    return { x: clampPosition(x), y: clampPosition(y) };
  }
  var moving = null;
  var others = [];
  for (var i = 0; i < draft.length; i++) {
    if (!isValidEntry(draft[i])) {
      continue;
    }
    if (draft[i].name === name) {
      moving = draft[i];
    } else {
      others.push(draft[i]);
    }
  }
  if (moving === null || others.length === 0) {
    return { x: clampPosition(x), y: clampPosition(y) };
  }
  others.sort(function (a, b) {
    return a.name < b.name ? -1 : (a.name > b.name ? 1 : 0);
  });

  var maxDist = SNAP_CANVAS_PX / scale;
  var rx = Math.round(toFinite(x));
  var ry = Math.round(toFinite(y));

  function bestForAxis(isHorizontal, fixedOther) {
    var bestVal = isHorizontal ? rx : ry;
    var bestDist = maxDist + 1e-6;
    var bestName = "";
    var rawOther = fixedOther !== null ? fixedOther : (isHorizontal ? ry : rx);
    for (var j = 0; j < others.length; j++) {
      var o = others[j];
      var targets = isHorizontal
        ? [o.x + o.width, o.x - moving.width, o.x, o.x + o.width - moving.width]
        : [o.y + o.height, o.y - moving.height, o.y, o.y + o.height - moving.height];
      var rawVal = isHorizontal ? rx : ry;
      for (var t = 0; t < targets.length; t++) {
        var dist = Math.abs(rawVal - targets[t]);
        if (dist > maxDist) {
          continue;
        }
        var cx = isHorizontal ? targets[t] : rawOther;
        var cy = isHorizontal ? rawOther : targets[t];
        if (candidateHasOverlap(moving, cx, cy, others)) {
          continue;
        }
        var box = { x: cx, y: cy, width: moving.width, height: moving.height };
        if (!entriesTouch(box, o)) {
          continue;
        }
        if (dist < bestDist - 1e-6 || (Math.abs(dist - bestDist) <= 1e-6 && (bestName === "" || o.name < bestName))) {
          bestDist = dist;
          bestVal = targets[t];
          bestName = o.name;
        }
      }
    }
    return { val: bestVal, dist: bestDist, found: bestName !== "", name: bestName };
  }

  var hx = bestForAxis(true, null);
  var vy = bestForAxis(false, null);
  var finalX = rx;
  var finalY = ry;

  if (hx.found && vy.found) {
    if (!candidateHasOverlap(moving, hx.val, vy.val, others)) {
      finalX = hx.val;
      finalY = vy.val;
    } else if (hx.dist <= vy.dist) {
      finalX = hx.val;
    } else {
      finalY = vy.val;
    }
  } else if (hx.found) {
    finalX = hx.val;
    var alignY = bestForAxis(false, hx.val);
    if (alignY.found) {
      finalY = alignY.val;
    }
  } else if (vy.found) {
    finalY = vy.val;
    var alignX = bestForAxis(true, vy.val);
    if (alignX.found) {
      finalX = alignX.val;
    }
  }

  return { x: clampPosition(finalX), y: clampPosition(finalY) };
}

// New draft with one output shifted by (dx, dy) without snapping (keyboard).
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
      copy.x = clampPosition(copy.x + toFinite(dx));
      copy.y = clampPosition(copy.y + toFinite(dy));
    }
    next.push(copy);
  }
  return next;
}

// New draft with one output at an absolute position (no snap unless dropEntryPos is used).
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
      copy.x = clampPosition(x);
      copy.y = clampPosition(y);
    }
    next.push(copy);
  }
  return next;
}

// New draft with one output dropped by pointer, snapping within 12 canvas px.
function dropEntryPos(draft, name, x, y, scale) {
  var snapped = dropPos(draft, name, x, y, scale);
  return setEntryPos(draft, name, snapped.x, snapped.y);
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

// Compares two parsed output snapshots by connector, identity, geometry,
// power, and enablement. Ignores focus, workspace, and usable_area.
function snapshotsEquivalent(a, b) {
  if (!(a instanceof Array) || !(b instanceof Array)) {
    return false;
  }
  if (a.length !== b.length) {
    return false;
  }
  function sortByName(list) {
    return list.slice().sort(function (x, y) {
      return x.name < y.name ? -1 : (x.name > y.name ? 1 : 0);
    });
  }
  var sa = sortByName(a);
  var sb = sortByName(b);
  for (var i = 0; i < sa.length; i++) {
    var ea = sa[i];
    var eb = sb[i];
    if (ea.name !== eb.name || ea.configName !== eb.configName
      || (ea.serial || "") !== (eb.serial || "")
      || ea.width !== eb.width || ea.height !== eb.height
      || ea.x !== eb.x || ea.y !== eb.y
      || (ea.scale || 1) !== (eb.scale || 1)
      || (ea.transform || "normal") !== (eb.transform || "normal")
      || (ea.powered !== false) !== (eb.powered !== false)
      || (ea.enabled !== false) !== (eb.enabled !== false)) {
      return false;
    }
  }
  return true;
}

function isValidConnectorName(name) {
  return typeof name === "string" && /^[A-Za-z0-9._-]+$/.test(name);
}

function changedEntries(draft, baseline) {
  var baseMap = {};
  if (baseline instanceof Array) {
    for (var i = 0; i < baseline.length; i++) {
      baseMap[baseline[i].name] = baseline[i];
    }
  }
  var entries = usableEntries(draft).slice().sort(function (a, b) {
    return a.name < b.name ? -1 : (a.name > b.name ? 1 : 0);
  });
  var changed = [];
  for (var j = 0; j < entries.length; j++) {
    var e = entries[j];
    var prev = baseMap[e.name];
    if (!prev || prev.x !== e.x || prev.y !== e.y) {
      changed.push(e);
    }
  }
  return changed;
}

// Fixed-argv `wlr-randr` transaction for changed displays.
function wlrRandrArgs(entries, dryRun) {
  if (!(entries instanceof Array) || entries.length === 0) {
    return [];
  }
  var sorted = entries.slice().sort(function (a, b) {
    return a.name < b.name ? -1 : (a.name > b.name ? 1 : 0);
  });
  var args = ["wlr-randr"];
  if (dryRun) {
    args.push("--dryrun");
  }
  for (var i = 0; i < sorted.length; i++) {
    var e = sorted[i];
    if (!isValidConnectorName(e.name) || !isFinite(e.x) || !isFinite(e.y)) {
      return [];
    }
    args.push("--output", e.name, "--pos", Math.round(e.x) + "," + Math.round(e.y));
  }
  return args;
}

function sameIdentity(a, b) {
  if (a.serial && b.serial) {
    return a.serial === b.serial && a.configName === b.configName;
  }
  if (a.configName && b.configName && a.configName !== b.configName) {
    return false;
  }
  return a.name === b.name;
}

// Validates safe rollback candidates against current live outputs.
// Skips outputs that were ever absent, unplugged, externally moved, or changed.
function computeRollback(previewEntries, currentOutputs, priorPositions, everAbsentNames) {
  var currentMap = {};
  var enabledCurrent = [];
  if (currentOutputs instanceof Array) {
    for (var i = 0; i < currentOutputs.length; i++) {
      var cur = currentOutputs[i];
      currentMap[cur.name] = cur;
      if (cur.enabled !== false) {
        enabledCurrent.push(cur);
      }
    }
  }
  var entriesToRevert = [];
  var skippedNames = [];
  var candidateLayout = enabledCurrent.map(copyEntry);
  var candidateMap = {};
  for (var c = 0; c < candidateLayout.length; c++) {
    candidateMap[candidateLayout[c].name] = candidateLayout[c];
  }

  for (var p = 0; p < previewEntries.length; p++) {
    var prev = previewEntries[p];
    var prior = priorPositions ? priorPositions[prev.name] : null;
    if (!prior || (prior.x === prev.x && prior.y === prev.y)) {
      continue;
    }
    if (everAbsentNames && everAbsentNames[prev.name]) {
      skippedNames.push(prev.name);
      continue;
    }
    var live = currentMap[prev.name];
    if (!live || live.enabled === false || !sameIdentity(prev, live)
      || live.width !== prev.width || live.height !== prev.height
      || (live.scale || 1) !== (prev.scale || 1)
      || (live.transform || "normal") !== (prev.transform || "normal")
      || (live.powered !== false) !== (prev.powered !== false)
      || live.x !== prev.x || live.y !== prev.y) {
      skippedNames.push(prev.name);
      continue;
    }
    var reverted = copyEntry(live);
    reverted.x = clampPosition(prior.x);
    reverted.y = clampPosition(prior.y);
    entriesToRevert.push(reverted);
    if (candidateMap[reverted.name]) {
      candidateMap[reverted.name].x = reverted.x;
      candidateMap[reverted.name].y = reverted.y;
    }
  }

  var verdict = validate(candidateLayout);
  if (!verdict.ok) {
    return { ok: false, entriesToRevert: [], skippedNames: skippedNames, reason: verdict.reason };
  }
  return { ok: true, entriesToRevert: entriesToRevert, skippedNames: skippedNames, reason: "" };
}

function hostCardRect(screenObj, liveOutput) {
  var w = screenObj ? toFinite(screenObj.width) : 800;
  var h = screenObj ? toFinite(screenObj.height) : 600;
  var ox = 0;
  var oy = 0;
  if (liveOutput && liveOutput.usableArea) {
    var ua = liveOutput.usableArea;
    ox = ua.x - liveOutput.x;
    oy = ua.y - liveOutput.y;
    w = ua.width;
    h = ua.height;
  }
  var cardW = Math.round(w * 0.8);
  var cardH = Math.round(h * 0.8);
  return {
    x: Math.round(ox + (w - cardW) / 2),
    y: Math.round(oy + (h - cardH) / 2),
    width: cardW,
    height: cardH
  };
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
