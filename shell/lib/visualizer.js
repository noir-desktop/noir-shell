.pragma library

var BANDS = 24;
var BAR_BANDS = 6;
var GROUP_SIZE = 4;
var MAX_VALUE = 1000;
var MAX_LINE_LENGTH = 120;
var TOKEN = /^[0-9]{1,4}$/;

var DEFAULT_ENABLED = false;
var DEFAULT_BAR = true;
var DEFAULT_PANEL = true;
var DEFAULT_WIDGET = true;
var DEFAULT_INTENSITY = 100;
var MIN_INTENSITY = 50;
var MAX_INTENSITY = 200;
var INTENSITY_STEP = 10;
var VISUALIZER_COLORS = ["accent", "secondary", "foreground"];
var DEFAULT_COLOR = "accent";
var VISUALIZER_SHAPES = ["bars", "line"];
var DEFAULT_SHAPE = "bars";

function isBoolean(value) {
  return typeof value === "boolean";
}

// Accepts exactly 24 decimal integers from 0 through 1000, with at most
// one trailing semicolon. Rejects lines longer than 120 chars before
// splitting. Returns 24 normalized floats or null.
function parseFrame(line) {
  if (typeof line !== "string") {
    return null;
  }
  if (line.length > MAX_LINE_LENGTH) {
    return null;
  }
  var text = line;
  if (text.length > 0 && text.charAt(text.length - 1) === ";") {
    text = text.substring(0, text.length - 1);
  }
  var parts = text.split(";");
  if (parts.length !== BANDS) {
    return null;
  }
  var out = [];
  for (var i = 0; i < parts.length; i++) {
    var token = parts[i];
    if (!TOKEN.test(token)) {
      return null;
    }
    var value = parseInt(token, 10);
    if (!isFinite(value) || value < 0 || value > MAX_VALUE) {
      return null;
    }
    out.push(value / MAX_VALUE);
  }
  return out;
}

// Peak of each four-bin group: 24 bands become 6 bar heights.
function groupPeaks(frame) {
  if (!Array.isArray(frame) || frame.length !== BANDS) {
    return null;
  }
  var out = [];
  for (var group = 0; group < BAR_BANDS; group++) {
    var peak = 0;
    for (var i = 0; i < GROUP_SIZE; i++) {
      var value = frame[group * GROUP_SIZE + i];
      if (typeof value !== "number" || !isFinite(value)) {
        return null;
      }
      if (value > peak) {
        peak = value;
      }
    }
    out.push(peak);
  }
  return out;
}

// Applies intensity as min(1, normalized * intensity / 100).
function applyIntensity(values, intensity) {
  if (!Array.isArray(values)) {
    return null;
  }
  var gain = intensity / 100;
  var out = [];
  for (var i = 0; i < values.length; i++) {
    var scaled = values[i] * gain;
    out.push(scaled > 1 ? 1 : scaled);
  }
  return out;
}

function isValidIntensity(value) {
  return typeof value === "number" && isFinite(value) && Math.floor(value) === value
    && value >= MIN_INTENSITY && value <= MAX_INTENSITY && value % INTENSITY_STEP === 0;
}

function isValidVisualizerColor(value) {
  return typeof value === "string" && VISUALIZER_COLORS.indexOf(value) !== -1;
}

function isValidVisualizerShape(value) {
  return typeof value === "string" && VISUALIZER_SHAPES.indexOf(value) !== -1;
}

function isPlainObject(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

// Each field validates independently; invalid fields use the default.
function parseVisualizer(raw) {
  if (!isPlainObject(raw)) {
    return { enabled: DEFAULT_ENABLED, bar: DEFAULT_BAR, panel: DEFAULT_PANEL,
      widget: DEFAULT_WIDGET,
      intensity: DEFAULT_INTENSITY, color: DEFAULT_COLOR, shape: DEFAULT_SHAPE };
  }
  return {
    enabled: isBoolean(raw.enabled) ? raw.enabled : DEFAULT_ENABLED,
    bar: isBoolean(raw.bar) ? raw.bar : DEFAULT_BAR,
    panel: isBoolean(raw.panel) ? raw.panel : DEFAULT_PANEL,
    widget: isBoolean(raw.widget) ? raw.widget : DEFAULT_WIDGET,
    intensity: isValidIntensity(raw.intensity) ? raw.intensity : DEFAULT_INTENSITY,
    color: isValidVisualizerColor(raw.color) ? raw.color : DEFAULT_COLOR,
    shape: isValidVisualizerShape(raw.shape) ? raw.shape : DEFAULT_SHAPE
  };
}

// A placement may capture only while it is visible (demand token), its
// placement setting is on, motion for the surface is enabled and MPRIS
// reports playback. The master toggle gates every placement.
function placementEligible(masterEnabled, placementOn, hasDemand, motionSpeed, playing) {
  return masterEnabled === true && placementOn === true && hasDemand === true
    && typeof motionSpeed === "number" && isFinite(motionSpeed) && motionSpeed > 0
    && playing === true;
}

// A placement shows its spectrum only once a valid frame arrived for an
// eligible surface. The static media UI stays visible until then.
function surfaceVisible(eligible, hasFrame) {
  return eligible === true && hasFrame === true;
}

function framesEqual(a, b) {
  if (a === null && b === null) {
    return true;
  }
  if (!Array.isArray(a) || !Array.isArray(b) || a.length !== b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] !== b[i]) {
      return false;
    }
  }
  return true;
}
