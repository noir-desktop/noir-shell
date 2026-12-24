.pragma library
.import "plugins.js" as Plugins

var EDGES = ["top", "bottom", "left", "right"];
var GROUPS = ["leading", "center", "trailing"];

var ITEM_IDS = [
  "launcher",
  "workspaces",
  "media",
  "clock",
  "metrics",
  "tray",
  "wallpaper",
  "brightness",
  "wifi",
  "battery",
  "bluetooth",
  "audio",
  "weather",
  "notifications",
  "updates",
  "sidebar",
  "plugins",
  "settings",
  "session"
];

function cloneGroups(src) {
  return {
    leading: src.leading.slice(),
    center: src.center.slice(),
    trailing: src.trailing.slice()
  };
}

function defaultSingleLayout() {
  return {
    leading: ["launcher", "workspaces", "media"],
    center: ["clock"],
    trailing: [
      "metrics", "tray", "wallpaper",
      "brightness", "wifi", "battery", "bluetooth", "audio",
      "weather", "notifications", "updates", "sidebar", "plugins", "settings", "session"
    ]
  };
}

function defaultFourLayout() {
  return {
    top: {
      leading: ["launcher", "workspaces"],
      center: ["clock"],
      trailing: ["brightness", "bluetooth", "wifi", "battery", "audio", "weather", "notifications", "sidebar"]
    },
    bottom: {
      leading: ["settings", "wallpaper", "metrics"],
      center: [],
      trailing: ["plugins", "updates", "session"]
    },
    left: {
      leading: ["media"],
      center: [],
      trailing: []
    },
    right: {
      leading: ["tray"],
      center: [],
      trailing: []
    }
  };
}

function isKnownItem(itemId) {
  return typeof itemId === "string" && (ITEM_IDS.indexOf(itemId) !== -1 || itemId === "ai" || Plugins.isLocalId(itemId));
}

function collectGroupItems(rawGroup, seen) {
  var result = [];
  if (!Array.isArray(rawGroup)) {
    return result;
  }
  for (var i = 0; i < rawGroup.length; i++) {
    var id = rawGroup[i] === "ai" ? "local.ai-usage" : rawGroup[i];
    if (isKnownItem(id) && !seen[id]) {
      seen[id] = true;
      result.push(id);
    }
  }
  return result;
}

function filterEnabledBarItems(items, enabledLocalIds) {
  if (!Array.isArray(items)) {
    return [];
  }
  var enabled = Array.isArray(enabledLocalIds) ? enabledLocalIds : [];
  return items.filter(function (id) {
    return !Plugins.isLocalId(id) || enabled.indexOf(id) !== -1;
  });
}

function normalizeSingleLayout(raw, localIds) {
  var defaults = defaultSingleLayout();
  var out = { leading: [], center: [], trailing: [] };
  var seen = {};
  var source = raw && typeof raw === "object" ? raw : {};

  for (var g = 0; g < GROUPS.length; g++) {
    var group = GROUPS[g];
    out[group] = collectGroupItems(source[group], seen);
  }

  for (var g2 = 0; g2 < GROUPS.length; g2++) {
    var defGroup = GROUPS[g2];
    var defList = defaults[defGroup];
    for (var i = 0; i < defList.length; i++) {
      var id = defList[i];
      if (!seen[id]) {
        seen[id] = true;
        out[defGroup].push(id);
      }
    }
  }
  if (Array.isArray(localIds)) expandPluginSlot([out], seen, localIds);
  return out;
}

function normalizeFourLayout(raw, localIds) {
  var defaults = defaultFourLayout();
  var out = {};
  var seen = {};
  var source = raw && typeof raw === "object" ? raw : {};

  for (var e = 0; e < EDGES.length; e++) {
    var edge = EDGES[e];
    var rawEdge = source[edge] && typeof source[edge] === "object" ? source[edge] : {};
    out[edge] = { leading: [], center: [], trailing: [] };
    for (var g = 0; g < GROUPS.length; g++) {
      var group = GROUPS[g];
      out[edge][group] = collectGroupItems(rawEdge[group], seen);
    }
  }

  for (var e2 = 0; e2 < EDGES.length; e2++) {
    var defEdge = EDGES[e2];
    for (var g2 = 0; g2 < GROUPS.length; g2++) {
      var defGroup = GROUPS[g2];
      var defList = defaults[defEdge][defGroup];
      for (var i = 0; i < defList.length; i++) {
        var id = defList[i];
        if (!seen[id]) {
          seen[id] = true;
          out[defEdge][defGroup].push(id);
        }
      }
    }
  }
  if (Array.isArray(localIds)) expandPluginSlot(EDGES.map(edge => out[edge]), seen, localIds);
  return out;
}

// Keep explicitly positioned local IDs, including disabled/uninstalled ones.
// Only newly discovered plugins inherit the previous aggregate slot position.
function expandPluginSlot(containers, seen, localIds) {
  const missing = [];
  for (const id of localIds) {
    if (Plugins.isLocalId(id) && !seen[id]) {
      seen[id] = true;
      missing.push(id);
    }
  }
  for (const container of containers) {
    for (const group of GROUPS) {
      const index = container[group].indexOf("plugins");
      if (index !== -1) {
        container[group].splice(index, 1, ...missing);
        return;
      }
    }
  }
}

// One item layout shape: bar.items.<edge>.<group>. A partial shape takes
// the missing edges from the legacy keys first (bar.items.four.<edge>, or
// bar.items.single on the single edge), then from the defaults
// (defaultSingleLayout on the single edge when the effective legacy layout
// is single, else defaultFourLayout). Built-in ids absent from every edge
// are appended to the default group of their default edge.
function emptyGroups() {
  return { leading: [], center: [], trailing: [] };
}

function singleEdgeDefaults(singleEdge) {
  var out = {};
  for (var e = 0; e < EDGES.length; e++) {
    out[EDGES[e]] = EDGES[e] === singleEdge ? defaultSingleLayout() : emptyGroups();
  }
  return out;
}

function normalizeBarItems(raw, legacy, localIds) {
  var settings = legacy && typeof legacy === "object" ? legacy : {};
  var singleEdge = EDGES.indexOf(settings.singleEdge) !== -1 ? settings.singleEdge : "bottom";
  var effLayout = settings.layout === "four" ? "four" : "single";
  var defaults = effLayout === "four" ? defaultFourLayout() : singleEdgeDefaults(singleEdge);
  var rawEdges = raw && typeof raw === "object" && !Array.isArray(raw) ? raw : {};
  var singleRaw = settings.single && typeof settings.single === "object" ? settings.single : null;
  var fourRaw = settings.four && typeof settings.four === "object" ? settings.four : null;

  var out = {};
  var seen = {};
  for (var e = 0; e < EDGES.length; e++) {
    var edge = EDGES[e];
    var source = null;
    if (rawEdges[edge] && typeof rawEdges[edge] === "object" && !Array.isArray(rawEdges[edge])) {
      source = rawEdges[edge];
    } else if (edge === singleEdge && singleRaw) {
      source = singleRaw;
    } else if (fourRaw && fourRaw[edge] && typeof fourRaw[edge] === "object") {
      source = fourRaw[edge];
    } else {
      source = {};
    }
    out[edge] = { leading: [], center: [], trailing: [] };
    for (var g = 0; g < GROUPS.length; g++) {
      var group = GROUPS[g];
      out[edge][group] = collectGroupItems(source[group], seen);
    }
  }

  for (var e2 = 0; e2 < EDGES.length; e2++) {
    var defEdge = EDGES[e2];
    for (var g2 = 0; g2 < GROUPS.length; g2++) {
      var defGroup = GROUPS[g2];
      var defList = defaults[defEdge][defGroup];
      for (var i = 0; i < defList.length; i++) {
        var id = defList[i];
        if (!seen[id]) {
          seen[id] = true;
          out[defEdge][defGroup].push(id);
        }
      }
    }
  }
  if (Array.isArray(localIds)) {
    expandPluginSlot(EDGES.map(edge => out[edge]), seen, localIds);
  }
  return out;
}

function normalizeBarItemsWithPlugins(items, localIds) {
  var cloned = {};
  for (var e = 0; e < EDGES.length; e++) {
    cloned[EDGES[e]] = cloneGroups((items || {})[EDGES[e]] || emptyGroups());
  }
  var seen = {};
  for (var s = 0; s < EDGES.length; s++) {
    for (var g = 0; g < GROUPS.length; g++) {
      var list = cloned[EDGES[s]][GROUPS[g]];
      for (var i = 0; i < list.length; i++) {
        seen[list[i]] = true;
      }
    }
  }
  if (Array.isArray(localIds)) {
    expandPluginSlot(EDGES.map(edge => cloned[edge]), seen, localIds);
  }
  return cloned;
}

function moveInGroupContainers(containers, targetContainerKey, itemId, targetGroup, targetIndex) {
  if (!isKnownItem(itemId) || GROUPS.indexOf(targetGroup) === -1 || !containers[targetContainerKey]) {
    return containers;
  }

  var srcContainerKey = null;
  var srcGroup = null;
  var srcIndex = -1;

  var keys = Object.keys(containers);
  for (var k = 0; k < keys.length; k++) {
    var cKey = keys[k];
    for (var g = 0; g < GROUPS.length; g++) {
      var grp = GROUPS[g];
      var idx = containers[cKey][grp].indexOf(itemId);
      if (idx !== -1) {
        srcContainerKey = cKey;
        srcGroup = grp;
        srcIndex = idx;
        containers[cKey][grp].splice(idx, 1);
        break;
      }
    }
    if (srcIndex !== -1) {
      break;
    }
  }

  var insertAt = Number(targetIndex);
  if (!isFinite(insertAt)) {
    insertAt = containers[targetContainerKey][targetGroup].length;
  }
  if (srcContainerKey === targetContainerKey && srcGroup === targetGroup && srcIndex !== -1 && srcIndex < insertAt) {
    insertAt -= 1;
  }
  var destList = containers[targetContainerKey][targetGroup];
  insertAt = Math.max(0, Math.min(destList.length, Math.round(insertAt)));
  destList.splice(insertAt, 0, itemId);
  return containers;
}

function moveItemFour(layout, itemId, targetEdge, targetGroup, targetIndex) {
  var norm = normalizeFourLayout(layout, []);
  var cloned = {};
  for (var e = 0; e < EDGES.length; e++) {
    cloned[EDGES[e]] = cloneGroups(norm[EDGES[e]]);
  }
  if (EDGES.indexOf(targetEdge) === -1) {
    return cloned;
  }
  return moveInGroupContainers(cloned, targetEdge, itemId, targetGroup, targetIndex);
}

// Hide and show: the item stays in its layout group; the board draws hidden
// ids only in the tray. An unknown id is rejected with both inputs unchanged.
function hideItem(layout, hidden, itemId) {
  var kept = normalizeHiddenItems(hidden);
  if (!isKnownItem(itemId)) {
    return { ok: false, layout: cloneItems(layout), hidden: kept };
  }
  var id = itemId === "ai" ? "local.ai-usage" : itemId;
  if (kept.indexOf(id) === -1) {
    kept.push(id);
  }
  return { ok: true, layout: cloneItems(layout), hidden: kept };
}

function showItem(layout, hidden, itemId) {
  var kept = normalizeHiddenItems(hidden);
  if (!isKnownItem(itemId)) {
    return { ok: false, layout: cloneItems(layout), hidden: kept };
  }
  var id = itemId === "ai" ? "local.ai-usage" : itemId;
  var at = kept.indexOf(id);
  if (at !== -1) {
    kept.splice(at, 1);
  }
  return { ok: true, layout: cloneItems(layout), hidden: kept };
}

function locateItem(layout, itemId) {
  for (var e = 0; e < EDGES.length; e++) {
    var entry = layout && layout[EDGES[e]];
    if (!entry) {
      continue;
    }
    for (var g = 0; g < GROUPS.length; g++) {
      var list = entry[GROUPS[g]] || [];
      var index = list.indexOf(itemId);
      if (index !== -1) {
        return { edge: EDGES[e], group: GROUPS[g], index: index };
      }
    }
  }
  return null;
}

// One arrow-key step inside one edge: past the end of leading or center it
// enters the next group at index 0, past the start it enters the previous
// group at its end; at the outer ends there is no target (null).
function stepTarget(groups, group, index, forward) {
  var order = GROUPS;
  var gi = order.indexOf(group);
  var list = (groups && groups[group]) || [];
  if (forward) {
    if (index + 1 < list.length) {
      return { group: group, index: index + 1 };
    }
    if (gi + 1 < order.length) {
      return { group: order[gi + 1], index: 0 };
    }
    return null;
  }
  if (index - 1 >= 0) {
    return { group: group, index: index - 1 };
  }
  if (gi - 1 >= 0) {
    var prev = (groups && groups[order[gi - 1]]) || [];
    return { group: order[gi - 1], index: prev.length };
  }
  return null;
}

// Arrow-key move for the board: on a horizontal bar left and right step
// inside and across groups while up and down jump to the other horizontal
// bar; on a vertical bar up and down step while left and right jump to the
// other vertical bar (leading is the top zone). The Hidden tray is never
// reached by an arrow key. Returns { ok, layout }; unknown ids, bad
// directions and outer ends return ok false with the layout unchanged.
function stepItem(layout, edge, itemId, direction) {
  var next = cloneItems(layout);
  if (!isKnownItem(itemId)) {
    return { ok: false, layout: next };
  }
  var found = locateItem(next, itemId);
  if (!found) {
    return { ok: false, layout: next };
  }
  var horizontal = found.edge === "top" || found.edge === "bottom";
  var dir = String(direction);
  var stepping = (horizontal && (dir === "left" || dir === "right"))
    || (!horizontal && (dir === "up" || dir === "down"));
  if (stepping) {
    var forward = dir === "right" || dir === "down";
    var target = stepTarget(next[found.edge], found.group, found.index, forward);
    if (!target) {
      return { ok: false, layout: next };
    }
    if (target.group === found.group) {
      // Same group: splice in place (moveInGroupContainers would adjust the
      // index back onto the item itself).
      var list = next[found.edge][found.group];
      list.splice(found.index, 1);
      list.splice(target.index, 0, itemId);
    } else {
      moveInGroupContainers(next, found.edge, itemId, target.group, target.index);
    }
    return { ok: true, layout: next };
  }
  var other = null;
  if (horizontal && (dir === "up" || dir === "down")) {
    other = found.edge === "top" ? "bottom" : "top";
  } else if (!horizontal && (dir === "left" || dir === "right")) {
    other = found.edge === "left" ? "right" : "left";
  }
  if (!other) {
    return { ok: false, layout: next };
  }
  var dest = (next[other] && next[other][found.group]) || [];
  moveInGroupContainers(next, other, itemId, found.group, Math.min(found.index, dest.length));
  return { ok: true, layout: next };
}

// Per-edge lookup: the bar on edge owns the item when one of its groups
// lists the id. There is no layout branch; every bar reads its own edge.
function barOwnsItem(edge, itemId, items) {
  var entry = items && items[edge];
  if (!entry) {
    return false;
  }
  for (var g = 0; g < GROUPS.length; g++) {
    if (entry[GROUPS[g]] && entry[GROUPS[g]].indexOf(itemId) !== -1) {
      return true;
    }
  }
  return false;
}

function findItemEdge(layout, itemId) {
  for (var e = 0; e < EDGES.length; e++) {
    var entry = layout && layout[EDGES[e]];
    if (!entry) {
      continue;
    }
    for (var g = 0; g < GROUPS.length; g++) {
      if (entry[GROUPS[g]] && entry[GROUPS[g]].indexOf(itemId) !== -1) {
        return EDGES[e];
      }
    }
  }
  return null;
}

function cloneItems(layout) {
  var out = {};
  for (var e = 0; e < EDGES.length; e++) {
    out[EDGES[e]] = cloneGroups((layout && layout[EDGES[e]]) || emptyGroups());
  }
  return out;
}

// Move an item between zones, bars and groups on any layout, including
// edges whose bar is hidden (the items stay in config). Returns
// { ok, layout }; an unknown id or an invalid target returns ok false
// with the input layout unchanged.
function moveItem(layout, itemId, target) {
  var next = cloneItems(layout);
  if (!isKnownItem(itemId) || findItemEdge(next, itemId) === null) {
    return { ok: false, layout: next };
  }
  var edge = target && target.edge;
  var group = target && target.group;
  if (EDGES.indexOf(edge) === -1 || GROUPS.indexOf(group) === -1 || !next[edge]) {
    return { ok: false, layout: next };
  }
  moveInGroupContainers(next, edge, itemId, group, target && target.index);
  return { ok: true, layout: next };
}

// Insert index for a drop at x, y over the zone chips: the first chip
// whose midpoint sits past the point (vertical zones compare y).
function zoneIndexAt(chipRects, x, y, vertical) {
  var list = Array.isArray(chipRects) ? chipRects : [];
  var point = vertical ? Number(y) || 0 : Number(x) || 0;
  for (var i = 0; i < list.length; i++) {
    var rect = list[i] || {};
    var mid = vertical
      ? (Number(rect.y) || 0) + (Number(rect.height) || 0) / 2
      : (Number(rect.x) || 0) + (Number(rect.width) || 0) / 2;
    if (point < mid) {
      return i;
    }
  }
  return list.length;
}

// One { path, value } entry per edge and group (12 entries) for Config.setKeys.
function boardEntries(layout) {
  var entries = [];
  var source = layout || {};
  for (var e = 0; e < EDGES.length; e++) {
    var edge = EDGES[e];
    for (var g = 0; g < GROUPS.length; g++) {
      var group = GROUPS[g];
      var list = source[edge] && Array.isArray(source[edge][group]) ? source[edge][group].slice() : [];
      entries.push({ path: ["bar", "items", edge, group], value: list });
    }
  }
  return entries;
}

function selectGroupOnBar(bar, pointerPos) {
  var barStart = bar.vertical ? bar.y : bar.x;
  var barSpan = Math.max(1, bar.vertical ? bar.height : bar.width);
  var groups = bar.groups || {};

  function groupCenter(name, fallbackRatio) {
    var g = groups[name];
    if (g && g.items && g.items.length > 0) {
      return bar.vertical ? (g.y + g.height / 2) : (g.x + g.width / 2);
    }
    return barStart + barSpan * fallbackRatio;
  }

  var leadingCenter = groupCenter("leading", 0.16);
  var centerCenter = groupCenter("center", 0.50);
  var trailingCenter = groupCenter("trailing", 0.84);

  var split1 = (leadingCenter + centerCenter) / 2;
  var split2 = (centerCenter + trailingCenter) / 2;

  if (pointerPos < split1) {
    return "leading";
  }
  if (pointerPos < split2) {
    return "center";
  }
  return "trailing";
}

function computeIndicator(bar, groupObj, groupName, insertIndex) {
  var items = groupObj && groupObj.items ? groupObj.items : [];
  var thickness = 2;
  var crossPad = 6;
  var mainPos;

  if (items.length === 0) {
    var barStart = bar.vertical ? bar.y : bar.x;
    var barSpan = bar.vertical ? bar.height : bar.width;
    if (groupName === "leading") {
      mainPos = barStart + 14;
    } else if (groupName === "center") {
      mainPos = barStart + barSpan / 2;
    } else {
      mainPos = barStart + barSpan - 14;
    }
  } else if (insertIndex <= 0) {
    var first = items[0];
    mainPos = (bar.vertical ? first.y : first.x) - 3;
  } else if (insertIndex >= items.length) {
    var last = items[items.length - 1];
    mainPos = (bar.vertical ? (last.y + last.height) : (last.x + last.width)) + 3;
  } else {
    var prev = items[insertIndex - 1];
    var next = items[insertIndex];
    var prevEnd = bar.vertical ? (prev.y + prev.height) : (prev.x + prev.width);
    var nextStart = bar.vertical ? next.y : next.x;
    mainPos = (prevEnd + nextStart) / 2;
  }

  if (bar.vertical) {
    return {
      x: bar.x + crossPad,
      y: Math.round(mainPos - thickness / 2),
      width: Math.max(8, bar.width - crossPad * 2),
      height: thickness
    };
  }
  return {
    x: Math.round(mainPos - thickness / 2),
    y: bar.y + crossPad,
    width: thickness,
    height: Math.max(8, bar.height - crossPad * 2)
  };
}

function hitTestTarget(params) {
  var px = Number(params && params.pointerX);
  var py = Number(params && params.pointerY);
  var bars = (params && params.bars) || [];
  var tolerance = Number(params && params.tolerance);
  if (!isFinite(tolerance)) {
    tolerance = 24;
  }

  var bestBar = null;
  var bestDist = Infinity;

  for (var i = 0; i < bars.length; i++) {
    var b = bars[i];
    var dx = px < b.x ? (b.x - px) : (px > b.x + b.width ? (px - (b.x + b.width)) : 0);
    var dy = py < b.y ? (b.y - py) : (py > b.y + b.height ? (py - (b.y + b.height)) : 0);
    var dist = Math.max(dx, dy);
    if (dist <= tolerance && dist < bestDist) {
      bestDist = dist;
      bestBar = b;
    }
  }

  if (!bestBar) {
    return null;
  }

  var pointerPos = bestBar.vertical ? py : px;
  var groupName = selectGroupOnBar(bestBar, pointerPos);
  var groupObj = (bestBar.groups && bestBar.groups[groupName]) || { items: [] };
  var items = groupObj.items || [];

  var insertIndex = items.length;
  for (var j = 0; j < items.length; j++) {
    var item = items[j];
    var mid = bestBar.vertical ? (item.y + item.height / 2) : (item.x + item.width / 2);
    if (pointerPos < mid) {
      insertIndex = j;
      break;
    }
  }

  // The snapshot omits hidden and disabled items. Translate the visual gap
  // to its position in the complete persisted group.
  const nextItem = items[insertIndex];
  const previousItem = items[insertIndex - 1];
  const layoutIndex = nextItem && Number.isInteger(nextItem.index)
    ? nextItem.index
    : previousItem && Number.isInteger(previousItem.index) ? previousItem.index + 1 : insertIndex;
  return {
    edge: bestBar.edge,
    group: groupName,
    insertIndex: layoutIndex,
    indicator: computeIndicator(bestBar, groupObj, groupName, insertIndex)
  };
}

var ITEM_LABELS = {
  launcher: "Launcher",
  workspaces: "Workspaces",
  media: "Media",
  clock: "Clock",
  metrics: "System metrics",
  tray: "System tray",
  wallpaper: "Wallpaper",
  brightness: "Brightness",
  wifi: "Wi-Fi",
  battery: "Battery",
  bluetooth: "Bluetooth",
  audio: "Audio",
  weather: "Weather",
  notifications: "Notifications",
  updates: "Updates",
  sidebar: "Widget sidebar",
  plugins: "Plugins",
  settings: "Settings",
  session: "Session"
};

function itemLabel(itemId) {
  return ITEM_LABELS[itemId] || String(itemId);
}

var ITEM_ICONS = {
  launcher: "layout-grid",
  workspaces: "app-window",
  media: "music",
  clock: "history",
  metrics: "chart-line",
  tray: "chevron-down",
  wallpaper: "image",
  brightness: "sun",
  wifi: "wifi",
  battery: "battery",
  bluetooth: "bluetooth",
  audio: "volume-2",
  weather: "cloud-sun",
  notifications: "bell",
  updates: "download",
  sidebar: "panel-right",
  plugins: "package",
  settings: "settings",
  session: "power"
};

// Static icon per built-in id for the board chips. Plugin items use the
// icon from their manifest (PluginHost already reads it for the bar) and
// fall back to "package"; unknown ids get "".
// The Widget sidebar icon is the one the bar shows: it follows the edge the
// sidebar opens on (options.sidebarEdge, "right" by default).
function itemIcon(itemId, options) {
  if (itemId === "sidebar") {
    return options && options.sidebarEdge === "left" ? "panel-left" : "panel-right";
  }
  var id = itemId === "ai" ? "local.ai-usage" : itemId;
  if (Object.prototype.hasOwnProperty.call(ITEM_ICONS, id)) {
    return ITEM_ICONS[id];
  }
  if (Plugins.isLocalId(id)) {
    return "package";
  }
  return "";
}

function stepItemInGroups(groupsObj, itemId, delta) {
  if (!groupsObj || !isKnownItem(itemId)) {
    return groupsObj;
  }
  for (var g = 0; g < GROUPS.length; g++) {
    var grp = GROUPS[g];
    var list = groupsObj[grp];
    var idx = list.indexOf(itemId);
    if (idx !== -1) {
      var nextIdx = idx + delta;
      if (nextIdx >= 0 && nextIdx < list.length) {
        list.splice(idx, 1);
        list.splice(nextIdx, 0, itemId);
      }
      break;
    }
  }
  return groupsObj;
}

function stepItemFour(layout, edge, itemId, delta) {
  var norm = normalizeFourLayout(layout, []);
  var cloned = {};
  for (var e = 0; e < EDGES.length; e++) {
    cloned[EDGES[e]] = cloneGroups(norm[EDGES[e]]);
  }
  if (cloned[edge]) {
    stepItemInGroups(cloned[edge], itemId, delta);
  }
  return cloned;
}

function configEntriesForFour(layout) {
  var norm = normalizeFourLayout(layout, []);
  var entries = [];
  for (var e = 0; e < EDGES.length; e++) {
    var edge = EDGES[e];
    for (var g = 0; g < GROUPS.length; g++) {
      var grp = GROUPS[g];
      entries.push({ path: ["bar", "items", "four", edge, grp], value: norm[edge][grp] });
    }
  }
  return entries;
}

function normalizeHiddenItems(raw) {
  if (!Array.isArray(raw)) {
    return [];
  }
  var seen = {};
  var out = [];
  for (var i = 0; i < raw.length; i++) {
    var id = raw[i] === "ai" ? "local.ai-usage" : raw[i];
    if (isKnownItem(id) && !seen[id]) {
      seen[id] = true;
      out.push(id);
    }
  }
  return out;
}

function toggleHiddenItem(hiddenList, itemId) {
  var next = normalizeHiddenItems(hiddenList);
  if (!isKnownItem(itemId)) {
    return next;
  }
  var idx = next.indexOf(itemId);
  if (idx !== -1) {
    next.splice(idx, 1);
  } else {
    next.push(itemId);
  }
  return next;
}

function settingsPageForItem(itemId, pages) {
  if (itemId === "settings") {
    return "";
  }
  if (itemId === "wallpaper") {
    return "wallpaper";
  }
  if (itemId === "media") {
    return "media";
  }
  if (itemId === "battery") {
    return "power";
  }
  if (itemId === "clock") {
    return "clock";
  }
  if (itemId === "weather") {
    return "weather";
  }
  if (itemId === "sidebar") {
    return "widgets";
  }
  if (itemId === "local.noir-launcher") {
    if (Array.isArray(pages)) {
      for (var i = 0; i < pages.length; i++) {
        if (pages[i] && pages[i].id === "launcher") {
          return "launcher";
        }
      }
    }
    return "plugins";
  }
  if (typeof itemId === "string" && (Plugins.isLocalId(itemId) || itemId === "updates")) {
    var pluginKey = Plugins.isLocalId(itemId) ? itemId : "local.arch-updates";
    return "plugin-" + pluginKey;
  }
  return "bar";
}
