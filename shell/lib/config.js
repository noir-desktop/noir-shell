.pragma library

// Pure parsing and validation for bar.height.
// Kept free of QML and compositor dependencies so qmltestrunner can test it.
var DEFAULT_HEIGHT = 34;
var MIN_HEIGHT = 16;
var MAX_HEIGHT = 120;

function parseHeight(text) {
  var parsed;
  try {
    parsed = JSON.parse(text);
  } catch (e) {
    return DEFAULT_HEIGHT;
  }
  if (parsed === null || typeof parsed !== "object" || Array.isArray(parsed)) {
    return DEFAULT_HEIGHT;
  }
  if (!parsed.bar || typeof parsed.bar !== "object" || Array.isArray(parsed.bar)) {
    return DEFAULT_HEIGHT;
  }
  var height = parsed.bar.height;
  if (typeof height !== "number" || !Number.isInteger(height)) {
    return DEFAULT_HEIGHT;
  }
  if (height < MIN_HEIGHT || height > MAX_HEIGHT) {
    return DEFAULT_HEIGHT;
  }
  return height;
}
