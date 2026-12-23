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
// sidebar is open, the target output hosts the sidebar and the card
// center is inside the panel.
function dockDropOrder(pos, size, targetName, hostName, area, edge, allIds, layout, sidebarOpen) {
    if (!sidebarOpen || targetName !== hostName) {
        return -1;
    }
    var zone = panelRect({ width: area.width, height: area.height }, edge, SIDEBAR_PANEL_WIDTH, SIDEBAR_MARGIN);
    if (!hitsDropZone({ x: pos.x, y: pos.y, width: size.width, height: size.height }, zone)) {
        return -1;
    }
    return nextDockOrder(allIds, layout);
}

// New order after moving the entry at from to index to (to clamped
// into range); an out-of-range from returns a copy unchanged. Used to
// preview a sidebar reorder and to persist it.
function moveIdTo(ids, from, to) {
    var out = Array.isArray(ids) ? ids.slice() : [];
    if (!Number.isInteger(from) || from < 0 || from >= out.length) {
        return out;
    }
    var target = !Number.isInteger(to) ? from : Math.max(0, Math.min(to, out.length - 1));
    if (target === from) {
        return out;
    }
    var moved = out.splice(from, 1)[0];
    out.splice(target, 0, moved);
    return out;
}

// Move id by dir slots, clamped; an unknown id returns a copy unchanged.
// The keyboard path (Alt+Up/Down on a sidebar pin button) uses this.
function moveId(ids, id, dir) {
    var out = Array.isArray(ids) ? ids.slice() : [];
    var from = out.indexOf(id);
    if (from < 0 || !Number.isInteger(dir) || dir === 0) {
        return out;
    }
    return moveIdTo(out, from, from + dir);
}

// Sequential dock_order entries for ids in display order, 1-based, so a
// reorder persists as one setKeys batch.
function dockOrderEntries(ids) {
    var out = [];
    if (!Array.isArray(ids)) {
        return out;
    }
    for (var i = 0; i < ids.length; i++) {
        out.push({ path: ["widgets", "layout", ids[i], "dock_order"], value: i + 1 });
    }
    return out;
}

// Config batch moving cardId back to the desktop at pos: the monitor and
// the rounded position are written, docked and dock_order are removed.
function undockEntries(cardId, monitor, pos) {
    var x = pos !== null && typeof pos === "object" && typeof pos.x === "number" && isFinite(pos.x)
        ? Math.round(pos.x) : 0;
    var y = pos !== null && typeof pos === "object" && typeof pos.y === "number" && isFinite(pos.y)
        ? Math.round(pos.y) : 0;
    return [
        { path: ["widgets", "layout", cardId, "monitor"], value: monitor },
        { path: ["widgets", "layout", cardId, "x"], value: x },
        { path: ["widgets", "layout", cardId, "y"], value: y },
        { path: ["widgets", "layout", cardId, "docked"], value: null },
        { path: ["widgets", "layout", cardId, "dock_order"], value: null }
    ];
}

// Config batch that docks newCardId at slot (0..shownIds.length) and
// rewrites sequential dock_order for all cards so it lands at that slot.
function insertDockOrderEntries(shownIds, newCardId, slot) {
    var list = Array.isArray(shownIds) ? shownIds.filter(function (id) { return id !== newCardId; }) : [];
    var idx = Number.isInteger(slot) ? Math.max(0, Math.min(slot, list.length)) : list.length;
    list.splice(idx, 0, newCardId);
    var entries = [{ path: ["widgets", "layout", newCardId, "docked"], value: true }];
    return entries.concat(dockOrderEntries(list));
}

// Insertion slot for a pointer at content height y over items with the
// given heights and spacing: 0 to n, where n appends at the end. Slot
// boundaries sit halfway through each gap, with the bottom edge of the
// last item ending its own slot.
function insertIndexAt(heights, spacing, y) {
    if (!Array.isArray(heights) || heights.length === 0) {
        return 0;
    }
    var gap = typeof spacing === "number" && isFinite(spacing) && spacing >= 0 ? spacing : 0;
    var end = 0;
    for (var i = 0; i < heights.length; i++) {
        var h = typeof heights[i] === "number" && isFinite(heights[i]) && heights[i] > 0
            ? heights[i] : 0;
        end += h;
        if (i < heights.length - 1) {
            if (y < end + gap / 2) {
                return i;
            }
        } else if (y < end) {
            return i;
        }
        end += gap;
    }
    return heights.length;
}

// Per-item y offsets previewing a move from slot from to slot to: the
// siblings between the slots shift by the dragged height plus spacing
// and the dragged item reports 0 (it follows the pointer instead).
// Anything invalid reports all zeros.
function reorderOffsets(heights, spacing, from, to) {
    var zeros = [];
    if (!Array.isArray(heights)) {
        return zeros;
    }
    for (var z = 0; z < heights.length; z++) {
        zeros.push(0);
    }
    if (!Number.isInteger(from) || !Number.isInteger(to)
            || from < 0 || from >= heights.length
            || to < 0 || to >= heights.length || from === to) {
        return zeros;
    }
    var gap = typeof spacing === "number" && isFinite(spacing) && spacing >= 0 ? spacing : 0;
    var starts = [];
    var acc = 0;
    for (var i = 0; i < heights.length; i++) {
        var h = typeof heights[i] === "number" && isFinite(heights[i]) && heights[i] > 0
            ? heights[i] : 0;
        starts.push(acc);
        acc += h + gap;
    }
    var order = [];
    for (var k = 0; k < heights.length; k++) {
        order.push(k);
    }
    var moved = order.splice(from, 1)[0];
    order.splice(to, 0, moved);
    var offsets = [];
    var cursor = 0;
    var tops = [];
    for (var t = 0; t < order.length; t++) {
        tops[order[t]] = cursor;
        var th = typeof heights[order[t]] === "number" && isFinite(heights[order[t]])
            && heights[order[t]] > 0 ? heights[order[t]] : 0;
        cursor += th + gap;
    }
    for (var m = 0; m < heights.length; m++) {
        offsets.push(m === from ? 0 : tops[m] - starts[m]);
    }
    return offsets;
}

// Per-item y offsets previewing an external card insertion at slot:
// items at index >= slot shift down by incomingHeight + spacing.
function insertOffsets(heights, spacing, slot, incomingHeight) {
    var out = [];
    if (!Array.isArray(heights)) {
        return out;
    }
    var gap = typeof spacing === "number" && isFinite(spacing) && spacing >= 0 ? spacing : 0;
    var h = typeof incomingHeight === "number" && isFinite(incomingHeight) && incomingHeight > 0
        ? incomingHeight : 0;
    var shift = Number.isInteger(slot) && slot >= 0 && slot <= heights.length && h > 0 ? h + gap : 0;
    for (var i = 0; i < heights.length; i++) {
        out.push(shift > 0 && i >= slot ? shift : 0);
    }
    return out;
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
