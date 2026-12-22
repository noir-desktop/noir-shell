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

// Sampling runs only while at least one reader (bar item, desktop card or
// panel) needs the values.
function shouldSample(readers) {
  return typeof readers === "number" && isFinite(readers) && readers > 0;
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

var PSEUDO_FILESYSTEMS = ["tmpfs", "devtmpfs", "efivarfs", "cgroup", "cgroup2", "squashfs"];

function parseDisks(text) {
  if (typeof text !== "string" || text === "") {
    return null;
  }
  var entries = [];
  var lines = text.split("\n");
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i].trim();
    if (line === "") {
      continue;
    }
    var parts = line.split(/\s+/);
    if (parts.length < 4) {
      continue;
    }
    var size = Number(parts[parts.length - 1]);
    var used = Number(parts[parts.length - 2]);
    var fstype = parts[parts.length - 3];
    var target = parts.slice(0, parts.length - 3).join(" ");
    if (!isFinite(used) || !isFinite(size) || size <= 0 || used < 0) {
      continue;
    }
    if (PSEUDO_FILESYSTEMS.indexOf(fstype) !== -1) {
      continue;
    }
    if (target === "") {
      continue;
    }
    entries.push({ target: target, used: used, total: size, percent: Math.round(used / size * 100) });
  }
  if (entries.length === 0) {
    return null;
  }
  return entries;
}

var DISPLAY_MOUNTS = ["/", "/home"];

function selectableMounts(entries) {
  if (!Array.isArray(entries)) {
    return [];
  }
  var usable = [];
  for (var i = 0; i < entries.length; i++) {
    if (DISPLAY_MOUNTS.indexOf(entries[i].target) !== -1) {
      usable.push(entries[i]);
    }
  }
  return usable;
}

function formatDiskPrimary(disk, mode) {
  if (!disk || !isFinite(disk.used) || !isFinite(disk.total) || !isFinite(disk.percent)) {
    return null;
  }
  if (mode === "used") {
    return formatBytes(disk.used);
  }
  if (mode === "free") {
    return formatBytes(Math.max(0, disk.total - disk.used));
  }
  return disk.percent + "%";
}

function diskBarFraction(disk, mode) {
  if (!disk || toFiniteNumber(disk.used) === null || !(disk.total > 0)) {
    return 0;
  }
  var fraction = mode === "free" ? (disk.total - disk.used) / disk.total : disk.used / disk.total;
  return Math.max(0, Math.min(1, fraction));
}

function visibleMetricIds(flags) {
  return ["cpu", "memory", "network", "disk"].filter(id => flags[id] === true);
}

function selectDisk(entries, mount) {
  if (!Array.isArray(entries)) {
    return null;
  }
  for (var i = 0; i < entries.length; i++) {
    if (entries[i].target === mount) {
      return entries[i];
    }
  }
  return null;
}

function parseProcessSnapshot(text) {
  if (typeof text !== "string" || text === "") {
    return null;
  }
  var lines = text.split("\n");
  var stamp = Number(lines[0].trim());
  if (!isFinite(stamp) || stamp < 0) {
    return null;
  }
  var rows = [];
  for (var i = 1; i < lines.length; i++) {
    if (lines[i] === "") {
      continue;
    }
    var parts = lines[i].split("\t");
    if (parts.length < 5) {
      continue;
    }
    var pid = Number(parts[0]);
    var start = Number(parts[1]);
    var ticks = Number(parts[2]);
    var rssPages = Number(parts[3]);
    var name = parts.slice(4).join("\t").trim();
    if (!isFinite(pid) || Math.floor(pid) !== pid || pid <= 0) {
      continue;
    }
    if (!isFinite(start) || start < 0 || !isFinite(ticks) || ticks < 0) {
      continue;
    }
    if (!isFinite(rssPages) || rssPages < 0) {
      continue;
    }
    if (name === "") {
      continue;
    }
    rows.push({ pid: pid, start: start, cpu: ticks, rssPages: Math.floor(rssPages), name: name });
  }
  return { time: stamp, rows: rows };
}

function rankProcesses(prev, curr, clkTck, pageSize, limit, sortKey) {
  if (!curr || !Array.isArray(curr.rows)) {
    return [];
  }
  var max = typeof limit === "number" && isFinite(limit) && limit > 0 ? Math.floor(limit) : 5;
  var sort = sortKey === "rss" ? "rss" : "cpu";
  var tickOk = typeof clkTck === "number" && isFinite(clkTck) && clkTck > 0;
  var pageOk = typeof pageSize === "number" && isFinite(pageSize) && pageSize > 0;
  var elapsed = 0;
  if (prev && isFinite(prev.time) && isFinite(curr.time)) {
    elapsed = curr.time - prev.time;
  }
  var byPid = {};
  if (prev && Array.isArray(prev.rows)) {
    for (var p = 0; p < prev.rows.length; p++) {
      byPid[prev.rows[p].pid] = prev.rows[p];
    }
  }
  var out = [];
  for (var i = 0; i < curr.rows.length; i++) {
    var row = curr.rows[i];
    var cpu = null;
    if (tickOk && elapsed > 0) {
      var old = byPid[row.pid];
      if (old && old.start === row.start) {
        var delta = row.cpu - old.cpu;
        if (isFinite(delta) && delta >= 0) {
          cpu = Math.round(delta / elapsed / clkTck * 1000) / 10;
        }
      }
    }
    out.push({
      pid: row.pid,
      name: row.name,
      cpu: cpu,
      rssBytes: pageOk ? row.rssPages * pageSize : null
    });
  }
  out.sort(function (a, b) {
    if (sort === "rss") {
      var ar = a.rssBytes === null ? -1 : a.rssBytes;
      var br = b.rssBytes === null ? -1 : b.rssBytes;
      if (br !== ar) {
        return br - ar;
      }
      return a.pid - b.pid;
    }
    var aMiss = a.cpu === null ? 1 : 0;
    var bMiss = b.cpu === null ? 1 : 0;
    if (aMiss !== bMiss) {
      return aMiss - bMiss;
    }
    if (a.cpu !== b.cpu) {
      return b.cpu - a.cpu;
    }
    return a.pid - b.pid;
  });
  return out.slice(0, max);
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
