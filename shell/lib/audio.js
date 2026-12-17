.pragma library

// Pure audio logic for PipeWire node mapping and volume steps.
// Tested without a compositor by tst_audio.qml.

var STEP_SIZE = 0.05;

function clampVolume(volume) {
  if (typeof volume !== "number" || !isFinite(volume)) {
    return 0;
  }
  return Math.min(1, Math.max(0, volume));
}

function volumePercent(volume) {
  return Math.round(clampVolume(volume) * 100);
}

function stepVolume(volume, steps) {
  var base = clampVolume(volume);
  var delta = (typeof steps === "number" && isFinite(steps)) ? steps * STEP_SIZE : 0;
  return Math.round(clampVolume(base + delta) * 100) / 100;
}

var KEY_STEP_TIMEOUT_MS = 250;

function keyState(sinkId) {
  return {sink: typeof sinkId === "string" ? sinkId : "", pending: null, at: 0};
}

function isKeyStateAlive(state, sinkId, nowMs) {
  if (!state || state.pending === null || state.pending === undefined) {
    return false;
  }
  if (state.sink !== sinkId) {
    return false;
  }
  if (typeof nowMs !== "number" || !isFinite(nowMs) || typeof state.at !== "number" || !isFinite(state.at)) {
    return false;
  }
  return (nowMs - state.at) <= KEY_STEP_TIMEOUT_MS;
}

// Volume keyboard steps: each press in a quick series builds on the last
// pending value for the same sink, so no press is lost before PipeWire
// confirms the write. A sink change, a stale batch or a direct slider
// write falls back to the reported volume.
function keyVolumeStep(state, reportedVolume, sinkId, steps, nowMs) {
  var id = typeof sinkId === "string" ? sinkId : "";
  var base;
  if (state && state.sink === id && isKeyStateAlive(state, id, nowMs)) {
    base = state.pending;
  } else {
    base = clampVolume(reportedVolume);
  }
  var next = stepVolume(base, steps);
  return {volume: next, state: {sink: id, pending: next, at: typeof nowMs === "number" && isFinite(nowMs) ? nowMs : 0}};
}

// A PipeWire volume change matching the pending value confirms the write.
function confirmKeyVolume(state, reportedVolume, sinkId) {
  if (!state || state.pending === null || state.pending === undefined) {
    return state ? state : keyState(sinkId);
  }
  if (state.sink !== sinkId) {
    return state;
  }
  if (Math.abs(clampVolume(reportedVolume) - clampVolume(state.pending)) < 0.001) {
    var next = {};
    for (var k in state) {
      next[k] = state[k];
    }
    next.pending = null;
    return next;
  }
  return state;
}

function clearKeyVolume(state) {
  if (!state) {
    return keyState("");
  }
  var next = {};
  for (var k in state) {
    next[k] = state[k];
  }
  next.pending = null;
  return next;
}

// Compute the OSD state for a mute toggle from the pre-toggle sink state so
// the indicator does not depend on asynchronous PipeWire property updates.
function muteOsd(hasSink, currentlyMuted, volume) {
  if (!hasSink) {
    return null;
  }
  if (!currentlyMuted) {
    return {kind: "muted", percent: 0};
  }
  return {kind: "volume", percent: volumePercent(volume)};
}

function iconName(volume, muted) {
  if (muted || volumePercent(volume) === 0) {
    return "volume-x";
  }
  if (clampVolume(volume) < 0.5) {
    return "volume-1";
  }
  return "volume-2";
}

function inputIconName(muted) {
  return muted ? "mic-off" : "mic";
}

function deviceLabel(node) {
  return node.description || node.nickname || node.name || "";
}

function compareByName(a, b) {
  return a.name.toLowerCase().localeCompare(b.name.toLowerCase());
}

function devices(nodes, kind) {
  if (!Array.isArray(nodes)) {
    return [];
  }
  var wantSink = kind === "sink";
  var result = [];
  for (var i = 0; i < nodes.length; i++) {
    var node = nodes[i];
    if (!node || !node.hasAudio || node.isStream) {
      continue;
    }
    if (Boolean(node.isSink) !== wantSink) {
      continue;
    }
    result.push({ id: node.id, name: deviceLabel(node) });
  }
  result.sort(compareByName);
  return result;
}

function appStreams(nodes) {
  if (!Array.isArray(nodes)) {
    return [];
  }
  var result = [];
  for (var i = 0; i < nodes.length; i++) {
    var node = nodes[i];
    if (!node || node.mediaClass !== "Stream/Output/Audio") {
      continue;
    }
    result.push({
      id: node.id,
      name: node.appName || node.description || ""
    });
  }
  result.sort(compareByName);
  return result;
}
