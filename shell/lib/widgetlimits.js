.pragma library

// Size limits and style defaults shared by config.js and widgets.js.
// Width and height are integers in px; every default size in
// widgets.js DEFAULT_LAYOUT sits inside its range.
var SIZE_LIMITS = {
    clock: { minWidth: 240, maxWidth: 640, minHeight: 96, maxHeight: 400 },
    weather: { minWidth: 240, maxWidth: 640, minHeight: 88, maxHeight: 400 },
    system: { minWidth: 280, maxWidth: 640, minHeight: 112, maxHeight: 560 },
    calendar: { minWidth: 280, maxWidth: 640, minHeight: 240, maxHeight: 560 },
    music: { minWidth: 300, maxWidth: 640, minHeight: 208, maxHeight: 560 }
};

// Plugin cards follow the widgetCardSize range in widgets.js.
var PLUGIN_SIZE_LIMITS = { minWidth: 200, maxWidth: 640, minHeight: 120, maxHeight: 800 };

var STYLE_DEFAULTS = { background: "solid", opacity: 0.6, scale: 1 };

var DISPLAY_DEFAULTS = {
    clock: { format: "auto", showDate: true, showSeconds: false, fontSize: 44 },
    weather: { units: "auto", showLocation: true, showCondition: true, showRange: true, fontSize: 32 }
};
var FONT_SIZE_MIN = 16;
var FONT_SIZE_MAX = 72;

function isDisplaySetting(cardId, key, value) {
    if (!Object.prototype.hasOwnProperty.call(DISPLAY_DEFAULTS, cardId)
            || !Object.prototype.hasOwnProperty.call(DISPLAY_DEFAULTS[cardId], key)) {
        return false;
    }
    if (key === "fontSize") {
        return Number.isInteger(value) && value >= FONT_SIZE_MIN && value <= FONT_SIZE_MAX;
    }
    if (key === "format") {
        return ["auto", "12h", "24h"].indexOf(value) !== -1;
    }
    if (key === "units") {
        return ["auto", "metric", "imperial"].indexOf(value) !== -1;
    }
    return typeof value === "boolean";
}

// Scale the preferred font at the default card size to the space available
// on the current card. The fit mode handles the final text measurement.
function responsiveFontSize(preferred, width, height, referenceWidth, referenceHeight) {
    var ratio = Math.min(width / referenceWidth, height / referenceHeight);
    return Math.max(12, Math.round(preferred * ratio));
}

// Real config ranges behind the popover sliders (0..1 maps onto these).
var OPACITY_MIN = 0.2;
var OPACITY_MAX = 0.95;
var SCALE_MIN = 0.75;
var SCALE_MAX = 1.5;

var BACKGROUNDS = ["solid", "translucent", "none"];
var LAYOUT_LEAVES = ["monitor", "x", "y", "width", "height"];
var STYLE_LEAVES = ["background", "opacity", "scale"];

function sizeLimits(cardId) {
    var limits = SIZE_LIMITS[cardId];
    return limits !== undefined ? limits : PLUGIN_SIZE_LIMITS;
}

function isLayoutWidth(cardId, value) {
    var limits = sizeLimits(cardId);
    return Number.isInteger(value) && value >= limits.minWidth && value <= limits.maxWidth;
}

function isLayoutHeight(cardId, value) {
    var limits = sizeLimits(cardId);
    return Number.isInteger(value) && value >= limits.minHeight && value <= limits.maxHeight;
}

function isBackground(value) {
    return typeof value === "string" && BACKGROUNDS.indexOf(value) !== -1;
}

function isOpacity(value) {
    return typeof value === "number" && isFinite(value) && value >= OPACITY_MIN && value <= OPACITY_MAX;
}

function isScale(value) {
    return typeof value === "number" && isFinite(value) && value >= SCALE_MIN && value <= SCALE_MAX;
}
