.pragma library

function sanitizeId(value) {
  if (typeof value !== "string") {
    return "";
  }
  var clean = "";
  for (var i = 0; i < value.length; i++) {
    var code = value.charCodeAt(i);
    if (code < 32 || code === 127) {
      continue;
    }
    clean += value[i];
  }
  clean = clean.trim();
  if (clean.length > 128) {
    clean = clean.slice(0, 128);
  }
  return clean;
}

function stripControls(value) {
  var out = "";
  for (var i = 0; i < value.length; i++) {
    var code = value.charCodeAt(i);
    if (code < 32 || code === 127) {
      continue;
    }
    out += value[i];
  }
  return out;
}

function plainText(value, maxLength) {
  var text = stripControls(typeof value === "string" ? value : "");
  if (text.length > maxLength) {
    text = text.slice(0, maxLength);
  }
  return text;
}

function tooltipText(item) {
  if (!item) {
    return "";
  }
  var title = plainText(item.title, 80);
  if (title !== "") {
    return title;
  }
  var tip = plainText(item.tooltipTitle, 80);
  if (tip !== "") {
    return tip;
  }
  return plainText(item.id, 80);
}

function menuLabel(text) {
  if (typeof text !== "string") {
    return "";
  }
  var start = 0;
  var head = "";
  if (text.length > 0 && text[0] === "_") {
    if (text.length > 1 && text[1] === "_") {
      head = "_";
      start = 2;
    } else {
      start = 1;
    }
  }
  var out = head;
  var i = start;
  while (i < text.length) {
    if (text[i] === "_" && i + 1 < text.length && text[i + 1] === "_") {
      out += "_";
      i += 2;
    } else {
      out += text[i];
      i += 1;
    }
  }
  return plainText(out, 80);
}

function imageExtensionOk(path) {
  var lower = path.toLowerCase();
  return lower.slice(-4) === ".png" || lower.slice(-4) === ".svg"
    || lower.slice(-4) === ".xpm" || lower.slice(-4) === ".jpg"
    || lower.slice(-5) === ".jpeg";
}

function absoluteImageOk(path, home) {
  if (path.length === 0 || path[0] !== "/") {
    return false;
  }
  var parts = path.split("/");
  for (var i = 0; i < parts.length; i++) {
    if (parts[i] === "..") {
      return false;
    }
  }
  if (!imageExtensionOk(path)) {
    return false;
  }
  if (path === "/usr/" || path.indexOf("/usr/") === 0) {
    return true;
  }
  if (typeof home === "string" && home !== "" && (path === home || path.indexOf(home + "/") === 0)) {
    return true;
  }
  return false;
}

var chevronOutward = {
  top: "chevron-down",
  bottom: "chevron-up",
  left: "chevron-right",
  right: "chevron-left"
};

var chevronInward = {
  top: "chevron-up",
  bottom: "chevron-down",
  left: "chevron-left",
  right: "chevron-right"
};

// Chevron for the hidden-icons trigger: closed it points away from the bar
// (where the popover opens), open it points back at the bar. Corners need
// no special case: the owning bar edge already decides the direction.
function chevronIcon(edge, open) {
  var key = Object.prototype.hasOwnProperty.call(chevronOutward, edge) ? edge : "bottom";
  return open === true ? chevronInward[key] : chevronOutward[key];
}

var _loggedSummary = false;

function logSummary(total, split) {
  if (_loggedSummary) {
    return "";
  }
  _loggedSummary = true;
  var bar = 0;
  var hidden = 0;
  var attention = false;
  if (split) {
    bar = split.bar.length;
    hidden = split.hidden.length;
    attention = split.attention === true;
  }
  return "noir-shell: tray items=" + total + " bar=" + bar + " hidden=" + hidden + " attention=" + attention;
}

function iconSource(icon, home) {
  if (typeof icon !== "string" || icon === "") {
    return "";
  }
  if (icon.indexOf("image://icon/") === 0
    || icon.indexOf("image://qspixmap/") === 0
    || icon.indexOf("image://qsimage/") === 0) {
    return icon;
  }
  if (icon.indexOf("file://") === 0) {
    var path = icon.slice(7);
    if (absoluteImageOk(path, home)) {
      return icon;
    }
    return "";
  }
  if (absoluteImageOk(icon, home)) {
    return icon;
  }
  return "";
}

function compareItems(a, b) {
  var at = (a.title || "").toLowerCase();
  var bt = (b.title || "").toLowerCase();
  if (at < bt) {
    return -1;
  }
  if (at > bt) {
    return 1;
  }
  if (a.id < b.id) {
    return -1;
  }
  if (a.id > b.id) {
    return 1;
  }
  return 0;
}

function partition(items, options) {
  var pinned = [];
  var hideRest = true;
  if (options) {
    if (options.pinned instanceof Array) {
      pinned = options.pinned;
    }
    if (options.hideRest === false) {
      hideRest = false;
    }
  }
  var order = {};
  var cleanPinned = [];
  for (var p = 0; p < pinned.length; p++) {
    var key = sanitizeId(pinned[p]);
    if (key === "" || order[key] !== undefined) {
      continue;
    }
    order[key] = cleanPinned.length;
    cleanPinned.push(key);
  }
  var seen = {};
  var live = [];
  var list = items instanceof Array ? items : [];
  for (var i = 0; i < list.length; i++) {
    var entry = list[i];
    if (!entry) {
      continue;
    }
    var id = sanitizeId(entry.id);
    if (id === "" || seen[id] !== undefined) {
      continue;
    }
    seen[id] = true;
    var status = entry.status === "active" || entry.status === "attention" ? entry.status : "passive";
    var clean = {};
    for (var field in entry) {
      clean[field] = entry[field];
    }
    clean.id = id;
    clean.title = typeof entry.title === "string" ? entry.title : "";
    clean.status = status;
    clean.hasMenu = entry.hasMenu === true;
    clean.onlyMenu = entry.onlyMenu === true;
    live.push(clean);
  }
  var pinnedItems = [];
  var rest = [];
  for (var k = 0; k < live.length; k++) {
    if (order[live[k].id] !== undefined) {
      pinnedItems.push(live[k]);
    } else if (live[k].status !== "passive") {
      rest.push(live[k]);
    }
  }
  pinnedItems.sort(function (a, b) {
    return order[a.id] - order[b.id];
  });
  rest.sort(compareItems);
  var bar = pinnedItems.concat(hideRest ? [] : rest);
  var hidden = hideRest ? rest : [];
  var attention = false;
  for (var h = 0; h < hidden.length; h++) {
    if (hidden[h].status === "attention") {
      attention = true;
      break;
    }
  }
  return { bar: bar, hidden: hidden, attention: attention };
}
