.pragma library

// Pure widget geometry and visibility helpers for the desktop widgets.
// No compositor access; tested by tst_widgets.qml.

var CLOCK_RECT = { dx: 32, dy: 86, width: 320, height: 172 };
var SYSTEM_RECT = { dx: 376, dy: 86, width: 336, height: 180 };
var WEATHER_RECT = { dx: 32, dy: 282, width: 320, height: 150 };

function originXY(origin) {
    var ox = 0;
    var oy = 0;
    if (origin !== null && typeof origin === "object") {
        if (typeof origin.x === "number" && isFinite(origin.x)) {
            ox = origin.x;
        }
        if (typeof origin.y === "number" && isFinite(origin.y)) {
            oy = origin.y;
        }
    }
    return { x: ox, y: oy };
}

function shifted(rect, ox, oy) {
    return { x: ox + rect.dx, y: oy + rect.dy, width: rect.width, height: rect.height };
}

function cardRects(origin) {
    var o = originXY(origin);
    return {
        clock: shifted(CLOCK_RECT, o.x, o.y),
        system: shifted(SYSTEM_RECT, o.x, o.y),
        weather: shifted(WEATHER_RECT, o.x, o.y)
    };
}

function visibleCards(flags) {
    if (flags === null || typeof flags !== "object") {
        return [];
    }
    if (flags.enabled !== true) {
        return [];
    }
    var out = [];
    if (flags.clock === true) {
        out.push("clock");
    }
    if (flags.system === true) {
        out.push("system");
    }
    if (flags.weather === true) {
        out.push("weather");
    }
    return out;
}

function widgetScreen(screens, monitor) {
    if (!Array.isArray(screens) || screens.length === 0) {
        return null;
    }
    if (typeof monitor === "string" && monitor !== "") {
        for (var i = 0; i < screens.length; i++) {
            if (screens[i] && screens[i].name === monitor) {
                return screens[i];
            }
        }
    }
    var best = null;
    for (var j = 0; j < screens.length; j++) {
        var s = screens[j];
        if (!s) {
            continue;
        }
        if (best === null) {
            best = s;
            continue;
        }
        var sx = typeof s.x === "number" && isFinite(s.x) ? s.x : Number.MAX_VALUE;
        var bx = typeof best.x === "number" && isFinite(best.x) ? best.x : Number.MAX_VALUE;
        if (sx < bx) {
            best = s;
            continue;
        }
        if (sx === bx) {
            var sy = typeof s.y === "number" && isFinite(s.y) ? s.y : Number.MAX_VALUE;
            var by = typeof best.y === "number" && isFinite(best.y) ? best.y : Number.MAX_VALUE;
            if (sy < by) {
                best = s;
            }
        }
    }
    return best;
}

function percentText(value) {
    if (typeof value !== "number" || !isFinite(value)) {
        return "--%";
    }
    var rounded = Math.round(value);
    if (rounded < 0) {
        rounded = 0;
    }
    if (rounded > 100) {
        rounded = 100;
    }
    return rounded + "%";
}
