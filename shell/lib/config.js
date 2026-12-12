.pragma library

var DEFAULT_HEIGHT = 34;
var MIN_HEIGHT = 16;
var MAX_HEIGHT = 120;
var DEFAULT_THEME = "noir";
var THEME_NAME = /^[a-z0-9][a-z0-9_-]{0,63}(?![\s\S])/;

function isPlainObject(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

function validated(value, fallback, accepts) {
  if (value === undefined) {
    return { value: fallback, valid: true };
  }
  if (accepts(value)) {
    return { value: value, valid: true };
  }
  return { value: fallback, valid: false };
}

function isBarHeight(value) {
  return Number.isInteger(value) && value >= MIN_HEIGHT && value <= MAX_HEIGHT;
}

function isThemeName(value) {
  return typeof value === "string" && THEME_NAME.test(value);
}

function parseConfig(text) {
  let parsed;
  try {
    parsed = JSON.parse(text);
  } catch (error) {
    const missing = text === undefined || text === null || text === "";
    return { height: DEFAULT_HEIGHT, theme: DEFAULT_THEME, valid: false, themeValid: missing };
  }
  if (!isPlainObject(parsed)) {
    return { height: DEFAULT_HEIGHT, theme: DEFAULT_THEME, valid: false, themeValid: false };
  }

  const barValid = parsed.bar === undefined || isPlainObject(parsed.bar);
  const height = validated(barValid ? parsed.bar?.height : undefined, DEFAULT_HEIGHT, isBarHeight);
  const theme = validated(parsed.theme, DEFAULT_THEME, isThemeName);
  return {
    height: height.value,
    theme: theme.value,
    valid: barValid && height.valid && theme.valid,
    themeValid: theme.valid
  };
}

function parseHeight(text) {
  return parseConfig(text).height;
}
