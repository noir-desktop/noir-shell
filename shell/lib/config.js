.pragma library

// Pure parsing and validation for bar.height.
// Kept free of QML and compositor dependencies so qmltestrunner can test it.
var DEFAULT_HEIGHT = 34;
var MIN_HEIGHT = 16;
var MAX_HEIGHT = 120;

function isPlainObject(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

function parseConfig(text) {
  var parsed;
  try {
    parsed = JSON.parse(text);
  } catch (e) {
    return { height: DEFAULT_HEIGHT, valid: false };
  }
  if (!isPlainObject(parsed)) {
    return { height: DEFAULT_HEIGHT, valid: false };
  }
  if (parsed.bar === undefined) {
    return { height: DEFAULT_HEIGHT, valid: true };
  }
  if (!isPlainObject(parsed.bar)) {
    return { height: DEFAULT_HEIGHT, valid: false };
  }
  var height = parsed.bar.height;
  if (height === undefined) {
    return { height: DEFAULT_HEIGHT, valid: true };
  }
  if (typeof height !== "number" || !Number.isInteger(height)) {
    return { height: DEFAULT_HEIGHT, valid: false };
  }
  if (height < MIN_HEIGHT || height > MAX_HEIGHT) {
    return { height: DEFAULT_HEIGHT, valid: false };
  }
  return { height: height, valid: true };
}

function parseHeight(text) {
  return parseConfig(text).height;
}
