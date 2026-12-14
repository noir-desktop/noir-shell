.pragma library

// Pure metrics parsing and formatting for /proc, /sys, df and ps output.
// All parsers return null on empty or malformed input, never NaN or a throw.
// Tested without a compositor by tst_metrics.qml.

var KB = 1024;
var MB = 1024 * 1024;
var GB = 1024 * 1024 * 1024;

function toFiniteNumber(value) {
  if (typeof value !== "number" || !isFinite(value)) {
    return null;
  }
  return value;
}

function parseStatLine(line) {
  if (typeof line !== "string") {
    return null;
  }
  var parts = line.trim().split(/\s+/);
  if (parts.length < 5 || parts[0] !== "cpu") {
    return null;
  }
  var fields = [];
  for (var i = 1; i < parts.length; i++) {
    var num = Number(parts[i]);
    if (!isFinite(num)) {
      return null;
    }
    fields.push(num);
  }
  var total = 0;
  for (var j = 0; j < fields.length; j++) {
    total += fields[j];
  }
  return { total: total, idle: fields[3] + (fields.length > 4 ? fields[4] : 0) };
}

function cpuPercent(prev, next) {
  var before = parseStatLine(prev);
  var after = parseStatLine(next);
  if (!before || !after) {
    return null;
  }
  var totalDelta = after.total - before.total;
  if (totalDelta <= 0) {
    return 0;
  }
  var idleDelta = after.idle - before.idle;
  return Math.round((1 - idleDelta / totalDelta) * 100);
}

function parseMemValue(text, key) {
  var lines = text.split("\n");
  for (var i = 0; i < lines.length; i++) {
    var parts = lines[i].trim().split(/\s+/);
    if (parts[0] === key && parts.length >= 2) {
      var num = Number(parts[1]);
      return isFinite(num) ? num : null;
    }
  }
  return null;
}

function parseMemory(text) {
  if (typeof text !== "string" || text === "") {
    return null;
  }
  var totalKb = parseMemValue(text, "MemTotal:");
  var availableKb = parseMemValue(text, "MemAvailable:");
  if (totalKb === null || availableKb === null || totalKb <= 0) {
    return null;
  }
  var usedKb = Math.max(0, totalKb - availableKb);
  return {
    used: usedKb * KB,
    total: totalKb * KB,
    percent: Math.round(usedKb / totalKb * 100)
  };
}

function parseNetDev(text) {
  if (typeof text !== "string" || text === "") {
    return null;
  }
  var lines = text.split("\n");
  var received = 0;
  var sent = 0;
  var found = false;
  for (var i = 2; i < lines.length; i++) {
    var line = lines[i].trim();
    if (line === "") {
      continue;
    }
    var colon = line.indexOf(":");
    if (colon < 0) {
      continue;
    }
    var name = line.slice(0, colon).trim();
    if (name === "" || name === "lo") {
      continue;
    }
    var fields = line.slice(colon + 1).trim().split(/\s+/);
    if (fields.length < 9) {
      continue;
    }
    var rx = Number(fields[0]);
    var tx = Number(fields[8]);
    if (!isFinite(rx) || !isFinite(tx)) {
      continue;
    }
    received += rx;
    sent += tx;
    found = true;
  }
  if (!found) {
    return null;
  }
  return { received: received, sent: sent };
}

function netRates(prev, next, seconds) {
  if (typeof seconds !== "number" || !isFinite(seconds) || seconds <= 0) {
    return null;
  }
  var before = parseNetDev(prev);
  var after = parseNetDev(next);
  if (!before || !after) {
    return null;
  }
  return {
    down: Math.max(0, Math.round((after.received - before.received) / seconds)),
    up: Math.max(0, Math.round((after.sent - before.sent) / seconds))
  };
}

function parseDisk(text) {
  if (typeof text !== "string" || text === "") {
    return null;
  }
  var lines = text.trim().split("\n");
  if (lines.length < 2) {
    return null;
  }
  var fields = lines[1].trim().split(/\s+/);
  if (fields.length < 2) {
    return null;
  }
  var used = Number(fields[0]);
  var total = Number(fields[1]);
  if (!isFinite(used) || !isFinite(total) || total <= 0) {
    return null;
  }
  return { used: used, total: total, percent: Math.round(used / total * 100) };
}

function parseTop(text, count) {
  if (typeof text !== "string" || text === "") {
    return null;
  }
  var max = typeof count === "number" && isFinite(count) && count > 0 ? Math.floor(count) : 3;
  var entries = [];
  var lines = text.split("\n");
  for (var i = 0; i < lines.length && entries.length < max; i++) {
    var line = lines[i].trim();
    if (line === "") {
      continue;
    }
    var parts = line.split(/\s+/);
    if (parts.length < 2) {
      continue;
    }
    var cpu = Number(parts[parts.length - 1]);
    if (!isFinite(cpu)) {
      continue;
    }
    entries.push({ name: parts.slice(0, parts.length - 1).join(" "), cpu: cpu });
  }
  if (entries.length === 0) {
    return null;
  }
  return entries;
}

function formatBytes(bytes) {
  if (toFiniteNumber(bytes) === null || bytes < 0) {
    return null;
  }
  if (bytes >= GB) {
    return (Math.round(bytes / GB * 10) / 10) + " GB";
  }
  if (bytes >= MB) {
    return (Math.round(bytes / MB * 10) / 10) + " MB";
  }
  if (bytes >= KB) {
    return Math.round(bytes / KB) + " KB";
  }
  return Math.round(bytes) + " B";
}

function formatRate(bytesPerSecond) {
  if (toFiniteNumber(bytesPerSecond) === null || bytesPerSecond < 0) {
    return null;
  }
  return formatBytes(bytesPerSecond) + "/s";
}

function formatTotal(bytes) {
  if (toFiniteNumber(bytes) === null || bytes < 0) {
    return null;
  }
  return Math.round(bytes / GB) + " GB";
}

function parseUptime(text) {
  if (typeof text !== "string" || text === "") {
    return null;
  }
  var first = text.trim().split(/\s+/)[0];
  var seconds = Number(first);
  if (!isFinite(seconds) || seconds < 0) {
    return null;
  }
  return Math.floor(seconds);
}

function parseTemperature(text) {
  if (typeof text !== "string" || text.trim() === "") {
    return null;
  }
  var milli = Number(text.trim());
  if (!isFinite(milli)) {
    return null;
  }
  return Math.round(milli / 1000);
}

function pickCpuSensor(names) {
  if (!Array.isArray(names)) {
    return -1;
  }
  for (var i = 0; i < names.length; i++) {
    if (names[i] === "coretemp" || names[i] === "k10temp") {
      return i;
    }
  }
  return -1;
}

function formatUptime(totalSeconds) {
  if (toFiniteNumber(totalSeconds) === null || totalSeconds < 0) {
    return null;
  }
  var seconds = Math.floor(totalSeconds);
  var days = Math.floor(seconds / 86400);
  var hours = Math.floor((seconds % 86400) / 3600);
  var minutes = Math.floor((seconds % 3600) / 60);
  if (days > 0) {
    return days + "d " + hours + "h";
  }
  if (hours > 0) {
    return hours + "h " + minutes + "m";
  }
  return minutes + "m";
}
