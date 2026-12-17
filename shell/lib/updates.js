.pragma library

var CACHE_VERSION = 1;
var MAX_HISTORY = 15;
var TERMINALS = ["xdg-terminal-exec", "ghostty", "kitty", "alacritty", "foot", "xterm"];
var DASH_TERMINALS = ["ghostty", "alacritty", "xterm"];
var UPDATE_TAIL = ["-Syu"];
var COMMAND_NAME = /^[A-Za-z0-9._+-]+$/;
var MONTHS = { Jan: 0, Feb: 1, Mar: 2, Apr: 3, May: 4, Jun: 5,
  Jul: 6, Aug: 7, Sep: 8, Oct: 9, Nov: 10, Dec: 11 };

function splitLines(text) {
  if (typeof text !== "string" || text === "") {
    return [];
  }
  return text.split("\n");
}

function parseUpdateLines(text) {
  var rows = [];
  var lines = splitLines(text);
  for (var i = 0; i < lines.length; i++) {
    var match = /^(\S+) (\S+) -> (\S+)$/.exec(lines[i]);
    if (match) {
      rows.push({ name: match[1], old: match[2], new: match[3] });
    }
  }
  return rows;
}

function parseFlatpak(text) {
  var rows = [];
  var lines = splitLines(text);
  for (var i = 0; i < lines.length; i++) {
    if (lines[i] === "") {
      continue;
    }
    var parts = lines[i].split("\t");
    rows.push({ name: parts[0], version: parts.length > 1 ? parts[1] : "" });
  }
  return rows;
}

function parseSizes(text) {
  var total = 0;
  var found = false;
  var lines = splitLines(text);
  for (var i = 0; i < lines.length; i++) {
    if (/^\d+$/.test(lines[i])) {
      total += parseInt(lines[i], 10);
      found = true;
    }
  }
  return found ? total : null;
}

function formatSize(bytes) {
  if (bytes >= 1073741824) {
    return (bytes / 1073741824).toFixed(1) + " GiB";
  }
  if (bytes >= 1048576) {
    return (bytes / 1048576).toFixed(1) + " MiB";
  }
  return (bytes / 1024).toFixed(1) + " KiB";
}

function decodeEntities(text) {
  return text.split("&amp;").join("&").split("&lt;").join("<")
    .split("&gt;").join(">").split("&quot;").join("\"")
    .split("&#39;").join("'").replace(/&#(\d+);/g, function (m, code) {
      return String.fromCharCode(parseInt(code, 10));
    });
}

function parseRfc822(text) {
  var match = /^(?:\w+, )?(\d{1,2}) (\w{3}) (\d{4}) (\d{2}):(\d{2})(?::(\d{2}))? ([+-])(\d{2})(\d{2})$/.exec(text);
  if (!match || MONTHS[match[2]] === undefined) {
    return NaN;
  }
  var seconds = match[6] === undefined ? 0 : parseInt(match[6], 10);
  var utc = Date.UTC(parseInt(match[3], 10), MONTHS[match[2]], parseInt(match[1], 10),
    parseInt(match[4], 10), parseInt(match[5], 10), seconds);
  var offsetMinutes = parseInt(match[8], 10) * 60 + parseInt(match[9], 10);
  return utc - (match[7] === "+" ? 1 : -1) * offsetMinutes * 60000;
}

function parseNews(xml) {
  if (typeof xml !== "string" || xml.length === 0 || xml.length > 1000000) {
    return [];
  }
  var items = [];
  var blocks = xml.split("<item>");
  for (var i = 1; i < blocks.length; i++) {
    var block = blocks[i];
    var title = /<title>([\s\S]*?)<\/title>/.exec(block);
    var link = /<link>([\s\S]*?)<\/link>/.exec(block);
    var date = /<pubDate>([\s\S]*?)<\/pubDate>/.exec(block);
    if (!title || !link || !date) {
      continue;
    }
    var href = link[1].trim();
    if (href.indexOf("https://archlinux.org/news/") !== 0) {
      continue;
    }
    var pubMs = parseRfc822(date[1].trim());
    if (isNaN(pubMs)) {
      continue;
    }
    items.push({ title: decodeEntities(title[1].trim()), link: href, pubMs: pubMs });
  }
  items.sort(function (a, b) {
    return b.pubMs - a.pubMs;
  });
  return items;
}

function unreadNews(items, seenMs) {
  var seen = typeof seenMs === "number" ? seenMs : 0;
  var list = items instanceof Array ? items : [];
  for (var i = 0; i < list.length; i++) {
    if (list[i] && typeof list[i].pubMs === "number" && list[i].pubMs > seen) {
      return list[i];
    }
  }
  return null;
}

function initialSeen(items) {
  var newest = 0;
  var list = items instanceof Array ? items : [];
  for (var i = 0; i < list.length; i++) {
    if (list[i] && typeof list[i].pubMs === "number" && list[i].pubMs > newest) {
      newest = list[i].pubMs;
    }
  }
  return newest;
}

function pushHistory(history, entry, max) {
  var list = history instanceof Array ? history.slice() : [];
  list.push({ ms: entry.ms, pending: entry.pending });
  while (list.length > max) {
    list.shift();
  }
  return list;
}

function setHash(packages) {
  var lines = [];
  var list = packages instanceof Array ? packages : [];
  for (var i = 0; i < list.length; i++) {
    lines.push(list[i].source + ":" + list[i].name + ":" + list[i].new);
  }
  lines.sort();
  var text = lines.join("\n");
  var hash = 0x811c9dc5;
  for (var c = 0; c < text.length; c++) {
    hash ^= text.charCodeAt(c);
    hash = Math.imul(hash, 0x01000193);
  }
  var hex = (hash >>> 0).toString(16);
  while (hex.length < 8) {
    hex = "0" + hex;
  }
  return hex;
}

function isDismissed(state) {
  return state.dismissedHash !== "" && state.dismissedHash === state.currentHash;
}

function validUpdateCommand(value) {
  if (!(value instanceof Array) || value.length === 0) {
    return false;
  }
  if (typeof value[0] !== "string" || !COMMAND_NAME.test(value[0])) {
    return false;
  }
  for (var i = 0; i < value.length; i++) {
    if (typeof value[i] !== "string" || value[i] === "") {
      return false;
    }
  }
  return true;
}

function validAurHelper(name) {
  return name === "paru" || name === "yay";
}

function terminalCommand(terminal, command) {
  if (DASH_TERMINALS.indexOf(terminal) !== -1) {
    return [terminal, "-e"].concat(command);
  }
  return [terminal].concat(command);
}

function resolveUpdateCommand(configured, found, helper, includeFlatpak) {
  if (validUpdateCommand(configured)) {
    return configured.slice();
  }
  var terminal = found && typeof found.terminal === "string" ? found.terminal : null;
  if (terminal === null) {
    return [];
  }
  if (!validAurHelper(helper)) {
    return includeFlatpak ? terminalCommand(terminal, ["flatpak", "update"]) : [];
  }
  if (!includeFlatpak) {
    return terminalCommand(terminal, [helper].concat(UPDATE_TAIL));
  }
  return terminalCommand(terminal, ["sh", "-c", '"$1" -Syu && exec flatpak update', "noir-updates", helper]);
}

function firstTerminal(whichStdout) {
  var names = {};
  var lines = splitLines(whichStdout);
  for (var i = 0; i < lines.length; i++) {
    var trimmed = lines[i].trim();
    if (trimmed === "") {
      continue;
    }
    var slash = trimmed.lastIndexOf("/");
    names[slash === -1 ? trimmed : trimmed.slice(slash + 1)] = true;
  }
  for (var t = 0; t < TERMINALS.length; t++) {
    if (names[TERMINALS[t]]) {
      return TERMINALS[t];
    }
  }
  return null;
}

function classifyCheckupdates(exitCode, stderr) {
  if (exitCode === 0) {
    return { status: "ok", empty: false };
  }
  if (exitCode === 2) {
    return { status: "ok", empty: true };
  }
  if (exitCode === 1 && typeof stderr === "string" && stderr.indexOf("Cannot fetch updates") !== -1) {
    return { status: "offline", empty: false };
  }
  return { status: "error", empty: false };
}

function classifyAur(exitCode, stdout) {
  if (exitCode === 0) {
    return { status: "ok", empty: false };
  }
  if (exitCode === 1 && (typeof stdout !== "string" || stdout === "")) {
    return { status: "ok", empty: true };
  }
  if (exitCode === 127) {
    return { status: "missing", empty: false };
  }
  return { status: "error", empty: false };
}

function barLabel(model) {
  var pending = model.pending > 0 ? model.pending : 0;
  var showZero = model.showZero === true;
  var unread = model.unread === true;
  var visible = pending > 0 || showZero;
  var icon = model.status === "checking" ? "loader-circle" : "package";
  return { text: String(pending), visible: visible, dot: unread && visible, icon: icon };
}

function spinnerRunning(open, cardVisible, busy, speed) {
  return open === true && cardVisible === true && busy === true && speed > 0;
}

function headline(count) {
  return count === 1 ? "1 package to upgrade" : count + " packages to upgrade";
}

function padClock(value) {
  return value < 10 ? "0" + value : String(value);
}

function clockText(ms) {
  var date = new Date(ms);
  return padClock(date.getHours()) + ":" + padClock(date.getMinutes());
}

function ageText(nowMs, checkedMs) {
  var diff = nowMs - checkedMs;
  if (diff < 60000) {
    return "just now";
  }
  if (diff < 3600000) {
    return Math.floor(diff / 60000) + "m ago";
  }
  if (diff < 86400000) {
    return Math.floor(diff / 3600000) + "h ago";
  }
  return Math.floor(diff / 86400000) + "d ago";
}

function isSafeInt(value) {
  return typeof value === "number" && isFinite(value) && Math.floor(value) === value && value >= 0;
}

function cleanPackages(packages) {
  if (!(packages instanceof Array)) {
    return null;
  }
  var rows = [];
  for (var i = 0; i < packages.length; i++) {
    var row = packages[i];
    if (!row || typeof row.source !== "string" || typeof row.name !== "string"
      || typeof row.old !== "string" || typeof row.new !== "string") {
      return null;
    }
    rows.push({ source: row.source, name: row.name, old: row.old, new: row.new });
  }
  return rows;
}

function cleanHistory(history) {
  var rows = [];
  var list = history instanceof Array ? history : [];
  for (var i = 0; i < list.length; i++) {
    var entry = list[i];
    if (entry && isSafeInt(entry.ms) && isSafeInt(entry.pending)) {
      rows.push({ ms: entry.ms, pending: entry.pending });
    }
  }
  while (rows.length > MAX_HISTORY) {
    rows.shift();
  }
  return rows;
}

function encode(state) {
  return JSON.stringify({
    version: CACHE_VERSION,
    checkedMs: state.checkedMs,
    packages: state.packages,
    sizeBytes: state.sizeBytes,
    history: state.history,
    dismissedHash: state.dismissedHash,
    newsSeenMs: state.newsSeenMs
  });
}

function decode(text, nowMs) {
  var data;
  try {
    data = JSON.parse(text);
  } catch (error) {
    return null;
  }
  if (!data || data.version !== CACHE_VERSION) {
    return null;
  }
  if (!isSafeInt(data.checkedMs) || data.checkedMs > nowMs) {
    return null;
  }
  var packages = cleanPackages(data.packages);
  if (packages === null) {
    return null;
  }
  return {
    checkedMs: data.checkedMs,
    packages: packages,
    sizeBytes: typeof data.sizeBytes === "number" ? data.sizeBytes : null,
    history: cleanHistory(data.history),
    dismissedHash: typeof data.dismissedHash === "string" ? data.dismissedHash : "",
    newsSeenMs: isSafeInt(data.newsSeenMs) ? data.newsSeenMs : 0
  };
}
