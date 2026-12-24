.pragma library
.import "baredges.js" as BarEdgesLogic
.import "barlayout.js" as BarLayout
.import "plugins.js" as PluginsLogic
.import "wallpaper.js" as WallpaperLogic
.import "widgetlimits.js" as WidgetLimits
.import "widgets.js" as WidgetsLogic
.import "session.js" as SessionLogic
.import "updates.js" as UpdatesLogic
.import "visualizer.js" as VisualizerLogic
.import "keybind.js" as KeybindLogic
.import "blur.js" as BlurLogic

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
var DEFAULT_VPN_SETTINGS_COMMAND = ["nm-connection-editor"];
var DEFAULT_WEATHER_UNITS = "metric";
var DEFAULT_WEATHER_REFRESH_MINUTES = 30;
var MIN_WEATHER_REFRESH_MINUTES = 10;
var MAX_WEATHER_REFRESH_MINUTES = 180;
var MAX_LOCATION_NAME_LENGTH = 64;
var DEFAULT_NIGHT_LIGHT_TEMPERATURE = 4000;
var DEFAULT_NIGHT_LIGHT_SUNRISE = "06:30";
var DEFAULT_NIGHT_LIGHT_SUNSET = "18:30";
var DEFAULT_NOTIFICATION_TIMEOUT = 5;
var MIN_NOTIFICATION_TIMEOUT = 1;
var MAX_NOTIFICATION_TIMEOUT = 120;
var MAX_TRAY_PINNED = 64;
var MAX_TRAY_PINNED_LENGTH = 128;
var MIN_UPDATES_INTERVAL_MINUTES = 5;
var MAX_UPDATES_INTERVAL_MINUTES = 1440;
var DEFAULT_UPDATES_INTERVAL_MINUTES = 30;
var DEFAULT_AUR_HELPER = "paru";
var DEFAULT_SCREENSHOT_DIRECTORY = "~/Pictures/Screenshots";
var DEFAULT_SCREENSHOT_FORMAT = "png";
var SCREENSHOT_FORMATS = ["png", "jpg", "webp"];
var DEFAULT_FRAME_STYLE = "edge";
var FRAME_STYLES = ["edge", "floating"];
var DEFAULT_FRAME_RADIUS = 26;
var MAX_FRAME_RADIUS = 40;
var DEFAULT_FRAME_BORDER = 8;
var MAX_FRAME_BORDER = 24;
var DEFAULT_BAR_LAYOUT = "single";
var BAR_LAYOUTS = ["single", "four"];
var DEFAULT_POWER_LOCK_ON_IDLE = false;
var DEFAULT_POWER_LOCK_AFTER_MINUTES = 15;
var DEFAULT_POWER_HIBERNATE_ON_IDLE = false;
var DEFAULT_POWER_HIBERNATE_AFTER_MINUTES = 30;
var MIN_BATTERY_LOW_WARNING = 5;
var MAX_BATTERY_LOW_WARNING = 50;
var DEFAULT_BATTERY_LOW_WARNING = 15;
var DEFAULT_BATTERY_DEFAULT_PROFILE = "balanced";
var MIN_POWER_MINUTES = 1;
var MAX_POWER_MINUTES = 1440;

function isScreenshotFormat(value) {
  return typeof value === "string" && SCREENSHOT_FORMATS.indexOf(value) !== -1;
}

function isFrameStyle(value) {
  return typeof value === "string" && FRAME_STYLES.indexOf(value) !== -1;
}

function isFrameRadius(value) {
  return Number.isInteger(value) && value >= 0 && value <= MAX_FRAME_RADIUS;
}

function isFrameBorder(value) {
  return Number.isInteger(value) && value >= 0 && value <= MAX_FRAME_BORDER;
}

function isBarLayout(value) {
  return typeof value === "string" && BAR_LAYOUTS.indexOf(value) !== -1;
}

var SIDEBAR_EDGES = ["right", "left"];

function isSidebarEdge(value) {
  return typeof value === "string" && SIDEBAR_EDGES.indexOf(value) !== -1;
}

var SETTINGS_PRESENTATIONS = ["panel", "window"];
var DEFAULT_SETTINGS_PRESENTATION = "panel";

function isPresentation(value) {
  return typeof value === "string" && SETTINGS_PRESENTATIONS.indexOf(value) !== -1;
}

function isDockOrder(value) {
  return Number.isInteger(value) && value >= 0 && value <= 999;
}

var OSD_POSITIONS = ["top", "center", "bottom"];
var DEFAULT_OSD_POSITION = "bottom";

function isOsdPosition(value) {
  return typeof value === "string" && OSD_POSITIONS.indexOf(value) !== -1;
}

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
  return { reduce: false, speed: DEFAULT_MOTION_SPEED, surfaces: surfaces, animators: true };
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

function isLayoutCoordinate(value) {
  return Number.isInteger(value) && value >= 0 && value <= 20000;
}

function isLayoutMonitor(value) {
  return typeof value === "string" && value.length <= 64;
}

function isLatitude(value) {
  return typeof value === "number" && isFinite(value) && value >= -90 && value <= 90;
}

function isLongitude(value) {
  return typeof value === "number" && isFinite(value) && value >= -180 && value <= 180;
}

function isLocationName(value) {
  return typeof value === "string" && value.length >= 1 && value.length <= MAX_LOCATION_NAME_LENGTH;
}

function isWeatherUnits(value) {
  return value === "metric" || value === "imperial";
}

function isWeatherRefreshMinutes(value) {
  return Number.isInteger(value) && value >= MIN_WEATHER_REFRESH_MINUTES && value <= MAX_WEATHER_REFRESH_MINUTES;
}

function isNightLightTemperature(value) {
  return Number.isInteger(value) && value >= 1000 && value <= 6500;
}

function isNotificationTimeout(value) {
  return Number.isInteger(value) && value >= MIN_NOTIFICATION_TIMEOUT && value <= MAX_NOTIFICATION_TIMEOUT;
}

function isUpdatesIntervalMinutes(value) {
  return Number.isInteger(value) && value >= MIN_UPDATES_INTERVAL_MINUTES && value <= MAX_UPDATES_INTERVAL_MINUTES;
}

function isUpdatesUpdateCommand(value) {
  return value === null || UpdatesLogic.validUpdateCommand(value);
}

function isTrayPinned(value) {
  if (!Array.isArray(value) || value.length > MAX_TRAY_PINNED) {
    return false;
  }
  for (var i = 0; i < value.length; i++) {
    if (typeof value[i] !== "string" || value[i] === "" || value[i].length > MAX_TRAY_PINNED_LENGTH) {
      return false;
    }
  }
  return true;
}

function isClockTime(value) {
  if (typeof value !== "string" || value.length !== 5 || value.charAt(2) !== ":") {
    return false;
  }
  var h = parseInt(value.substring(0, 2), 10);
  var m = parseInt(value.substring(3, 5), 10);
  if (!Number.isInteger(h) || !Number.isInteger(m)) {
    return false;
  }
  if (value.substring(0, 2) !== (h < 10 ? "0" + h : "" + h)) {
    return false;
  }
  if (value.substring(3, 5) !== (m < 10 ? "0" + m : "" + m)) {
    return false;
  }
  return h >= 0 && h <= 23 && m >= 0 && m <= 59;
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
  var animators = validated(raw.animators, true, isBoolean);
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
    value: { reduce: reduce.value, speed: speed.value, surfaces: surfaces, animators: animators.value },
    valid: reduce.valid && speed.valid && animators.valid && surfacesOk
  };
}

function isSafeWallpaperString(value) {
  if (typeof value !== "string") {
    return false;
  }
  for (var i = 0; i < value.length; i++) {
    var code = value.charCodeAt(i);
    if (code < 32 || code === 127) {
      return false;
    }
  }
  var parts = value.split("/");
  for (var j = 0; j < parts.length; j++) {
    if (parts[j] === "..") {
      return false;
    }
  }
  return true;
}

function isWallpaperDirectory(value) {
  return isSafeWallpaperString(value) && value.trim() !== "";
}

function isWallpaperCurrent(value) {
  return isSafeWallpaperString(value) && value.indexOf("/") === -1;
}

function isWallpaperInterval(value) {
  return typeof value === "number" && Number.isInteger(value) && value >= 1 && value <= 1440;
}

var WALLPAPER_FITS = ["fill", "fit", "center", "tile"];
var DEFAULT_WALLPAPER_FIT = "fill";
var WALLPAPER_ENGINES = ["daemon", "qt"];
var DEFAULT_WALLPAPER_ENGINE = "daemon";

function isWallpaperEngine(value) {
  return typeof value === "string" && WALLPAPER_ENGINES.indexOf(value) !== -1;
}

function isWallpaperFit(value) {
  return typeof value === "string" && WALLPAPER_FITS.indexOf(value) !== -1;
}

var MAX_PROFILE_NAME_LENGTH = 64;
var MAX_PROFILE_AVATAR_LENGTH = 4096;
var PROFILE_AVATAR_EXTENSIONS = [".png", ".jpg", ".jpeg", ".webp"];

function isProfileName(value) {
  if (typeof value !== "string") {
    return false;
  }
  var clean = value.trim();
  if (clean.length > MAX_PROFILE_NAME_LENGTH) {
    return false;
  }
  for (var i = 0; i < clean.length; i++) {
    var code = clean.charCodeAt(i);
    if (code < 32 || code === 127) {
      return false;
    }
  }
  return true;
}

function isProfileAvatar(value) {
  if (typeof value !== "string") {
    return false;
  }
  if (value === "") {
    return true;
  }
  if (value.length > MAX_PROFILE_AVATAR_LENGTH) {
    return false;
  }
  if (WallpaperLogic.hasUnsafeSegment(value)) {
    return false;
  }
  if (value.charAt(0) !== "/" && value.indexOf("~/") !== 0) {
    return false;
  }
  var lower = value.toLowerCase();
  for (var j = 0; j < PROFILE_AVATAR_EXTENSIONS.length; j++) {
    var ext = PROFILE_AVATAR_EXTENSIONS[j];
    if (lower.length > ext.length && lower.slice(-ext.length) === ext) {
      return true;
    }
  }
  return false;
}

function isBarMonitor(value) {
  if (typeof value !== "string" || value.length > 64) {
    return false;
  }
  for (var i = 0; i < value.length; i++) {
    var code = value.charCodeAt(i);
    if (code < 32 || code === 127) {
      return false;
    }
  }
  return true;
}

function isBarOpacity(value) {
  return typeof value === "number" && isFinite(value) && value >= 0.1 && value <= 1;
}

function isPowerMinutes(value) {
  return Number.isInteger(value) && value >= MIN_POWER_MINUTES && value <= MAX_POWER_MINUTES;
}

function isBatteryLowWarning(value) {
  return Number.isInteger(value) && value >= MIN_BATTERY_LOW_WARNING && value <= MAX_BATTERY_LOW_WARNING;
}

function isBatteryDefaultProfile(value) {
  return value === "saver" || value === "balanced" || value === "performance";
}

var DISK_MODES = ["percent", "used", "free"];
var MAX_DISK_MOUNT_LENGTH = 256;

function isDiskMount(value) {
  return typeof value === "string" && value.length > 0 && value.length <= MAX_DISK_MOUNT_LENGTH
    && value.charAt(0) === "/" && value.indexOf("\n") === -1 && value.indexOf("\0") === -1;
}

function isDiskMode(value) {
  return typeof value === "string" && DISK_MODES.indexOf(value) !== -1;
}

function parseWidgetSettings(raw) {
  const settings = {};
  let valid = raw === undefined || isPlainObject(raw);
  const source = valid && raw ? raw : {};
  for (const card of Object.keys(WidgetLimits.DISPLAY_DEFAULTS)) {
    const defaults = WidgetLimits.DISPLAY_DEFAULTS[card];
    const fields = source[card];
    const cardValid = fields === undefined || isPlainObject(fields);
    valid = valid && cardValid;
    settings[card] = {};
    for (const key of Object.keys(defaults)) {
      const entry = validated(cardValid && fields ? fields[key] : undefined,
        defaults[key], value => WidgetLimits.isDisplaySetting(card, key, value));
      settings[card][key] = entry.value;
      valid = valid && entry.valid;
    }
  }
  return { value: settings, valid: valid };
}

function isBarClockFormat(value) {
  return value === "auto" || value === "12h" || value === "24h";
}

function isBarClockCustomFormat(value) {
  return typeof value === "string" && value.length <= 48;
}

// One helper for the new bar visibility keys so parseConfig and
// defaultSettings cannot list them twice with different defaults.
function defaultBarVisibility(singleEdge) {
  return {
    barEdges: BarEdgesLogic.defaultEdges(singleEdge),
    barMonitors: [],
    barHideOnFullscreen: true,
    barItems: BarLayout.normalizeBarItems(undefined, {
      layout: DEFAULT_BAR_LAYOUT,
      singleEdge: singleEdge,
      single: undefined,
      four: undefined
    })
  };
}

function defaultSettings(valid, themeValid) {
  const visibility = defaultBarVisibility("bottom");
  return {
    height: DEFAULT_HEIGHT,
    heightExplicit: false,
    barLayout: DEFAULT_BAR_LAYOUT,
    barMonitor: "",
    barOpacity: 1,
    barItemsSingle: BarLayout.defaultSingleLayout(),
    barItemsFour: BarLayout.defaultFourLayout(),
    barEdges: visibility.barEdges,
    barMonitors: visibility.barMonitors,
    barHideOnFullscreen: visibility.barHideOnFullscreen,
    barItems: visibility.barItems,
    barHiddenItems: [],
    barClockFormat: "auto",
    barClockShowDate: true,
    barClockShowSeconds: false,
    barClockCustomFormat: "",
    frameStyle: DEFAULT_FRAME_STYLE,
    frameRadius: DEFAULT_FRAME_RADIUS,
    frameBorder: DEFAULT_FRAME_BORDER,
    theme: DEFAULT_THEME,
    motion: defaultMotion(),
    blur: DEFAULT_BLUR,
    blurBackend: BlurLogic.DEFAULT_BLUR_BACKEND,
    metrics: true,
    media: true,
    weather: true,
    workspaces: true,
    launcherCommand: DEFAULT_LAUNCHER_COMMAND.slice(),
    launcherKeybind: "",
    audioSettingsCommand: DEFAULT_AUDIO_SETTINGS_COMMAND.slice(),
    bluetoothSettingsCommand: DEFAULT_BLUETOOTH_SETTINGS_COMMAND.slice(),
    wifiSettingsCommand: DEFAULT_WIFI_SETTINGS_COMMAND.slice(),
    vpnSettingsCommand: DEFAULT_VPN_SETTINGS_COMMAND.slice(),
    sessionCommands: SessionLogic.defaultCommands(),
    weatherLocation: null,
    weatherUnits: DEFAULT_WEATHER_UNITS,
    weatherRefreshMinutes: DEFAULT_WEATHER_REFRESH_MINUTES,
    nightLightTemperature: DEFAULT_NIGHT_LIGHT_TEMPERATURE,
    nightLightSunrise: DEFAULT_NIGHT_LIGHT_SUNRISE,
    nightLightSunset: DEFAULT_NIGHT_LIGHT_SUNSET,
    notificationDefaultTimeout: DEFAULT_NOTIFICATION_TIMEOUT,
    updatesEnabled: true,
    updatesIntervalMinutes: DEFAULT_UPDATES_INTERVAL_MINUTES,
    updatesAurHelper: DEFAULT_AUR_HELPER,
    updatesFlatpak: true,
    updatesShowZero: false,
    updatesUpdateCommand: null,
    updatesNews: true,
    tray: true,
    trayPinned: [],
    trayHideRest: true,
    wallpaperDirectory: "~/Pictures/wallpapers",
    wallpaperCurrent: "",
    wallpaperAutoChange: false,
    wallpaperIntervalMinutes: 30,
    wallpaperFit: DEFAULT_WALLPAPER_FIT,
    wallpaperEngine: DEFAULT_WALLPAPER_ENGINE,
    wallpaperKeybind: "",
    settingsPresentation: DEFAULT_SETTINGS_PRESENTATION,
    profileName: "",
    profileAvatar: "",
    screenshotSaveToDisk: true,
    screenshotDirectory: DEFAULT_SCREENSHOT_DIRECTORY,
    screenshotFormat: DEFAULT_SCREENSHOT_FORMAT,
    powerLockOnIdle: DEFAULT_POWER_LOCK_ON_IDLE,
    powerLockAfterMinutes: DEFAULT_POWER_LOCK_AFTER_MINUTES,
    powerHibernateOnIdle: DEFAULT_POWER_HIBERNATE_ON_IDLE,
    powerHibernateAfterMinutes: DEFAULT_POWER_HIBERNATE_AFTER_MINUTES,
    batteryLowWarning: DEFAULT_BATTERY_LOW_WARNING,
    batteryDefaultProfile: DEFAULT_BATTERY_DEFAULT_PROFILE,
    systemDiskMount: "/",
    systemDiskMode: "percent",
    systemCardsCpu: true,
    systemCardsMemory: true,
    systemCardsNetwork: true,
    systemCardsDisk: true,
    widgetsEnabled: true,
    widgetClock: true,
    widgetWeather: true,
    widgetSystem: true,
    widgetCalendar: false,
    widgetMusic: false,
    widgetSettings: parseWidgetSettings(undefined).value,
    widgetSidebarEdge: "right",
    widgetSidebarKeybind: "",
    widgetsPlugins: [],
    visualizerEnabled: false,
    visualizerBar: true,
    visualizerPanel: true,
    visualizerWidget: true,
    visualizerIntensity: 100,
    visualizerColor: "accent",
    visualizerShape: "bars",
    osdPosition: DEFAULT_OSD_POSITION,
    pluginsEnabled: {},
    valid: valid,
    themeValid: themeValid
  };
}

// Bar visibility (edges, monitors, hide-on-fullscreen and the per-edge
// items) with the legacy migration. A key that is present and valid wins;
// an absent key falls back to the legacy value, then to the default. An
// invalid new key returns its default and marks the result invalid while
// the other keys keep their own values.
// Lifecycle: docs/noir-shell/MIGRATION.md — bar.layout, bar.monitor and
// bar.items.single/four are read-only since the visibility plan; the second
// stable release rejects them in the validator.
function parseBarVisibility(bar, layout, singleEdge, frameStyle) {
  const section = bar && typeof bar === "object" ? bar : undefined;
  const anchor = BarLayout.EDGES.indexOf(singleEdge) !== -1 ? singleEdge : "bottom";
  const legacyFallback = frameStyle === "floating"
    ? BarEdgesLogic.defaultEdges(anchor)
    : BarEdgesLogic.legacyEdges(layout, anchor);
  const edges = BarEdgesLogic.normalizeEdges(section ? section.edges : undefined, legacyFallback);
  let monitors;
  if (!section || section.monitors === undefined) {
    const legacy = validated(section ? section.monitor : undefined, "", isBarMonitor);
    monitors = { value: legacy.value === "" ? [] : [legacy.value], valid: legacy.valid };
  } else {
    monitors = BarEdgesLogic.normalizeMonitors(section.monitors);
  }
  const hide = validated(section ? section.hide_on_fullscreen : undefined, true, isBoolean);
  const itemsRaw = section ? section.items : undefined;
  const itemsShapeValid = itemsRaw === undefined || isPlainObject(itemsRaw);
  let singleValid = true;
  let fourValid = true;
  let edgeShapesValid = true;
  if (itemsShapeValid && itemsRaw) {
    if (itemsRaw.single !== undefined && !isPlainObject(itemsRaw.single)) {
      singleValid = false;
    }
    if (itemsRaw.four !== undefined && !isPlainObject(itemsRaw.four)) {
      fourValid = false;
    }
    for (let e = 0; e < BarLayout.EDGES.length; e++) {
      const edgeRaw = itemsRaw[BarLayout.EDGES[e]];
      if (edgeRaw !== undefined && !isPlainObject(edgeRaw)) {
        edgeShapesValid = false;
      }
    }
  }
  const itemsOk = itemsShapeValid && singleValid && fourValid && edgeShapesValid;
  const items = BarLayout.normalizeBarItems(itemsOk ? itemsRaw : undefined, {
    layout: layout,
    singleEdge: anchor,
    single: itemsOk && itemsRaw ? itemsRaw.single : undefined,
    four: itemsOk && itemsRaw ? itemsRaw.four : undefined
  });
  return {
    edges: edges,
    monitors: monitors,
    hide: hide,
    items: items,
    itemsShapeValid: itemsShapeValid,
    singleValid: singleValid,
    fourValid: fourValid,
    edgeShapesValid: edgeShapesValid,
    valid: edges.valid && monitors.valid && hide.valid && itemsOk
  };
}

function parseConfig(text, options) {
  const singleEdge = options && BarLayout.EDGES.indexOf(options.singleEdge) !== -1 ? options.singleEdge : "bottom";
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
  const heightRaw = barValid ? parsed.bar?.height : undefined;
  const height = validated(heightRaw, DEFAULT_HEIGHT, isBarHeight);
  const heightExplicit = heightRaw !== undefined && height.valid;
  const barLayout = validated(barValid ? parsed.bar?.layout : undefined, DEFAULT_BAR_LAYOUT, isBarLayout);
  const barMonitor = validated(barValid ? parsed.bar?.monitor : undefined, "", isBarMonitor);
  const barHiddenRaw = barValid ? parsed.bar?.hidden_items : undefined;
  let barHiddenValid = barHiddenRaw === undefined || Array.isArray(barHiddenRaw);
  if (barHiddenValid && Array.isArray(barHiddenRaw)) {
    for (let i = 0; i < barHiddenRaw.length; i++) {
      if (!BarLayout.isKnownItem(barHiddenRaw[i])) {
        barHiddenValid = false;
        break;
      }
    }
  }
  const barHiddenItems = barHiddenValid ? BarLayout.normalizeHiddenItems(barHiddenRaw) : [];
  const barClockFormat = validated(barValid ? parsed.bar?.clock_format : undefined, "auto", isBarClockFormat);
  const barClockShowDate = validated(barValid ? parsed.bar?.clock_show_date : undefined, true, isBoolean);
  const barClockShowSeconds = validated(barValid ? parsed.bar?.clock_show_seconds : undefined, false, isBoolean);
  const barClockCustomFormat = validated(barValid ? parsed.bar?.clock_custom_format : undefined, "", isBarClockCustomFormat);
  const frameSection = parsed.frame;
  const frameValid = frameSection === undefined || isPlainObject(frameSection);
  const frameRaw = frameValid && frameSection ? frameSection : {};
  const frameStyle = validated(frameRaw.style, DEFAULT_FRAME_STYLE, isFrameStyle);
  const frameRadius = validated(frameRaw.radius, DEFAULT_FRAME_RADIUS, isFrameRadius);
  const frameBorder = validated(frameRaw.border, DEFAULT_FRAME_BORDER, isFrameBorder);
  const barVisibility = parseBarVisibility(barValid ? parsed.bar : undefined, barLayout.value, singleEdge, frameStyle.value);
  // Deprecated aliases for the pre-visibility consumers (Task 2 removes
  // them): the single-edge groups and the full per-edge map.
  const barItemsSingle = barVisibility.items[singleEdge];
  const barItemsFour = barVisibility.items;
  const theme = validated(parsed.theme, DEFAULT_THEME, isThemeName);
  const motion = parseMotion(parsed.motion);
  const blur = validated(barValid ? parsed.bar?.blur : undefined, DEFAULT_BLUR, isBoolean);
  const blurBackend = validated(barValid ? parsed.bar?.blur_backend : undefined, BlurLogic.DEFAULT_BLUR_BACKEND, BlurLogic.isBlurBackend);
  const barOpacity = validated(barValid ? parsed.bar?.opacity : undefined, 1, isBarOpacity);
  const metrics = validated(barValid ? parsed.bar?.metrics : undefined, true, isBoolean);
  const media = validated(barValid ? parsed.bar?.media : undefined, true, isBoolean);
  const weather = validated(barValid ? parsed.bar?.weather : undefined, true, isBoolean);
  const workspaces = validated(barValid ? parsed.bar?.workspaces : undefined, true, isBoolean);
  const launcherValid = parsed.launcher === undefined || isPlainObject(parsed.launcher);
  const launcherCommand = validated(launcherValid ? parsed.launcher?.command : undefined, DEFAULT_LAUNCHER_COMMAND.slice(), isCommand);
  const launcherKeybind = validated(launcherValid ? parsed.launcher?.keybind : undefined, "", KeybindLogic.isValidKeybind);
  const audioValid = parsed.audio === undefined || isPlainObject(parsed.audio);
  const audioSettingsCommand = validated(audioValid ? parsed.audio?.settings_command : undefined, DEFAULT_AUDIO_SETTINGS_COMMAND.slice(), isCommand);
  const bluetoothValid = parsed.bluetooth === undefined || isPlainObject(parsed.bluetooth);
  const bluetoothSettingsCommand = validated(bluetoothValid ? parsed.bluetooth?.settings_command : undefined, DEFAULT_BLUETOOTH_SETTINGS_COMMAND.slice(), isCommand);
  const wifiValid = parsed.wifi === undefined || isPlainObject(parsed.wifi);
  const wifiSettingsCommand = validated(wifiValid ? parsed.wifi?.settings_command : undefined, DEFAULT_WIFI_SETTINGS_COMMAND.slice(), isCommand);
  const vpnValid = parsed.vpn === undefined || isPlainObject(parsed.vpn);
  const vpnSettingsCommand = validated(vpnValid ? parsed.vpn?.settings_command : undefined, DEFAULT_VPN_SETTINGS_COMMAND.slice(), isCommand);
  const sessionResult = SessionLogic.parseSessionCommands(parsed.session);
  const weatherValid = parsed.weather === undefined || isPlainObject(parsed.weather);
  const weatherRaw = weatherValid ? parsed.weather : undefined;
  const lat = validated(weatherRaw?.latitude, null, isLatitude);
  const lon = validated(weatherRaw?.longitude, null, isLongitude);
  const nameResult = validated(weatherRaw?.location_name, "", value => value === undefined || isLocationName(value));
  const units = validated(weatherRaw?.units, DEFAULT_WEATHER_UNITS, isWeatherUnits);
  const refresh = validated(weatherRaw?.refresh_minutes, DEFAULT_WEATHER_REFRESH_MINUTES, isWeatherRefreshMinutes);
  const weatherCoordsHalf = weatherRaw !== undefined && ((weatherRaw.latitude === undefined) !== (weatherRaw.longitude === undefined));
  const brightnessValid = parsed.brightness === undefined || isPlainObject(parsed.brightness);
  const nightLightRaw = brightnessValid ? parsed.brightness?.night_light : undefined;
  const nightLightValid = nightLightRaw === undefined || isPlainObject(nightLightRaw);
  const nightTemp = validated(nightLightValid ? nightLightRaw?.temperature : undefined, DEFAULT_NIGHT_LIGHT_TEMPERATURE, isNightLightTemperature);
  const nightSunrise = validated(nightLightValid ? nightLightRaw?.sunrise : undefined, DEFAULT_NIGHT_LIGHT_SUNRISE, isClockTime);
  const nightSunset = validated(nightLightValid ? nightLightRaw?.sunset : undefined, DEFAULT_NIGHT_LIGHT_SUNSET, isClockTime);
  const notificationsValid = parsed.notifications === undefined || isPlainObject(parsed.notifications);
  const notificationDefaultTimeout = validated(
    notificationsValid ? parsed.notifications?.default_timeout : undefined,
    DEFAULT_NOTIFICATION_TIMEOUT,
    isNotificationTimeout
  );
  const tray = validated(barValid ? parsed.bar?.tray : undefined, true, isBoolean);
  const trayPinned = validated(barValid ? parsed.bar?.tray_pinned : undefined, [], isTrayPinned);
  const trayHideRest = validated(barValid ? parsed.bar?.tray_hide_rest : undefined, true, isBoolean);
  const updatesValid = parsed.updates === undefined || isPlainObject(parsed.updates);
  const updatesRaw = updatesValid ? parsed.updates : undefined;
  const updatesEnabled = validated(updatesRaw?.enabled, true, isBoolean);
  const updatesIntervalMinutes = validated(updatesRaw?.interval_minutes, DEFAULT_UPDATES_INTERVAL_MINUTES, isUpdatesIntervalMinutes);
  const updatesAurHelper = validated(updatesRaw?.aur_helper, DEFAULT_AUR_HELPER, UpdatesLogic.validAurHelper);
  const updatesFlatpak = validated(updatesRaw?.flatpak, true, isBoolean);
  const updatesShowZero = validated(updatesRaw?.show_zero, false, isBoolean);
  const updatesUpdateCommand = validated(updatesRaw?.update_command, null, isUpdatesUpdateCommand);
  const updatesNews = validated(updatesRaw?.news, true, isBoolean);
  const wpSection = parsed.wallpaper;
  const wpValid = wpSection === undefined || isPlainObject(wpSection);
  const wpRaw = wpValid && wpSection ? wpSection : {};
  const wallpaperDirectory = validated(wpRaw.directory, "~/Pictures/wallpapers", isWallpaperDirectory);
  const wallpaperCurrent = validated(wpRaw.current, "", isWallpaperCurrent);
  const wallpaperAutoChange = validated(wpRaw.auto_change, false, isBoolean);
  const wallpaperIntervalMinutes = validated(wpRaw.interval_minutes, 30, isWallpaperInterval);
  const wallpaperFit = validated(wpRaw.fit, DEFAULT_WALLPAPER_FIT, isWallpaperFit);
  const wallpaperEngine = validated(wpRaw.engine, DEFAULT_WALLPAPER_ENGINE, isWallpaperEngine);
  const wallpaperKeybind = validated(wpRaw.keybind, "", KeybindLogic.isValidKeybind);
  const settingsSection = parsed.settings;
  const settingsValid = settingsSection === undefined || isPlainObject(settingsSection);
  const settingsRaw = settingsValid && settingsSection ? settingsSection : {};
  const settingsPresentation = settingsValid
    ? validated(settingsRaw.presentation, DEFAULT_SETTINGS_PRESENTATION, isPresentation)
    : { value: DEFAULT_SETTINGS_PRESENTATION, valid: false };
  const profileSection = parsed.profile;
  const profileValid = profileSection === undefined || isPlainObject(profileSection);
  const profileRaw = profileValid && profileSection ? profileSection : {};
  const profileNameRaw = validated(profileRaw.name, "", isProfileName);
  const profileName = {
    value: (profileNameRaw.valid && typeof profileRaw.name === "string") ? profileRaw.name.trim() : profileNameRaw.value,
    valid: profileValid && profileNameRaw.valid
  };
  const profileAvatar = validated(profileRaw.avatar, "", isProfileAvatar);
  profileAvatar.valid = profileValid && profileAvatar.valid;
  const shotSection = parsed.screenshot;
  const shotValid = shotSection === undefined || isPlainObject(shotSection);
  const shotRaw = shotValid && shotSection ? shotSection : {};
  const screenshotSaveToDisk = validated(shotRaw.save_to_disk, true, isBoolean);
  const screenshotDirectory = validated(shotRaw.directory, DEFAULT_SCREENSHOT_DIRECTORY, isWallpaperDirectory);
  const screenshotFormat = validated(shotRaw.format, DEFAULT_SCREENSHOT_FORMAT, isScreenshotFormat);
  const powerSection = parsed.power;
  const powerValid = powerSection === undefined || isPlainObject(powerSection);
  const powerRaw = powerValid && powerSection ? powerSection : {};
  const powerLockOnIdle = validated(powerRaw.lock_on_idle, DEFAULT_POWER_LOCK_ON_IDLE, isBoolean);
  const powerLockAfterMinutes = validated(powerRaw.lock_after_minutes, DEFAULT_POWER_LOCK_AFTER_MINUTES, isPowerMinutes);
  const powerHibernateOnIdle = validated(powerRaw.hibernate_on_idle, DEFAULT_POWER_HIBERNATE_ON_IDLE, isBoolean);
  const powerHibernateAfterMinutes = validated(powerRaw.hibernate_after_minutes, DEFAULT_POWER_HIBERNATE_AFTER_MINUTES, isPowerMinutes);
  const batterySection = parsed.battery;
  const batteryValid = batterySection === undefined || isPlainObject(batterySection);
  const batteryRaw = batteryValid && batterySection ? batterySection : {};
  const batteryLowWarning = validated(batteryRaw.low_warning, DEFAULT_BATTERY_LOW_WARNING, isBatteryLowWarning);
  const batteryDefaultProfile = validated(batteryRaw.default_profile, DEFAULT_BATTERY_DEFAULT_PROFILE, isBatteryDefaultProfile);
  const systemValid = parsed.system === undefined || isPlainObject(parsed.system);
  const systemRaw = systemValid && parsed.system ? parsed.system : {};
  const systemDiskValid = systemRaw.disk === undefined || isPlainObject(systemRaw.disk);
  const systemDiskRaw = systemDiskValid && systemRaw.disk ? systemRaw.disk : {};
  const systemCardsValid = systemRaw.cards === undefined || isPlainObject(systemRaw.cards);
  const systemCardsRaw = systemCardsValid && systemRaw.cards ? systemRaw.cards : {};
  const systemDiskMount = validated(systemDiskValid ? systemDiskRaw.mount : undefined, "/", isDiskMount);
  const systemDiskMode = validated(systemDiskValid ? systemDiskRaw.mode : undefined, "percent", isDiskMode);
  const systemCardsCpu = validated(systemCardsValid ? systemCardsRaw.cpu : undefined, true, isBoolean);
  const systemCardsMemory = validated(systemCardsValid ? systemCardsRaw.memory : undefined, true, isBoolean);
  const systemCardsNetwork = validated(systemCardsValid ? systemCardsRaw.network : undefined, true, isBoolean);
  const systemCardsDisk = validated(systemCardsValid ? systemCardsRaw.disk : undefined, true, isBoolean);
  const widgetsSection = parsed.widgets;
  const widgetsValid = widgetsSection === undefined || isPlainObject(widgetsSection);
  const widgetsRaw = widgetsValid && widgetsSection ? widgetsSection : {};
  const widgetsEnabled = widgetsValid
    ? validated(widgetsRaw.enabled, true, isBoolean)
    : { value: true, valid: false };
  const widgetClock = widgetsValid
    ? validated(widgetsRaw.clock, true, isBoolean)
    : { value: true, valid: false };
  const widgetWeather = widgetsValid
    ? validated(widgetsRaw.weather, true, isBoolean)
    : { value: true, valid: false };
  const widgetSystem = widgetsValid
    ? validated(widgetsRaw.system, true, isBoolean)
    : { value: true, valid: false };
  const widgetCalendar = widgetsValid
    ? validated(widgetsRaw.calendar, false, isBoolean)
    : { value: false, valid: false };
  const widgetMusic = widgetsValid
    ? validated(widgetsRaw.music, false, isBoolean)
    : { value: false, valid: false };
  const widgetSettings = parseWidgetSettings(widgetsRaw.settings);
  const sidebarSection = widgetsRaw.sidebar;
  const sidebarValid = sidebarSection === undefined || isPlainObject(sidebarSection);
  const sidebarRaw = sidebarValid && sidebarSection ? sidebarSection : {};
  const widgetSidebarEdge = sidebarValid
    ? validated(sidebarRaw.edge, "right", isSidebarEdge)
    : { value: "right", valid: false };
  const widgetSidebarKeybind = sidebarValid
    ? validated(sidebarRaw.keybind, "", KeybindLogic.isValidKeybind)
    : { value: "", valid: false };
  const layoutSection = widgetsRaw.layout;
  const layoutValid = layoutSection === undefined || isPlainObject(layoutSection);
  const layoutRaw = layoutValid && layoutSection ? layoutSection : {};
  function layoutEntry(card, fallback) {
    const raw = layoutRaw[card];
    const fields = raw === undefined || (layoutValid && isPlainObject(raw)) ? raw || {} : null;
    if (fields === null) {
      return {
        monitor: { value: fallback.monitor, valid: false },
        x: { value: fallback.x, valid: false },
        y: { value: fallback.y, valid: false },
        width: { value: fallback.width, valid: false },
        height: { value: fallback.height, valid: false },
        docked: { value: false, valid: false },
        dockOrder: { value: 0, valid: false }
      };
    }
    return {
      monitor: validated(fields.monitor, fallback.monitor, isLayoutMonitor),
      x: validated(fields.x, fallback.x, isLayoutCoordinate),
      y: validated(fields.y, fallback.y, isLayoutCoordinate),
      width: validated(fields.width, fallback.width, value => WidgetLimits.isLayoutWidth(card, value)),
      height: validated(fields.height, fallback.height, value => WidgetLimits.isLayoutHeight(card, value)),
      docked: validated(fields.docked, false, isBoolean),
      dockOrder: validated(fields.dock_order, 0, isDockOrder)
    };
  }
  function layoutFallback(card) {
    const sized = WidgetsLogic.DEFAULT_LAYOUT[card];
    return { monitor: "", x: sized.x, y: sized.y, width: sized.width, height: sized.height };
  }
  const widgetLayout = {};
  let widgetLayoutValid = layoutValid;
  for (let i = 0; i < WidgetsLogic.CARD_IDS.length; i++) {
    const card = WidgetsLogic.CARD_IDS[i];
    const entry = layoutEntry(card, layoutFallback(card));
    widgetLayout[card] = {
      monitor: entry.monitor.value,
      x: entry.x.value,
      y: entry.y.value,
      width: entry.width.value,
      height: entry.height.value,
      docked: entry.docked.value,
      dockOrder: entry.dockOrder.value
    };
    widgetLayoutValid = widgetLayoutValid && entry.monitor.valid && entry.x.valid
      && entry.y.valid && entry.width.valid && entry.height.valid
      && entry.docked.valid && entry.dockOrder.valid;
  }
  // Plugin widget cards keep their own layout entries under their plugin
  // id; unknown keys stay ignored so typos never place a card. The parser
  // cannot know the service size, so width and height stay out of the
  // entry when the keys are missing.
  for (const layoutKey in layoutRaw) {
    if (WidgetsLogic.CARD_IDS.indexOf(layoutKey) !== -1) {
      continue;
    }
    if (!PluginsLogic.isPluginId(layoutKey)) {
      continue;
    }
    const entry = layoutEntry(layoutKey, { monitor: "", x: 32, y: 86 });
    const placed = {
      monitor: entry.monitor.value,
      x: entry.x.value,
      y: entry.y.value,
      docked: entry.docked.value,
      dockOrder: entry.dockOrder.value
    };
    if (entry.width.value !== undefined) {
      placed.width = entry.width.value;
    }
    if (entry.height.value !== undefined) {
      placed.height = entry.height.value;
    }
    widgetLayout[layoutKey] = placed;
    widgetLayoutValid = widgetLayoutValid && entry.monitor.valid && entry.x.valid
      && entry.y.valid && entry.width.valid && entry.height.valid
      && entry.docked.valid && entry.dockOrder.valid;
  }
  const styleSection = widgetsRaw.style;
  const styleValid = styleSection === undefined || isPlainObject(styleSection);
  const styleRaw = styleValid && styleSection ? styleSection : {};
  function styleEntry(card) {
    const raw = styleRaw[card];
    const fields = raw === undefined || (styleValid && isPlainObject(raw)) ? raw || {} : null;
    if (fields === null) {
      return {
        background: { value: WidgetLimits.STYLE_DEFAULTS.background, valid: false },
        opacity: { value: WidgetLimits.STYLE_DEFAULTS.opacity, valid: false },
        scale: { value: WidgetLimits.STYLE_DEFAULTS.scale, valid: false }
      };
    }
    return {
      background: validated(fields.background, WidgetLimits.STYLE_DEFAULTS.background, WidgetLimits.isBackground),
      opacity: validated(fields.opacity, WidgetLimits.STYLE_DEFAULTS.opacity, WidgetLimits.isOpacity),
      scale: validated(fields.scale, WidgetLimits.STYLE_DEFAULTS.scale, WidgetLimits.isScale)
    };
  }
  const widgetStyle = {};
  let widgetStyleValid = styleValid;
  for (let s = 0; s < WidgetsLogic.CARD_IDS.length; s++) {
    const card = WidgetsLogic.CARD_IDS[s];
    const entry = styleEntry(card);
    widgetStyle[card] = {
      background: entry.background.value,
      opacity: entry.opacity.value,
      scale: entry.scale.value
    };
    widgetStyleValid = widgetStyleValid && entry.background.valid && entry.opacity.valid && entry.scale.valid;
  }
  for (const styleKey in styleRaw) {
    if (WidgetsLogic.CARD_IDS.indexOf(styleKey) !== -1) {
      continue;
    }
    if (!PluginsLogic.isPluginId(styleKey)) {
      continue;
    }
    const entry = styleEntry(styleKey);
    widgetStyle[styleKey] = {
      background: entry.background.value,
      opacity: entry.opacity.value,
      scale: entry.scale.value
    };
    widgetStyleValid = widgetStyleValid && entry.background.valid && entry.opacity.valid && entry.scale.valid;
  }
  // The desktop membership list: widget-surface plugin ids placed as cards.
  // Syntactically valid ids of uninstalled plugins stay listed so a
  // reinstall restores the card; anything else invalidates the list.
  const widgetPluginsRaw = widgetsRaw.plugins;
  let widgetsPlugins = { value: [], valid: true };
  if (widgetPluginsRaw !== undefined) {
    if (!Array.isArray(widgetPluginsRaw)) {
      widgetsPlugins = { value: [], valid: false };
    } else {
      const seen = {};
      const kept = [];
      let pluginsOk = true;
      for (let i = 0; i < widgetPluginsRaw.length; i++) {
        if (typeof widgetPluginsRaw[i] !== "string" || !PluginsLogic.isPluginId(widgetPluginsRaw[i])) {
          pluginsOk = false;
          break;
        }
        if (!seen[widgetPluginsRaw[i]]) {
          seen[widgetPluginsRaw[i]] = true;
          kept.push(widgetPluginsRaw[i]);
        }
      }
      widgetsPlugins = pluginsOk ? { value: kept, valid: true } : { value: [], valid: false };
    }
  }
  const mediaSection = parsed.media;
  const mediaSectionValid = mediaSection === undefined || isPlainObject(mediaSection);
  const mediaRaw = mediaSectionValid && mediaSection ? mediaSection : {};
  const visualizerRaw = mediaRaw.visualizer;
  const visualizerSectionValid = visualizerRaw === undefined || isPlainObject(visualizerRaw);
  const visualizerFields = visualizerSectionValid && visualizerRaw ? visualizerRaw : {};
  // A non-object visualizer section falls back to defaults and is invalid,
  // even when the raw value itself would pass a field check (e.g. false).
  const visualizerEnabled = visualizerSectionValid
    ? validated(visualizerFields.enabled, false, isBoolean)
    : { value: false, valid: false };
  const visualizerBar = visualizerSectionValid
    ? validated(visualizerFields.bar, true, isBoolean)
    : { value: true, valid: false };
  const visualizerPanel = visualizerSectionValid
    ? validated(visualizerFields.panel, true, isBoolean)
    : { value: true, valid: false };
  const visualizerWidget = visualizerSectionValid
    ? validated(visualizerFields.widget, true, isBoolean)
    : { value: true, valid: false };
  const visualizerIntensity = visualizerSectionValid
    ? validated(visualizerFields.intensity, 100, VisualizerLogic.isValidIntensity)
    : { value: 100, valid: false };
  const visualizerColor = visualizerSectionValid
    ? validated(visualizerFields.color, "accent", VisualizerLogic.isValidVisualizerColor)
    : { value: "accent", valid: false };
  const visualizerShape = visualizerSectionValid
    ? validated(visualizerFields.shape, "bars", VisualizerLogic.isValidVisualizerShape)
    : { value: "bars", valid: false };
  const osdSection = parsed.osd;
  const osdValid = osdSection === undefined || isPlainObject(osdSection);
  const osdRaw = osdValid && osdSection ? osdSection : {};
  const osdPosition = osdValid
    ? validated(osdRaw.position, DEFAULT_OSD_POSITION, isOsdPosition)
    : { value: DEFAULT_OSD_POSITION, valid: false };
  const pluginsSection = parsed.plugins;
  const pluginsValid = pluginsSection === undefined || isPlainObject(pluginsSection);
  const pluginsRaw = pluginsValid && pluginsSection ? pluginsSection : {};
  const pluginsEnabledRaw = pluginsValid ? pluginsRaw.enabled : undefined;
  const pluginsParsed = PluginsLogic.parsePluginsEnabled(
    pluginsEnabledRaw === undefined ? undefined : pluginsEnabledRaw);
  const pluginsEnabled = pluginsParsed.value;
  const pluginsEnabledValid = pluginsValid && pluginsParsed.valid;
  return {
    height: height.value,
    heightExplicit: heightExplicit,
    barLayout: barLayout.value,
    barMonitor: barMonitor.value,
    barItemsSingle: barItemsSingle,
    barItemsFour: barItemsFour,
    barEdges: barVisibility.edges.value,
    barMonitors: barVisibility.monitors.value,
    barHideOnFullscreen: barVisibility.hide.value,
    barItems: barVisibility.items,
    barHiddenItems: barHiddenItems,
    barClockFormat: barClockFormat.value,
    barClockShowDate: barClockShowDate.value,
    barClockShowSeconds: barClockShowSeconds.value,
    barClockCustomFormat: barClockCustomFormat.value,
    frameStyle: frameStyle.value,
    frameRadius: frameRadius.value,
    frameBorder: frameBorder.value,
    theme: theme.value,
    motion: motion.value,
    blur: blur.value,
    blurBackend: blurBackend.value,
    barOpacity: barOpacity.value,
    metrics: metrics.value,
    media: media.value,
    weather: weather.value,
    workspaces: workspaces.value,
    launcherCommand: launcherCommand.value,
    launcherKeybind: launcherKeybind.value,
    audioSettingsCommand: audioSettingsCommand.value,
    bluetoothSettingsCommand: bluetoothSettingsCommand.value,
    wifiSettingsCommand: wifiSettingsCommand.value,
    vpnSettingsCommand: vpnSettingsCommand.value,
    sessionCommands: sessionResult.value,
    weatherLocation: (lat.valid && lon.valid && lat.value !== null && lon.value !== null) ? {latitude: lat.value, longitude: lon.value, name: nameResult.value} : null,
    weatherUnits: units.value,
    weatherRefreshMinutes: refresh.value,
    nightLightTemperature: nightTemp.value,
    nightLightSunrise: nightSunrise.value,
    nightLightSunset: nightSunset.value,
    notificationDefaultTimeout: notificationDefaultTimeout.value,
    tray: tray.value,
    trayPinned: trayPinned.value,
    trayHideRest: trayHideRest.value,
    updatesEnabled: updatesEnabled.value,
    updatesIntervalMinutes: updatesIntervalMinutes.value,
    updatesAurHelper: updatesAurHelper.value,
    updatesFlatpak: updatesFlatpak.value,
    updatesShowZero: updatesShowZero.value,
    updatesUpdateCommand: updatesUpdateCommand.value,
    updatesNews: updatesNews.value,
    wallpaperDirectory: wallpaperDirectory.value,
    wallpaperCurrent: wallpaperCurrent.value,
    wallpaperAutoChange: wallpaperAutoChange.value,
    wallpaperIntervalMinutes: wallpaperIntervalMinutes.value,
    wallpaperFit: wallpaperFit.value,
    wallpaperEngine: wallpaperEngine.value,
    wallpaperKeybind: wallpaperKeybind.value,
    settingsPresentation: settingsPresentation.value,
    profileName: profileName.value,
    profileAvatar: profileAvatar.value,
    screenshotSaveToDisk: screenshotSaveToDisk.value,
    screenshotDirectory: screenshotDirectory.value,
    screenshotFormat: screenshotFormat.value,
    powerLockOnIdle: powerLockOnIdle.value,
    powerLockAfterMinutes: powerLockAfterMinutes.value,
    powerHibernateOnIdle: powerHibernateOnIdle.value,
    powerHibernateAfterMinutes: powerHibernateAfterMinutes.value,
    batteryLowWarning: batteryLowWarning.value,
    batteryDefaultProfile: batteryDefaultProfile.value,
    systemDiskMount: systemDiskMount.value,
    systemDiskMode: systemDiskMode.value,
    systemCardsCpu: systemCardsCpu.value,
    systemCardsMemory: systemCardsMemory.value,
    systemCardsNetwork: systemCardsNetwork.value,
    systemCardsDisk: systemCardsDisk.value,
    widgetsEnabled: widgetsEnabled.value,
    widgetClock: widgetClock.value,
    widgetWeather: widgetWeather.value,
    widgetSystem: widgetSystem.value,
    widgetCalendar: widgetCalendar.value,
    widgetMusic: widgetMusic.value,
    widgetLayout: widgetLayout,
    widgetStyle: widgetStyle,
    widgetSettings: widgetSettings.value,
    widgetSidebarEdge: widgetSidebarEdge.value,
    widgetSidebarKeybind: widgetSidebarKeybind.value,
    widgetsPlugins: widgetsPlugins.value,
    visualizerEnabled: visualizerEnabled.value,
    visualizerBar: visualizerBar.value,
    visualizerPanel: visualizerPanel.value,
    visualizerWidget: visualizerWidget.value,
    visualizerIntensity: visualizerIntensity.value,
    visualizerColor: visualizerColor.value,
    visualizerShape: visualizerShape.value,
    osdPosition: osdPosition.value,
    pluginsEnabled: pluginsEnabled,
    valid: barValid && height.valid && barLayout.valid && barMonitor.valid && barVisibility.valid && barHiddenValid && barClockFormat.valid && barClockShowDate.valid && barClockShowSeconds.valid && barClockCustomFormat.valid && frameValid && frameStyle.valid && frameRadius.valid && frameBorder.valid && theme.valid && motion.valid && blur.valid && blurBackend.valid && barOpacity.valid && metrics.valid && media.valid && weather.valid && workspaces.valid && launcherValid && launcherCommand.valid && launcherKeybind.valid && audioValid && audioSettingsCommand.valid && bluetoothValid && bluetoothSettingsCommand.valid && wifiValid && wifiSettingsCommand.valid && vpnValid && vpnSettingsCommand.valid && sessionResult.valid && weatherValid && !weatherCoordsHalf && lat.valid && lon.valid && nameResult.valid && units.valid && refresh.valid && brightnessValid && nightLightValid && nightTemp.valid && nightSunrise.valid && nightSunset.valid && notificationsValid && notificationDefaultTimeout.valid && tray.valid && trayPinned.valid && trayHideRest.valid && updatesValid && updatesEnabled.valid && updatesIntervalMinutes.valid && updatesAurHelper.valid && updatesFlatpak.valid && updatesShowZero.valid && updatesUpdateCommand.valid && updatesNews.valid && wpValid && wallpaperDirectory.valid && wallpaperCurrent.valid && wallpaperAutoChange.valid && wallpaperIntervalMinutes.valid && wallpaperFit.valid && wallpaperEngine.valid && wallpaperKeybind.valid && settingsValid && settingsPresentation.valid && profileValid && profileName.valid && profileAvatar.valid && shotValid && screenshotSaveToDisk.valid && screenshotDirectory.valid && screenshotFormat.valid && powerValid && powerLockOnIdle.valid && powerLockAfterMinutes.valid && powerHibernateOnIdle.valid && powerHibernateAfterMinutes.valid && batteryValid && batteryLowWarning.valid && batteryDefaultProfile.valid && systemValid && systemDiskValid && systemCardsValid && systemDiskMount.valid && systemDiskMode.valid && systemCardsCpu.valid && systemCardsMemory.valid && systemCardsNetwork.valid && systemCardsDisk.valid && widgetsValid && widgetsEnabled.valid && widgetClock.valid && widgetWeather.valid && widgetSystem.valid && widgetCalendar.valid && widgetMusic.valid && widgetLayoutValid && widgetStyleValid && widgetSettings.valid && sidebarValid && widgetSidebarEdge.valid && widgetSidebarKeybind.valid && widgetsPlugins.valid && mediaSectionValid && visualizerSectionValid && visualizerEnabled.valid && visualizerBar.valid && visualizerPanel.valid && visualizerWidget.valid && visualizerIntensity.valid && visualizerColor.valid && visualizerShape.valid && osdValid && osdPosition.valid && pluginsEnabledValid,
    themeValid: theme.valid
  };
}

function parseHeight(text) {
  return parseConfig(text).height;
}

var CONFIG_SEGMENT = /^[A-Za-z_][A-Za-z0-9_]*(?![\s\S])/;
var FORBIDDEN_KEYS = ["__proto__", "constructor", "prototype"];

function isConfigSegment(segment) {
  return typeof segment === "string" && CONFIG_SEGMENT.test(segment) && FORBIDDEN_KEYS.indexOf(segment) === -1;
}

function isPluginTogglePath(path) {
  return Array.isArray(path) && path.length === 3
    && path[0] === "plugins" && path[1] === "enabled"
    && PluginsLogic.isPluginId(path[2]);
}

// Plugin widget cards keep their positions under their own id, which
// carries a dot the segment rule rejects, so the id segment is skipped
// here exactly like the toggle path above (the leaf stays validated).
// Style entries live next to the layout under widgets.style with the
// same id rule and their own leaf allowlist.
function isWidgetLayoutPath(path) {
  return Array.isArray(path) && path.length === 4
    && path[0] === "widgets" && path[1] === "layout"
    && PluginsLogic.isPluginId(path[2]);
}

function isWidgetStylePath(path) {
  return Array.isArray(path) && path.length === 4
    && path[0] === "widgets" && path[1] === "style"
    && PluginsLogic.isPluginId(path[2]);
}

function isStorableValue(value) {
  if (value === null) {
    return true;
  }
  if (typeof value === "string" || typeof value === "boolean") {
    return true;
  }
  if (typeof value === "number") {
    return isFinite(value);
  }
  if (Array.isArray(value)) {
    for (var i = 0; i < value.length; i++) {
      if (!isStorableValue(value[i])) {
        return false;
      }
    }
    return true;
  }
  return false;
}

// Writes one key into a config file text without touching the other keys.
// Never overwrites text that holds invalid JSON: ok is false and the input
// text is returned unchanged.
function setConfigValue(text, path, value) {
  var input = typeof text === "string" ? text : "";
  function fail() {
    return { ok: false, text: input };
  }
  if (!Array.isArray(path) || path.length === 0) {
    return fail();
  }
  if (path[0] === "widgets" && path[1] === "settings"
      && (path.length !== 4 || !WidgetLimits.isDisplaySetting(path[2], path[3], value))) {
    return fail();
  }
  var pluginToggle = isPluginTogglePath(path);
  var widgetLayout = isWidgetLayoutPath(path);
  var widgetStyle = isWidgetStylePath(path);
  for (var i = 0; i < path.length; i++) {
    if ((pluginToggle || widgetLayout || widgetStyle) && i === 2) {
      continue;
    }
    if (!isConfigSegment(path[i])) {
      return fail();
    }
  }
  // Layout and style entries only accept their known leaves, for plugin
  // ids and built-in card ids alike; anything else is rejected.
  if (path.length === 4 && path[0] === "widgets"
      && (path[1] === "layout" || path[1] === "style")) {
    var allowed = path[1] === "layout" ? WidgetLimits.LAYOUT_LEAVES : WidgetLimits.STYLE_LEAVES;
    if (allowed.indexOf(path[3]) === -1) {
      return fail();
    }
  }
  // The sidebar section holds the edge and keybind settings.
  if (path.length >= 2 && path[0] === "widgets" && path[1] === "sidebar") {
    if (!(path.length === 3 && (path[2] === "edge" || path[2] === "keybind"))) {
      return fail();
    }
  }
  if (pluginToggle) {
    if (value !== null && typeof value !== "boolean") {
      return fail();
    }
  } else if (value !== null && !isStorableValue(value)) {
    return fail();
  }
  var root;
  if (input === "") {
    root = {};
  } else {
    try {
      root = JSON.parse(input);
    } catch (error) {
      return fail();
    }
    if (!isPlainObject(root)) {
      return fail();
    }
  }
  // A null value removes the key instead of writing it, so resets fall
  // back to defaults without invalidating the file. A missing parent is
  // a no-op; a non-object parent fails like a write would.
  if (value === null) {
    var parent = root;
    for (var k = 0; k < path.length - 1; k++) {
      if (parent[path[k]] === undefined) {
        return { ok: true, text: input };
      }
      if (!isPlainObject(parent[path[k]])) {
        return fail();
      }
      parent = parent[path[k]];
    }
    delete parent[path[path.length - 1]];
    return { ok: true, text: JSON.stringify(root, null, 2) + "\n" };
  }
  var node = root;
  for (var j = 0; j < path.length - 1; j++) {
    if (node[path[j]] === undefined) {
      node[path[j]] = {};
    } else if (!isPlainObject(node[path[j]])) {
      return fail();
    }
    node = node[path[j]];
  }
  node[path[path.length - 1]] = value;
  return { ok: true, text: JSON.stringify(root, null, 2) + "\n" };
}

// Applies multiple { path, value } updates atomically to config JSON text.
function setConfigValues(text, entries) {
  var input = typeof text === "string" ? text : "";
  if (!Array.isArray(entries) || entries.length === 0) {
    return { ok: false, text: input };
  }
  var current = input;
  for (var i = 0; i < entries.length; i++) {
    var entry = entries[i];
    if (!entry || typeof entry !== "object") {
      return { ok: false, text: input };
    }
    var res = setConfigValue(current, entry.path, entry.value);
    if (!res.ok) {
      return { ok: false, text: input };
    }
    current = res.text;
  }
  return { ok: true, text: current };
}
