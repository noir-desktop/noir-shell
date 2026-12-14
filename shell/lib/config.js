.pragma library
.import "session.js" as SessionLogic

var DEFAULT_HEIGHT = 34;
var MIN_HEIGHT = 16;
var MAX_HEIGHT = 120;
var DEFAULT_THEME = "noir";
var THEME_NAME = /^[a-z0-9][a-z0-9_-]{0,63}(?![\s\S])/;
var MOTION_SURFACES = ["bar", "panel", "popover", "notification", "osd"];
var DEFAULT_MOTION_SPEED = 1;
var DEFAULT_BLUR = true;
var DEFAULT_LAUNCHER_COMMAND = ["noir-launcher-toggle"];
var DEFAULT_AUDIO_SETTINGS_COMMAND = ["pavucontrol"];
var DEFAULT_BLUETOOTH_SETTINGS_COMMAND = ["blueman-manager"];
var DEFAULT_WIFI_SETTINGS_COMMAND = ["nm-connection-editor"];
var DEFAULT_AI_USAGE_POLL_MINUTES = 5;
var MIN_AI_USAGE_POLL_MINUTES = 2;
var MAX_AI_USAGE_POLL_MINUTES = 60;
var AI_PROVIDERS = ["claude", "codex", "agy", "muse"];
var DEFAULT_CLAUDE_USER_AGENT = "claude-cli/2.1.281 (external, cli)";
var MAX_USER_AGENT_LENGTH = 200;

function isCommand(value) {
  if (!Array.isArray(value) || value.length === 0) {
    return false;
  }
  for (var i = 0; i < value.length; i++) {
    if (typeof value[i] !== "string" || value[i] === "") {
      return false;
    }
  }
  return true;
}

function defaultMotion() {
  var surfaces = {};
  for (var i = 0; i < MOTION_SURFACES.length; i++) {
    surfaces[MOTION_SURFACES[i]] = DEFAULT_MOTION_SPEED;
  }
  return { reduce: false, speed: DEFAULT_MOTION_SPEED, surfaces: surfaces };
}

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

function isBoolean(value) {
  return typeof value === "boolean";
}

function isPollMinutes(value) {
  return Number.isInteger(value) && value >= MIN_AI_USAGE_POLL_MINUTES && value <= MAX_AI_USAGE_POLL_MINUTES;
}

function isUserAgent(value) {
  if (typeof value !== "string" || value === "" || value.length > MAX_USER_AGENT_LENGTH) {
    return false;
  }
  if (value.indexOf('"') !== -1 || value.indexOf("\\") !== -1) {
    return false;
  }
  for (var i = 0; i < value.length; i++) {
    var code = value.charCodeAt(i);
    if (code < 32 || code > 126) {
      return false;
    }
  }
  return true;
}

function isMotionSpeed(value) {
  return typeof value === "number" && isFinite(value) && value >= 0 && value <= 3;
}

function parseMotion(raw) {
  if (raw === undefined) {
    return { value: defaultMotion(), valid: true };
  }
  if (!isPlainObject(raw)) {
    return { value: defaultMotion(), valid: false };
  }
  var reduce = validated(raw.reduce, false, isBoolean);
  var speed = validated(raw.speed, DEFAULT_MOTION_SPEED, isMotionSpeed);
  var surfacesRaw = raw.surfaces;
  var surfacesValid = surfacesRaw === undefined || isPlainObject(surfacesRaw);
  var surfaces = {};
  var surfacesOk = surfacesValid;
  for (var i = 0; i < MOTION_SURFACES.length; i++) {
    var name = MOTION_SURFACES[i];
    var entry = validated(surfacesValid ? (surfacesRaw || {})[name] : undefined, DEFAULT_MOTION_SPEED, isMotionSpeed);
    surfaces[name] = entry.value;
    surfacesOk = surfacesOk && entry.valid;
  }
  // Unknown surface names are ignored without marking the config invalid.
  return {
    value: { reduce: reduce.value, speed: speed.value, surfaces: surfaces },
    valid: reduce.valid && speed.valid && surfacesOk
  };
}

function defaultSettings(valid, themeValid) {
  return {
    height: DEFAULT_HEIGHT,
    theme: DEFAULT_THEME,
    motion: defaultMotion(),
    blur: DEFAULT_BLUR,
    metrics: true,
    launcherCommand: DEFAULT_LAUNCHER_COMMAND.slice(),
    audioSettingsCommand: DEFAULT_AUDIO_SETTINGS_COMMAND.slice(),
    bluetoothSettingsCommand: DEFAULT_BLUETOOTH_SETTINGS_COMMAND.slice(),
    wifiSettingsCommand: DEFAULT_WIFI_SETTINGS_COMMAND.slice(),
    sessionCommands: SessionLogic.defaultCommands(),
    aiUsageShowCodex: true,
    aiUsageShowAgy: true,
    aiUsageShowMuse: true,
    aiUsageBarProvider: "claude",
    aiUsagePollMinutes: DEFAULT_AI_USAGE_POLL_MINUTES,
    aiUsageClaudeUserAgent: DEFAULT_CLAUDE_USER_AGENT,
    valid: valid,
    themeValid: themeValid
  };
}

function parseConfig(text) {
  let parsed;
  try {
    parsed = JSON.parse(text);
  } catch (error) {
    const missing = text === undefined || text === null || text === "";
    return defaultSettings(false, missing);
  }
  if (!isPlainObject(parsed)) {
    return defaultSettings(false, false);
  }

  const barValid = parsed.bar === undefined || isPlainObject(parsed.bar);
  const height = validated(barValid ? parsed.bar?.height : undefined, DEFAULT_HEIGHT, isBarHeight);
  const theme = validated(parsed.theme, DEFAULT_THEME, isThemeName);
  const motion = parseMotion(parsed.motion);
  const blur = validated(barValid ? parsed.bar?.blur : undefined, DEFAULT_BLUR, isBoolean);
  const metrics = validated(barValid ? parsed.bar?.metrics : undefined, true, isBoolean);
  const launcherValid = parsed.launcher === undefined || isPlainObject(parsed.launcher);
  const launcherCommand = validated(launcherValid ? parsed.launcher?.command : undefined, DEFAULT_LAUNCHER_COMMAND.slice(), isCommand);
  const audioValid = parsed.audio === undefined || isPlainObject(parsed.audio);
  const audioSettingsCommand = validated(audioValid ? parsed.audio?.settings_command : undefined, DEFAULT_AUDIO_SETTINGS_COMMAND.slice(), isCommand);
  const bluetoothValid = parsed.bluetooth === undefined || isPlainObject(parsed.bluetooth);
  const bluetoothSettingsCommand = validated(bluetoothValid ? parsed.bluetooth?.settings_command : undefined, DEFAULT_BLUETOOTH_SETTINGS_COMMAND.slice(), isCommand);
  const wifiValid = parsed.wifi === undefined || isPlainObject(parsed.wifi);
  const wifiSettingsCommand = validated(wifiValid ? parsed.wifi?.settings_command : undefined, DEFAULT_WIFI_SETTINGS_COMMAND.slice(), isCommand);
  const sessionResult = SessionLogic.parseSessionCommands(parsed.session);
  const aiUsageValid = parsed.ai_usage === undefined || isPlainObject(parsed.ai_usage);
  const aiUsage = aiUsageValid ? parsed.ai_usage : undefined;
  const showCodex = validated(aiUsage?.show_codex, true, isBoolean);
  const showAgy = validated(aiUsage?.show_agy, true, isBoolean);
  const showMuse = validated(aiUsage?.show_muse, true, isBoolean);
  const barProvider = validated(aiUsage?.bar_provider, "claude", value => AI_PROVIDERS.includes(value));
  const pollMinutes = validated(aiUsageValid ? parsed.ai_usage?.poll_minutes : undefined, DEFAULT_AI_USAGE_POLL_MINUTES, isPollMinutes);
  const claudeUserAgent = validated(aiUsageValid ? parsed.ai_usage?.claude_user_agent : undefined, DEFAULT_CLAUDE_USER_AGENT, isUserAgent);
  return {
    height: height.value,
    theme: theme.value,
    motion: motion.value,
    blur: blur.value,
    metrics: metrics.value,
    launcherCommand: launcherCommand.value,
    audioSettingsCommand: audioSettingsCommand.value,
    bluetoothSettingsCommand: bluetoothSettingsCommand.value,
    wifiSettingsCommand: wifiSettingsCommand.value,
    sessionCommands: sessionResult.value,
    aiUsageShowCodex: showCodex.value,
    aiUsageShowAgy: showAgy.value,
    aiUsageShowMuse: showMuse.value,
    aiUsageBarProvider: barProvider.value,
    aiUsagePollMinutes: pollMinutes.value,
    aiUsageClaudeUserAgent: claudeUserAgent.value,
    valid: barValid && height.valid && theme.valid && motion.valid && blur.valid && metrics.valid && launcherValid && launcherCommand.valid && audioValid && audioSettingsCommand.valid && bluetoothValid && bluetoothSettingsCommand.valid && wifiValid && wifiSettingsCommand.valid && sessionResult.valid && aiUsageValid && showCodex.valid && showAgy.valid && showMuse.valid && barProvider.valid && pollMinutes.valid && claudeUserAgent.valid,
    themeValid: theme.valid
  };
}

function parseHeight(text) {
  return parseConfig(text).height;
}
