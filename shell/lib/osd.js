.pragma library

// OSD indicator state. Triggered only by hardware key actions; panels
// already show their own sliders. Tested without a compositor by tst_osd.
var HIDE_MS = 1500;
var KINDS = ["volume", "brightness", "muted"];
var OSD_POSITIONS = ["top", "center", "bottom"];
var DEFAULT_OSD_POSITION = "bottom";

function normalizePosition(value) {
  if (typeof value === "string" && OSD_POSITIONS.indexOf(value) !== -1) {
    return value;
  }
  return DEFAULT_OSD_POSITION;
}

function isKind(kind) {
  return KINDS.indexOf(kind) !== -1;
}

function clampPercent(value) {
  if (typeof value !== "number" || !isFinite(value)) {
    return 0;
  }
  var next = Math.round(value);
  if (next < 0) {
    next = 0;
  }
  if (next > 100) {
    next = 100;
  }
  return next;
}

function showState(kind, percent, nowMs) {
  if (!isKind(kind)) {
    return null;
  }
  var at = (typeof nowMs === "number" && isFinite(nowMs)) ? nowMs : 0;
  return {kind: kind, percent: clampPercent(percent), hideAt: at + HIDE_MS};
}

function shouldHide(state, nowMs) {
  if (!state || typeof state.hideAt !== "number" || !isFinite(state.hideAt)) {
    return false;
  }
  if (typeof nowMs !== "number" || !isFinite(nowMs)) {
    return false;
  }
  return nowMs >= state.hideAt;
}

function soundShouldPlay(kind, busy) {
  return kind === "volume" && busy !== true;
}
