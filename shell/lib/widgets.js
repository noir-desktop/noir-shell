.pragma library
.import "widgetlimits.js" as WidgetLimits

// Pure widget geometry and visibility helpers for the desktop widgets.
// No compositor access; tested by tst_widgets.qml.
// Quickshell.screens is a sequence, not a JS Array: length and indexed
// access work, Array.isArray is false, so every screens guard accepts
// any list-like with a numeric length.
function isScreenList(screens) {
    return !!screens && typeof screens !== "string" && typeof screens.length === "number";
}

var DEFAULT_LAYOUT = {
    clock: { x: 32, y: 86, width: 320, height: 114 },
    system: { x: 376, y: 86, width: 336, height: 144 },
    weather: { x: 32, y: 282, width: 320, height: 120 },
    calendar: { x: 736, y: 86, width: 320, height: 264 },
    music: { x: 1080, y: 86, width: 340, height: 224 }
};

// Built-in card ids in settings and desktop order.
var CARD_IDS = ["clock", "system", "weather", "calendar", "music"];

// Reset keeps the built-in defaults when they fit. Place remaining cards
// against the edges of occupied rectangles, filling the default output
// before using others. Coordinates are relative to the usable area.
function resetPositionFits(card, area, occupied, gap) {
    return card.x >= 0 && card.y >= 0
        && card.x + card.width <= area.width
        && card.y + card.height <= area.height
        && occupied.every(other =>
            card.x + card.width + gap <= other.x
            || other.x + other.width + gap <= card.x
            || card.y + card.height + gap <= other.y
            || other.y + other.height + gap <= card.y);
}

function nextResetPosition(size, area, occupied) {
    var gap = 24;
    var start = clampPosition(32, 86, size.width, size.height, area.width, area.height);
    var xs = [start.x];
    var ys = [start.y];
    for (var i = 0; i < occupied.length; i++) {
        xs.push(occupied[i].x + occupied[i].width + gap);
        ys.push(occupied[i].y + occupied[i].height + gap);
    }
    xs.sort((a, b) => a - b);
    ys.sort((a, b) => a - b);
    for (var y of ys) {
        for (var x of xs) {
            var card = { x: x, y: y, width: size.width, height: size.height };
            if (resetPositionFits(card, area, occupied, gap)) {
                return card;
            }
        }
    }
    return null;
}

// First free grid cell for a card moving back to the desktop,
// top-first then leftmost, in layout coordinates. layout is
// Config.widgetLayout; id is the card being placed (its own entry is
// skipped); area is the usable {width, height}. Docked cards and entries
// without a known size reserve nothing. The card size is its saved size,
// its built-in default, or the card minimum. Returns {x, y} or null
// when the area cannot fit the card.
function nextFreeSpot(layout, id, area) {
    var source = layout && layout[id] ? layout[id] : null;
    var size = null;
    if (source !== null && typeof source.width === "number" && typeof source.height === "number") {
        size = { width: source.width, height: source.height };
    } else if (DEFAULT_LAYOUT[id] !== undefined) {
        size = { width: DEFAULT_LAYOUT[id].width, height: DEFAULT_LAYOUT[id].height };
    } else {
        var limits = WidgetLimits.sizeLimits(id);
        size = { width: limits.minWidth, height: limits.minHeight };
    }
    var occupied = [];
    var keys = layout ? Object.keys(layout) : [];
    for (var i = 0; i < keys.length; i++) {
        if (keys[i] === id) {
            continue;
        }
        var entry = layout[keys[i]];
        if (entry === null || typeof entry !== "object" || entry.docked === true) {
            continue;
        }
        if (typeof entry.x !== "number" || typeof entry.y !== "number") {
            continue;
        }
        var rect = null;
        if (typeof entry.width === "number" && typeof entry.height === "number") {
            rect = { width: entry.width, height: entry.height };
        } else if (DEFAULT_LAYOUT[keys[i]] !== undefined) {
            rect = { width: DEFAULT_LAYOUT[keys[i]].width, height: DEFAULT_LAYOUT[keys[i]].height };
        }
        if (rect === null) {
            continue;
        }
        occupied.push({ x: entry.x, y: entry.y, width: rect.width, height: rect.height });
    }
    var position = nextResetPosition(size, area, occupied);
    return position === null ? null : { x: position.x, y: position.y };
}

// First free grid cell for a newly added card, top-first then
// leftmost, in layout coordinates. layout is Config.widgetLayout;
// builtinIds and pluginIds are the ids already on the desktop;
// pluginSizes maps plugin ids to {width, height} for entries that
// carry no size. Docked cards live in the sidebar, and entries
// without a known size reserve nothing. Returns {x, y} or null
// when the area cannot fit the card.
function nextCardSpot(size, layout, builtinIds, pluginIds, pluginSizes, area) {
    var occupied = [];
    var ids = (Array.isArray(builtinIds) ? builtinIds : [])
        .concat(Array.isArray(pluginIds) ? pluginIds : []);
    for (var i = 0; i < ids.length; i++) {
        var id = ids[i];
        var entry = layout ? layout[id] : undefined;
        if (entry !== null && typeof entry === "object" && entry.docked === true) {
            continue;
        }
        var fallback = DEFAULT_LAYOUT[id];
        var x = entry && typeof entry.x === "number" ? entry.x
            : (fallback ? fallback.x : null);
        var y = entry && typeof entry.y === "number" ? entry.y
            : (fallback ? fallback.y : null);
        var rect = null;
        if (entry && typeof entry.width === "number" && typeof entry.height === "number") {
            rect = { width: entry.width, height: entry.height };
        } else if (fallback) {
            rect = { width: fallback.width, height: fallback.height };
        } else if (pluginSizes && pluginSizes[id]) {
            rect = pluginSizes[id];
        }
        if (x === null || y === null || rect === null) {
            continue;
        }
        occupied.push({ x: x, y: y, width: rect.width, height: rect.height });
    }
    var position = nextResetPosition(size, area, occupied);
    return position === null ? null : { x: position.x, y: position.y };
}

function resetEntries(visibleIds, pluginDefaults, areas) {
    if (areas.length === 0) {
        return [];
    }

    var layout = {};
    var occupied = areas.map(() => []);
    var pending = [];
    for (var id of CARD_IDS) {
        var fallback = DEFAULT_LAYOUT[id];
        layout[id] = Object.assign({ monitor: "", docked: false, dock_order: 0 }, fallback);
        // Reset hidden cards too, but do not reserve desktop space for them.
        if (visibleIds.indexOf(id) === -1) {
            continue;
        }
        if (resetPositionFits(fallback, areas[0], occupied[0], 24)) {
            occupied[0].push(fallback);
        } else {
            pending.push(id);
        }
    }
    for (var pluginId of Object.keys(pluginDefaults)) {
        var size = pluginDefaults[pluginId];
        var limits = WidgetLimits.sizeLimits(pluginId);
        layout[pluginId] = {
            monitor: "",
            x: 32,
            y: 86,
            width: Math.round(Math.max(limits.minWidth, size.width)),
            height: Math.round(Math.max(limits.minHeight, size.height)),
            docked: false,
            dock_order: 0
        };
        pending.push(pluginId);
    }

    for (var pendingId of pending) {
        var card = layout[pendingId];
        var found = false;
        for (var a = 0; a < areas.length; a++) {
            var position = nextResetPosition(card, areas[a], occupied[a]);
            if (position !== null) {
                layout[pendingId] = Object.assign(
                    { monitor: areas[a].monitor, docked: false, dock_order: 0 }, position);
                occupied[a].push(position);
                found = true;
                break;
            }
        }
        // A physically full desktop cannot fit every default-sized card.
        // Keep overflow cards reachable, including on very small outputs.
        if (!found) {
            var last = areas[areas.length - 1];
            var point = clampPosition(last.width, last.height, card.width, card.height,
                last.width, last.height);
            layout[pendingId] = Object.assign({}, card, point, { monitor: last.monitor });
        }
    }

    var entries = [];
    for (var cardId of Object.keys(layout)) {
        for (var leaf of WidgetLimits.LAYOUT_LEAVES) {
            entries.push({ path: ["widgets", "layout", cardId, leaf], value: layout[cardId][leaf] });
        }
        for (var style of WidgetLimits.STYLE_LEAVES) {
            entries.push({ path: ["widgets", "style", cardId, style], value: WidgetLimits.STYLE_DEFAULTS[style] });
        }
    }
    return entries;
}

// Widgets page chips: every row carries kind "native" or "plugin".
var WIDGET_FILTERS = ["all", "native", "plugin"];

// Visible rows for one chip. Unknown filters show everything.
function filterWidgetRows(rows, filter) {
    if (!Array.isArray(rows)) {
        return [];
    }
    if (filter !== "native" && filter !== "plugin") {
        return rows.slice();
    }
    return rows.filter(function (row) { return row && row.kind === filter; });
}

// Row count behind one chip; matches the filtered rows.
function countWidgetRows(rows, filter) {
    return filterWidgetRows(rows, filter).length;
}

// Music and calendar controls relative to the card top-left corner, in px.
var MUSIC_CONTROL_RECTS = {
    seekHit: { x: 17, y: 119, width: 306, height: 16 },
    previous: { x: 92, y: 168, width: 36, height: 36 },
    playPause: { x: 148, y: 164, width: 44, height: 44 },
    next: { x: 212, y: 168, width: 36, height: 36 }
};

var CALENDAR_CONTROL_RECTS = {
    previous: { x: 244, y: 16, width: 28, height: 28 },
    next: { x: 276, y: 16, width: 28, height: 28 },
    // Today sits left of the month buttons whenever it is shown; the
    // right-anchored row keeps every slot fixed, shown or not.
    today: { x: 184, y: 16, width: 56, height: 28 }
};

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
    return { x: ox + rect.x, y: oy + rect.y, width: rect.width, height: rect.height };
}

function cardRects(origin) {
    var o = originXY(origin);
    return {
        clock: shifted(DEFAULT_LAYOUT.clock, o.x, o.y),
        system: shifted(DEFAULT_LAYOUT.system, o.x, o.y),
        weather: shifted(DEFAULT_LAYOUT.weather, o.x, o.y),
        calendar: shifted(DEFAULT_LAYOUT.calendar, o.x, o.y),
        music: shifted(DEFAULT_LAYOUT.music, o.x, o.y)
    };
}

// Control rectangles at an unscaled card size, in card coordinates.
// The formulas reproduce MUSIC_CONTROL_RECTS and
// CALENDAR_CONTROL_RECTS at the default sizes (music 340 x 224,
// calendar 320 x 264): the calendar month buttons stay on the right
// edge, the music seek bar and buttons stay anchored to the bottom edge
// and the horizontal center.
function baseRects(cardId, w, h) {
    if (cardId === "calendar") {
        return [
            { x: w - 76, y: 16, width: 28, height: 28 },
            { x: w - 44, y: 16, width: 28, height: 28 }
        ];
    }
    return [
        { x: 17, y: h - 105, width: w - 34, height: 16 },
        { x: w / 2 - 78, y: h - 56, width: 36, height: 36 },
        { x: w / 2 - 22, y: h - 60, width: 44, height: 44 },
        { x: w / 2 + 42, y: h - 56, width: 36, height: 36 }
    ];
}

function baseTodayRect(w) {
    return { x: w - 136, y: 16, width: 56, height: 28 };
}

// Input mask for one built-in card in surface coordinates: the card
// place plus the interactive control offsets for music and calendar,
// empty for every other card so clicks reach the desktop. A nonzero
// calendarOffset adds the Today button, shown only off the current month.
// The optional size ({width, height}) is the live card size and scale is
// the content scale: rectangles are computed at the unscaled card size
// w' = (w-32)/scale + 32 (the 16 px content slot padding on each side)
// and then mapped about the slot origin, so the mask and the scaled
// pixels agree. Without a size the default card size is used, and a
// number in the size slot keeps working as the legacy calendarOffset.
function interactiveRects(cardId, origin, size, scale, calendarOffset) {
    if (origin === null || origin === undefined || typeof origin !== "object") {
        return [];
    }
    if (cardId !== "music" && cardId !== "calendar") {
        return [];
    }
    var offset = calendarOffset;
    var cardSize = size;
    if (typeof size === "number") {
        offset = size;
        cardSize = null;
    }
    var fallback = DEFAULT_LAYOUT[cardId];
    var w = fallback.width;
    var h = fallback.height;
    if (cardSize !== null && cardSize !== undefined && typeof cardSize === "object") {
        if (typeof cardSize.width === "number" && isFinite(cardSize.width)) {
            w = cardSize.width;
        }
        if (typeof cardSize.height === "number" && isFinite(cardSize.height)) {
            h = cardSize.height;
        }
    }
    var s = 1;
    if (typeof scale === "number" && isFinite(scale) && scale > 0) {
        s = scale;
    }
    var wu = (w - 32) / s + 32;
    var hu = (h - 32) / s + 32;
    var rects = baseRects(cardId, wu, hu);
    var o = originXY(origin);
    var out = [];
    for (var i = 0; i < rects.length; i++) {
        var r = rects[i];
        out.push({
            x: o.x + 16 + (r.x - 16) * s,
            y: o.y + 16 + (r.y - 16) * s,
            width: r.width * s,
            height: r.height * s
        });
    }
    if (cardId === "calendar" && offset !== 0
            && offset !== undefined && offset !== null) {
        var today = baseTodayRect(wu);
        out.push({
            x: o.x + 16 + (today.x - 16) * s,
            y: o.y + 16 + (today.y - 16) * s,
            width: today.width * s,
            height: today.height * s
        });
    }
    return out;
}

// Keyboard focus for one plugin widget card: on-demand while the card is
// edited or when the service opts in with widgetKeyboard === true, so a
// click on the card gives its text fields key presses; every other card
// keeps the click-through behavior of today. Edit mode keeps its rule.
function pluginKeyboardFocus(editMode, widgetKeyboard) {
    if (editMode === true || widgetKeyboard === true) {
        return "ondemand";
    }
    return "none";
}

// Layer fallback for cards whose compositor grants no on-demand focus to
// a Bottom-layer surface: raise the typing card to Top while a text field
// inside it has focus (the service sets widgetTyping true), back to
// Bottom otherwise. Costs nothing when unused (default false).
function pluginLayer(widgetTyping) {
    if (widgetTyping === true) {
        return "top";
    }
    return "bottom";
}

// Input mask for one plugin widget card in surface coordinates: empty
// outside edit mode unless the plugin asks for clicks with
// widgetInteractive === true, the card rectangle when it does, and the
// card rectangle plus the edit controls in edit mode, whatever the flag.
function pluginMaskRects(editMode, interactive, liveRect) {
    if (liveRect === null || liveRect === undefined || typeof liveRect !== "object") {
        return [];
    }
    if (editMode === true) {
        return [{
            x: liveRect.x - 4,
            y: liveRect.y - 14,
            width: liveRect.width + 14,
            height: liveRect.height + 18
        }];
    }
    if (interactive === true) {
        return [liveRect];
    }
    return [];
}

function snap(value) {
    return Math.floor(value / 8 + 0.5) * 8;
}

function dragCard(card, grabDX, grabDY, pointerX, pointerY, areaWidth, areaHeight) {
    return clampPosition(
        snap(pointerX - grabDX),
        snap(pointerY - grabDY),
        card.width, card.height, areaWidth, areaHeight);
}

function clampPosition(x, y, cardWidth, cardHeight, areaWidth, areaHeight) {
    var maxX = areaWidth - cardWidth;
    var maxY = areaHeight - cardHeight;
    return {
        x: maxX < 0 ? 0 : Math.min(Math.max(x, 0), maxX),
        y: maxY < 0 ? 0 : Math.min(Math.max(y, 0), maxY)
    };
}

// Fit a saved size inside the usable area of its output without moving
// the card: first limited by the room right and below the position,
// then by the card limits. The minimum wins when the area is smaller.
function clampSize(cardId, width, height, x, y, areaW, areaH) {
    var limits = WidgetLimits.sizeLimits(cardId);
    var w = width;
    var h = height;
    if (typeof w !== "number" || !isFinite(w)) {
        w = limits.minWidth;
    }
    if (typeof h !== "number" || !isFinite(h)) {
        h = limits.minHeight;
    }
    w = Math.min(w, areaW - x);
    h = Math.min(h, areaH - y);
    w = Math.max(w, limits.minWidth);
    h = Math.max(h, limits.minHeight);
    return { width: w, height: h };
}

// One alignment candidate line: value is the card or area coordinate,
// kind is which card line it continues ("start", "center" or "end"),
// from/to is the span the guide draws over.
function guideCandidate(value, kind, from, to, isArea) {
    return { value: value, kind: kind, from: from, to: to, isArea: isArea };
}

// Snap a moving rect to nearby card and area lines. rect is the unsnapped
// {x, y, width, height}; active lists which card lines may snap per axis
// ("start", "center", "end"); others holds the peer rectangles in the
// same coordinates; area is the usable {width, height}; threshold is the
// snap distance in px. Returns {dx, dy, guides}: dx/dy move the active
// line onto the nearest candidate (0 when none is close) and guides draws
// one solid line per snapped axis. A guide spans the union of the aligned
// segments plus 24 px at each end, or the whole usable area for an area
// line. An exact tie (d === 0) holds the position without drawing.
function alignGuides(rect, active, others, area, threshold) {
    var kinds = ["start", "center", "end"];
    var rectLines = {
        x: [rect.x, rect.x + rect.width / 2, rect.x + rect.width],
        y: [rect.y, rect.y + rect.height / 2, rect.y + rect.height]
    };
    var rectSpan = {
        x: [rect.y, rect.y + rect.height],
        y: [rect.x, rect.x + rect.width]
    };
    var candidates = { x: [], y: [] };
    function pushCard(item) {
        candidates.x.push(guideCandidate(item.x, "start", item.y, item.y + item.height, false));
        candidates.x.push(guideCandidate(item.x + item.width / 2, "center", item.y, item.y + item.height, false));
        candidates.x.push(guideCandidate(item.x + item.width, "end", item.y, item.y + item.height, false));
        candidates.y.push(guideCandidate(item.y, "start", item.x, item.x + item.width, false));
        candidates.y.push(guideCandidate(item.y + item.height / 2, "center", item.x, item.x + item.width, false));
        candidates.y.push(guideCandidate(item.y + item.height, "end", item.x, item.x + item.width, false));
    }
    if (Array.isArray(others)) {
        for (var i = 0; i < others.length; i++) {
            if (others[i] !== null && typeof others[i] === "object") {
                pushCard(others[i]);
            }
        }
    }
    candidates.x.push(guideCandidate(0, "start", 0, area.height, true));
    candidates.x.push(guideCandidate(area.width / 2, "center", 0, area.height, true));
    candidates.x.push(guideCandidate(area.width, "end", 0, area.height, true));
    candidates.y.push(guideCandidate(0, "start", 0, area.width, true));
    candidates.y.push(guideCandidate(area.height / 2, "center", 0, area.width, true));
    candidates.y.push(guideCandidate(area.height, "end", 0, area.width, true));
    var out = { dx: 0, dy: 0, guides: [] };
    var axes = ["x", "y"];
    for (var a = 0; a < axes.length; a++) {
        var axis = axes[a];
        var wanted = active !== null && typeof active === "object" && Array.isArray(active[axis]) ? active[axis] : [];
        var best = null;
        for (var k = 0; k < kinds.length; k++) {
            if (wanted.indexOf(kinds[k]) === -1) {
                continue;
            }
            var line = rectLines[axis][k];
            for (var c = 0; c < candidates[axis].length; c++) {
                var cand = candidates[axis][c];
                if (cand.kind !== kinds[k]) {
                    continue;
                }
                var d = cand.value - line;
                if (d > threshold || d < -threshold) {
                    continue;
                }
                if (best === null || Math.abs(d) < Math.abs(best.d)) {
                    best = { d: d, cand: cand, span: rectSpan[axis] };
                }
            }
        }
        if (best !== null && best.d !== 0) {
            var from = best.cand.from;
            var to = best.cand.to;
            if (!best.cand.isArea) {
                from = Math.min(from, best.span[0]) - 24;
                to = Math.max(to, best.span[1]) + 24;
            }
            if (axis === "x") {
                out.dx = best.d;
                out.guides.push({ orientation: "v", pos: best.cand.value, from: from, to: to });
            } else {
                out.dy = best.d;
                out.guides.push({ orientation: "h", pos: best.cand.value, from: from, to: to });
            }
        }
    }
    return out;
}

// Card settings popover rectangle: under the card and left-aligned
// with it, above it when there is no room below, clamped inside the
// area. above tells which side won; when neither side fits the popover
// is clamped below.
function popoverPlacement(card, popoverSize, area) {
    var x = Math.min(Math.max(card.x, 0), Math.max(area.width - popoverSize.width, 0));
    var below = card.y + card.height + 8;
    if (below + popoverSize.height <= area.height) {
        return { x: x, y: below, above: false };
    }
    var abovePos = card.y - 8 - popoverSize.height;
    if (abovePos >= 0) {
        return { x: x, y: abovePos, above: true };
    }
    return { x: x, y: Math.max(Math.min(below, area.height - popoverSize.height), 0), above: false };
}

// Grow or shrink a card from its right edge, bottom edge or corner.
// The top-left corner stays fixed; each touched dimension snaps to
// 8 px and the result fits the area through clampSize.
function resizeCard(card, edge, dx, dy, area) {
    var w = card.width;
    var h = card.height;
    if (edge === "right" || edge === "corner") {
        w = snap(card.width + dx);
    }
    if (edge === "bottom" || edge === "corner") {
        h = snap(card.height + dy);
    }
    return clampSize(card.id, w, h, card.x, card.y, area.width, area.height);
}

function usablePosition(globalX, globalY, screen, insets, cardWidth, cardHeight) {
    const left = typeof insets.left === "number" ? insets.left : 0;
    const top = typeof insets.top === "number" ? insets.top : 0;
    const right = typeof insets.right === "number" ? insets.right : 0;
    const bottom = typeof insets.bottom === "number" ? insets.bottom : 0;
    return clampPosition(
        snap(globalX - screen.x - left),
        snap(globalY - screen.y - top),
        cardWidth, cardHeight,
        screen.width - left - right, screen.height - top - bottom);
}

function dropPlacement(globalX, globalY, grabDX, grabDY, screen, insets, cardWidth, cardHeight) {
    return usablePosition(globalX - grabDX, globalY - grabDY, screen, insets, cardWidth, cardHeight);
}

// Keep card coordinates aligned with the compositor's configured surface
// size so toggling edit mode never clips cards during a resize roundtrip.
function effectiveOffset(editMode, surfaceConfigured, normalOffset) {
    const useEditCoords = editMode ? surfaceConfigured : !surfaceConfigured;
    return useEditCoords ? 0 : normalOffset;
}

function screenAt(globalX, globalY, screens) {
    if (!isScreenList(screens)) {
        return null;
    }
    for (var i = 0; i < screens.length; i++) {
        var s = screens[i];
        if (!s || typeof s.x !== "number" || typeof s.y !== "number"
                || typeof s.width !== "number" || typeof s.height !== "number") {
            continue;
        }
        if (globalX >= s.x && globalX < s.x + s.width
                && globalY >= s.y && globalY < s.y + s.height) {
            return s;
        }
    }
    return null;
}

function placement(entry, id, screens, defaultMonitor) {
    if (!entry || typeof entry !== "object") {
        return null;
    }
    var monitor = typeof entry.monitor === "string" ? entry.monitor : "";
    var screen = monitor !== ""
        ? widgetScreen(screens, monitor)
        : widgetScreen(screens, defaultMonitor);
    if (screen === null) {
        return null;
    }
    return { screen: screen, x: entry.x, y: entry.y };
}

// Plugin cards can be added beyond the bottom of a crowded desktop.
function clampPluginPlacement(placed, size, insets) {
    var screen = placed.screen;
    var point = clampPosition(placed.x, placed.y, size.width, size.height,
        screen.width - insets.left - insets.right,
        screen.height - insets.top - insets.bottom);
    return { screen: screen, x: point.x, y: point.y };
}

// Fit the rendered surface before grouping or allocating a layer window.
// Keep the saved layout intact when an output changes size.
function fitWidgetPlacement(cardId, placed, size, insets) {
    var screen = placed.screen;
    var areaW = screen.width - insets.left - insets.right;
    var areaH = screen.height - insets.top - insets.bottom;
    var limits = WidgetLimits.sizeLimits(cardId);
    var point = clampPosition(placed.x, placed.y, limits.minWidth, limits.minHeight, areaW, areaH);
    var fitted = clampSize(cardId, size.width, size.height, point.x, point.y, areaW, areaH);
    return { screen: screen, x: point.x, y: point.y, width: fitted.width, height: fitted.height };
}

// Card size a plugin widget declares. Apply the minimum and reject
// non-representable numbers; the output controls the maximum rendered size.
function widgetCardSize(width, height) {
    var w = typeof width === "number" && Number.isSafeInteger(Math.round(width)) ? Math.round(width) : 320;
    var h = typeof height === "number" && Number.isSafeInteger(Math.round(height)) ? Math.round(height) : 200;
    return { width: Math.max(w, WidgetLimits.PLUGIN_SIZE_LIMITS.minWidth),
        height: Math.max(h, WidgetLimits.PLUGIN_SIZE_LIMITS.minHeight) };
}

function groupByScreen(items) {
    var grouped = {};
    if (!Array.isArray(items)) {
        return grouped;
    }
    for (var i = 0; i < items.length; i++) {
        var item = items[i];
        if (!item || !item.screen) {
            continue;
        }
        // Plugin cards carry their own size; built-ins fall back to the
        // default layout. Anything else is skipped.
        var size = (typeof item.width === "number" && typeof item.height === "number")
            ? { width: item.width, height: item.height }
            : DEFAULT_LAYOUT[item.id];
        if (!size) {
            continue;
        }
        var key = item.screen.name;
        var card = { id: item.id, x: item.x, y: item.y, width: size.width, height: size.height };
        if (!grouped[key]) {
            grouped[key] = {
                cards: [],
                bounds: { x: card.x, y: card.y, width: card.width, height: card.height }
            };
        }
        grouped[key].cards.push(card);
        var bounds = grouped[key].bounds;
        var left = Math.min(bounds.x, card.x);
        var top = Math.min(bounds.y, card.y);
        var right = Math.max(bounds.x + bounds.width, card.x + card.width);
        var bottom = Math.max(bounds.y + bounds.height, card.y + card.height);
        grouped[key].bounds = { x: left, y: top, width: right - left, height: bottom - top };
    }
    return grouped;
}

// One merged card list for a single output: the placements whose screen
// is screenName, native cards first and each group in placement order.
// kind is "native" for CARD_IDS and "plugin" otherwise. Screen accepts a
// screen object or a bare name; every other card field is preserved.
function cardsForScreen(placements, screenName) {
    var out = [];
    if (!Array.isArray(placements) || typeof screenName !== "string") {
        return out;
    }
    for (var pass = 0; pass < 2; pass++) {
        for (var i = 0; i < placements.length; i++) {
            var card = placements[i];
            if (card === null || typeof card !== "object") {
                continue;
            }
            var screen = card.screen;
            var name = typeof screen === "string" ? screen
                : (screen && typeof screen.name === "string" ? screen.name : "");
            if (name !== screenName) {
                continue;
            }
            var isNative = CARD_IDS.indexOf(card.id) !== -1;
            if ((pass === 0) !== isNative) {
                continue;
            }
            out.push(Object.assign({}, card, { kind: isNative ? "native" : "plugin" }));
        }
    }
    return out;
}

// Union rectangle of card placements ({x, y, width, height}), or null
// for an empty or fully invalid list. A liveRect, when present, replaces
// the placement rectangle (the rectangle during a drag).
function groupBounds(cards) {
    if (!Array.isArray(cards) || cards.length === 0) {
        return null;
    }
    var started = false;
    var left = 0;
    var top = 0;
    var right = 0;
    var bottom = 0;
    for (var i = 0; i < cards.length; i++) {
        var card = cards[i];
        if (card === null || typeof card !== "object") {
            continue;
        }
        var rect = card.liveRect && typeof card.liveRect === "object" ? card.liveRect : card;
        if (typeof rect.x !== "number" || !isFinite(rect.x)
                || typeof rect.y !== "number" || !isFinite(rect.y)
                || typeof rect.width !== "number" || !isFinite(rect.width)
                || typeof rect.height !== "number" || !isFinite(rect.height)) {
            continue;
        }
        if (!started) {
            left = rect.x;
            top = rect.y;
            right = rect.x + rect.width;
            bottom = rect.y + rect.height;
            started = true;
            continue;
        }
        left = Math.min(left, rect.x);
        top = Math.min(top, rect.y);
        right = Math.max(right, rect.x + rect.width);
        bottom = Math.max(bottom, rect.y + rect.height);
    }
    if (!started) {
        return null;
    }
    return { x: left, y: top, width: right - left, height: bottom - top };
}

// Input mask rectangles for one merged desktop window, in the cards'
// own coordinate frame. Outside edit mode a native card contributes its
// interactiveRects (click-through everywhere else) and a plugin card its
// whole rectangle only when its id is in interactiveIds. In edit mode
// every card contributes its rectangle (liveRect first) extended upward
// by chipsHeight for the edit buttons row and by the outline margins.
function maskRects(cards, interactiveIds, editMode, chipsHeight) {
    var out = [];
    if (!Array.isArray(cards)) {
        return out;
    }
    var ids = Array.isArray(interactiveIds) ? interactiveIds : [];
    var chips = typeof chipsHeight === "number" && isFinite(chipsHeight) && chipsHeight > 0
        ? chipsHeight : 0;
    for (var i = 0; i < cards.length; i++) {
        var card = cards[i];
        if (card === null || typeof card !== "object") {
            continue;
        }
        var rect = card.liveRect && typeof card.liveRect === "object" ? card.liveRect : card;
        if (typeof rect.x !== "number" || !isFinite(rect.x)
                || typeof rect.y !== "number" || !isFinite(rect.y)
                || typeof rect.width !== "number" || !isFinite(rect.width)
                || typeof rect.height !== "number" || !isFinite(rect.height)) {
            continue;
        }
        if (editMode === true) {
            out.push({
                x: rect.x - 4,
                y: rect.y - chips,
                width: rect.width + 14,
                height: rect.height + chips + 4
            });
            continue;
        }
        if (card.kind === "native") {
            var controls = Array.isArray(card.interactiveRects) ? card.interactiveRects : [];
            for (var j = 0; j < controls.length; j++) {
                out.push(controls[j]);
            }
            continue;
        }
        if (ids.indexOf(card.id) !== -1) {
            out.push({ x: rect.x, y: rect.y, width: rect.width, height: rect.height });
        }
    }
    return out;
}

function visibleCards(flags) {
    if (flags === null || typeof flags !== "object") {
        return [];
    }
    if (flags.enabled !== true) {
        return [];
    }
    var out = [];
    for (var i = 0; i < CARD_IDS.length; i++) {
        if (flags[CARD_IDS[i]] === true) {
            out.push(CARD_IDS[i]);
        }
    }
    return out;
}

function widgetScreen(screens, monitor) {
    if (!isScreenList(screens) || screens.length === 0) {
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
