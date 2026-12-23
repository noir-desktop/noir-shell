.pragma library

// Display values and diagnostics text for the Settings About page. Pure
// logic, tested without a compositor. Home directories never leak: every
// value passes clean, which replaces the home directory with ~.

var SHELL_VERSION = "0.23.0"; // x-release-please-version

function normalizedHome(home) {
  if (typeof home !== "string") {
    return "";
  }
  var out = home.replace(/\/+$/, "");
  if (out === "" || out === "/") {
    return "";
  }
  return out;
}

function replaceHome(value, home) {
  var h = normalizedHome(home);
  if (h === "") {
    return value;
  }
  var out = "";
  var i = 0;
  while (i <= value.length - h.length) {
    if (value.substr(i, h.length) === h) {
      var before = i === 0 ? "" : value[i - 1];
      var after = i + h.length >= value.length ? "" : value[i + h.length];
      var beforeOk = before === "" || "A-Za-z0-9_./-".indexOf(before) === -1;
      var afterOk = after === "" || after === "/";
      if (beforeOk && afterOk) {
        out += "~";
        i += h.length;
        continue;
      }
    }
    out += value[i];
    i++;
  }
  return out + value.slice(i);
}

function parseQuickshellVersion(text) {
  if (typeof text !== "string" || text === "") {
    return "unknown";
  }
  var first = text.split("\n")[0].trim().split(/\s+/);
  if (first.length < 2 || first[0] !== "Quickshell") {
    return "unknown";
  }
  return first[1];
}

function displayPath(path, home) {
  if (typeof path !== "string") {
    return path;
  }
  return replaceHome(path, home);
}

function clean(value, home) {
  if (typeof value !== "string") {
    return "unknown";
  }
  var out = "";
  for (var i = 0; i < value.length; i++) {
    var code = value.charCodeAt(i);
    if (code < 32 || code === 127) {
      continue;
    }
    out += value[i];
  }
  out = replaceHome(out, home);
  if (out.length > 120) {
    out = out.slice(0, 120);
  }
  return out;
}

function configState(exists, valid) {
  if (!exists) {
    return "not found";
  }
  return valid ? "found, valid" : "found, invalid";
}

function fieldText(value, home) {
  if (value === undefined || value === null) {
    return "unknown";
  }
  return clean(String(value), home);
}

function diagnosticsText(info) {
  var home = info ? info.home : "";
  var session = info ? info.session : undefined;
  if (typeof session === "string" && session === "") {
    session = undefined;
  }
  var lines = [
    "Noir Shell " + fieldText(info ? info.shellVersion : undefined, home),
    "Quickshell " + fieldText(info ? info.quickshellVersion : undefined, home),
    "Compositor: " + fieldText(info ? info.compositor : undefined, home),
    "Session: " + fieldText(session, home),
    clean("Config file: " + displayPath(fieldText(info ? info.configPath : undefined, home), home)
      + " (" + fieldText(info ? info.configState : undefined, home) + ")", home),
    "Theme: " + fieldText(info ? info.theme : undefined, home),
    "Bar height: " + fieldText(info ? info.barHeight : undefined, home),
    "Motion reduce: " + fieldText(info ? info.motionReduce : undefined, home)
  ];
  return lines.join("\n");
}
