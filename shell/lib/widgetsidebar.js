.pragma library
.import "widgets.js" as WidgetsLogic

// Pure sidebar geometry and docking helpers for the widget sidebar.
// No compositor access; tested by tst_widgetsidebar.qml.
// Coordinates work in usable-area space (origin at the top-left of the
// area inside the bar and frame insets), the same space as
// widgets.layout.<id>.x|y and clampPosition.

// Width of the drop-zone strip in edit mode, in px.
var DROP_ZONE_WIDTH = 96;
// Content width of a card inside the sidebar, in px.
var SIDEBAR_CONTENT_WIDTH = 344;
// Full panel width including the 16 px inner padding on each side.
var SIDEBAR_PANEL_WIDTH = 376;
// Gap between the panel and the usable-area edge, in px.
var SIDEBAR_MARGIN = 16;

function normalizedEdge(edge) {
    return edge === "left" ? "left" : "right";
}

function zoneWidth(width) {
    return typeof width === "number" && isFinite(width) && width > 0 ? width : DROP_ZONE_WIDTH;
}

// Vertical strip on the sidebar edge over the full usable height.
function dropZone(area, edge, width) {
    var w = zoneWidth(width);
    var side = normalizedEdge(edge);
    if (side === "left") {
        return { x: 0, y: 0, width: w, height: area.height };
    }
    return { x: area.width - w, y: 0, width: w, height: area.height };
}

// True when the center of card {x, y, width, height} is inside zone.
function hitsDropZone(card, zone) {
    var cx = card.x + card.width / 2;
    var cy = card.y + card.height / 2;
    return cx >= zone.x && cx <= zone.x + zone.width
        && cy >= zone.y && cy <= zone.y + zone.height;
}

function isDockedEntry(entry) {
    return entry !== null && typeof entry === "object" && entry.docked === true;
}

// dock_order in config JSON, dockOrder in the parsed Config.widgetLayout;
// both spellings count so QML callers can pass either shape.
function dockOrderOf(entry) {
    if (entry === null || typeof entry !== "object") {
        return 0;
    }
    var raw = entry.dock_order !== undefined ? entry.dock_order : entry.dockOrder;
    return Number.isInteger(raw) && raw >= 0 && raw <= 999 ? raw : 0;
}

// Ids docked in the sidebar, sorted by dock order ascending with ties
// broken by input order (older cards first).
function dockedIds(ids, layout) {
    var out = [];
    for (var i = 0; i < ids.length; i++) {
        if (isDockedEntry(layout[ids[i]])) {
            out.push({ id: ids[i], order: dockOrderOf(layout[ids[i]]), index: i });
        }
    }
    out.sort(function (a, b) {
        if (a.order !== b.order) {
            return a.order - b.order;
        }
        return a.index - b.index;
    });
    var sorted = [];
    for (var j = 0; j < out.length; j++) {
        sorted.push(out[j].id);
    }
    return sorted;
}

// Ids shown on the desktop, in input order.
function desktopIds(ids, layout) {
    var out = [];
    for (var i = 0; i < ids.length; i++) {
        if (!isDockedEntry(layout ? layout[ids[i]] : undefined)) {
            out.push(ids[i]);
        }
    }
    return out;
}

// Highest dock order among docked cards plus one (1 when none,
// capped at 999 so a new card lands at the bottom).
function nextDockOrder(ids, layout) {
    var highest = 0;
    var found = false;
    for (var i = 0; i < ids.length; i++) {
        var entry = layout ? layout[ids[i]] : undefined;
        if (isDockedEntry(entry)) {
            var order = dockOrderOf(entry);
            if (!found || order > highest) {
                highest = order;
                found = true;
            }
        }
    }
    if (!found) {
        return 1;
    }
    return Math.min(highest + 1, 999);
}

// Panel rectangle inside the usable area: 16 px from the area edge on
// every side, so the height is area.height minus twice the margin.
// panelWidth is the full 376 px, margin the 16 px gap to the area edge.
function panelRect(area, edge, panelWidth, margin) {
    var w = typeof panelWidth === "number" && isFinite(panelWidth) && panelWidth > 0
        ? panelWidth : SIDEBAR_PANEL_WIDTH;
    var m = typeof margin === "number" && isFinite(margin) && margin >= 0 ? margin : SIDEBAR_MARGIN;
    var height = Math.max(0, area.height - 2 * m);
    if (normalizedEdge(edge) === "left") {
        return { x: m, y: m, width: w, height: height };
    }
    return { x: area.width - m - w, y: m, width: w, height: height };
}

function contentWidthOf(contentWidth) {
    return typeof contentWidth === "number" && isFinite(contentWidth) && contentWidth > 0
        ? contentWidth : SIDEBAR_CONTENT_WIDTH;
}

// Dock order for a drop released at pos with size on the target output,
// or -1 when the drop saves a position instead. Docks only when the
// target output hosts the sidebar and the card center is in the strip.
function dockDropOrder(pos, size, targetName, hostName, area, edge, allIds, layout) {
    if (targetName !== hostName) {
        return -1;
    }
    var zone = dropZone({ width: area.width, height: area.height }, edge, 96);
    if (!hitsDropZone({ x: pos.x, y: pos.y, width: size.width, height: size.height }, zone)) {
        return -1;
    }
    return nextDockOrder(allIds, layout);
}

// Card size inside the sidebar: content width 344 at the saved height,
// passed through clampSize so only the card limits apply. A missing or
// non-numeric saved height falls back to the built-in default, or to the
// default plugin card height for a plugin card.
function sidebarCardSize(cardId, savedHeight, contentWidth) {
    var cw = contentWidthOf(contentWidth);
    var height = savedHeight;
    if (typeof height !== "number" || !isFinite(height)) {
        var fallback = WidgetsLogic.DEFAULT_LAYOUT[cardId];
        height = fallback !== undefined
            ? fallback.height
            : WidgetsLogic.widgetCardSize(undefined, undefined).height;
    }
    var fitted = WidgetsLogic.clampSize(cardId, cw, height, 0, 0, cw, 99999);
    return { width: fitted.width, height: fitted.height };
}
