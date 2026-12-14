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
