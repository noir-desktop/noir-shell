.pragma library

// Pure workspace parsing and helpers for `umbriel subscribe workspaces`.
// All parsers return null on malformed input, never a throw.
// Tested without a compositor by tst_workspaces.qml.

var OUTPUT_NAME = /^[A-Za-z0-9._:-]+(?![\s\S])/;

function isValidIndex(value) {
  return Number.isInteger(value) && value >= 1 && value <= 64;
}

function isValidOutput(value) {
  return typeof value === "string" && OUTPUT_NAME.test(value);
}

function parseSnapshot(line) {
  if (typeof line !== "string" || line === "") {
    return null;
  }
  var parsed;
  try {
    parsed = JSON.parse(line);
  } catch (error) {
    return null;
  }
  if (parsed === null || typeof parsed !== "object" || Array.isArray(parsed)) {
    return null;
  }
  if (parsed.event !== "workspaces" || !Array.isArray(parsed.data)) {
    return null;
  }
  var result = [];
  for (var i = 0; i < parsed.data.length; i++) {
    var entry = parsed.data[i];
    if (entry === null || typeof entry !== "object" || Array.isArray(entry)) {
      continue;
    }
    if (typeof entry.id !== "string" || entry.id === "") {
      continue;
    }
    if (!isValidIndex(entry.index)) {
      continue;
    }
    if (typeof entry.output !== "string" || entry.output === "") {
      continue;
    }
    if (typeof entry.active !== "boolean") {
      continue;
    }
    var name = typeof entry.name === "string" ? entry.name : "";
    var named = typeof entry.named === "boolean" ? entry.named : false;
    var occupied = typeof entry.occupied === "boolean" ? entry.occupied : false;
    var urgent = typeof entry.urgent === "boolean" ? entry.urgent : false;
    var windowCount = (Number.isInteger(entry.window_count) && entry.window_count >= 0)
      ? entry.window_count : 0;
    result.push({
      id: entry.id,
      index: entry.index,
      name: name,
      named: named,
      output: entry.output,
      active: entry.active,
      occupied: occupied,
      urgent: urgent,
      windowCount: windowCount
    });
  }
  return result;
}

function forOutput(list, output) {
  if (!Array.isArray(list) || typeof output !== "string" || output === "") {
    return [];
  }
  var result = [];
  for (var i = 0; i < list.length; i++) {
    if (list[i] && list[i].output === output) {
      result.push(list[i]);
    }
  }
  result.sort(function (a, b) { return a.index - b.index; });
  return result;
}

function markState(ws) {
  return ws && ws.active ? "active" : "inactive";
}

function accessibleName(ws) {
  if (ws && ws.named && typeof ws.name === "string" && ws.name !== "") {
    return "Workspace " + ws.name;
  }
  return "Workspace " + (ws ? ws.index : "");
}

function accessibleDescription(ws) {
  if (ws && ws.active) {
    return "Active";
  }
  var count = ws && Number.isInteger(ws.windowCount) ? ws.windowCount : 0;
  if (count <= 0) {
    return "Empty";
  }
  if (count === 1) {
    return "1 window";
  }
  return count + " windows";
}

function switchArgs(output, index) {
  if (!isValidIndex(index) || !isValidOutput(output)) {
    return null;
  }
  return ["umbriel", "msg", "workspace-switch", "--index", String(index), "--output", output];
}

function stepTargetIndex(entries, delta) {
  if (!Array.isArray(entries) || entries.length < 2 || !Number.isInteger(delta) || delta === 0) {
    return null;
  }
  var activePos = -1;
  for (var i = 0; i < entries.length; i++) {
    if (entries[i] && entries[i].active === true) {
      activePos = i;
      break;
    }
  }
  if (activePos === -1) {
    return null;
  }
  var targetPos = Math.max(0, Math.min(entries.length - 1, activePos + delta));
  if (targetPos === activePos) {
    return null;
  }
  var target = entries[targetPos];
  return target && isValidIndex(target.index) ? target.index : null;
}
