.pragma library

var DEVICE_NAME = /^[A-Za-z0-9_.:-]+$/;
var MAX_DDC_VALUE = 100;

function isFiniteNumber(value) {
  return typeof value === "number" && isFinite(value);
}

function percentFromRaw(raw, max) {
  if (!isFiniteNumber(raw) || !isFiniteNumber(max) || max <= 0 || raw < 0) {
    return null;
  }
  var percent = Math.round(raw / max * 100);
  if (percent < 1) {
    percent = 1;
  }
  if (percent > 100) {
    percent = 100;
  }
  return percent;
}

function rawFromPercent(percent, max) {
  if (!isFiniteNumber(percent) || percent < 0 || !isFiniteNumber(max) || max <= 0) {
    return null;
  }
  var clamped = percent;
  if (clamped < 1) {
    clamped = 1;
  }
  if (clamped > 100) {
    clamped = 100;
  }
  var raw = Math.round(max * clamped / 100);
  if (raw < 1) {
    raw = 1;
  }
  return raw;
}

function stepPercent(percent, steps) {
  if (!isFiniteNumber(percent) || !isFiniteNumber(steps) || percent < 0) {
    return null;
  }
  var next = Math.round(percent) + Math.round(steps) * 5;
  if (next < 1) {
    next = 1;
  }
  if (next > 100) {
    next = 100;
  }
  return next;
}

function outputKind(name) {
  if (typeof name !== "string" || name === "") {
    return "external";
  }
  if (name.indexOf("eDP") === 0 || name.indexOf("LVDS") === 0 || name.indexOf("DSI") === 0) {
    return "internal";
  }
  return "external";
}

function connectorName(value) {
  if (typeof value !== "string" || value === "") {
    return "";
  }
  var m = value.match(/^card\d+-(.+)$/);
  if (m) {
    return m[1];
  }
  return value;
}

function parseDdcDetect(text) {
  var out = [];
  if (typeof text !== "string" || text === "") {
    return out;
  }
  var lines = text.split("\n");
  var inDisplay = false;
  var bus = null;
  var connector = null;
  function flush() {
    if (inDisplay && connector !== null && bus !== null) {
      out.push({connector: connector, bus: bus});
    }
    inDisplay = false;
    bus = null;
    connector = null;
  }
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i];
    if (/^Display \d+/.test(line)) {
      flush();
      inDisplay = true;
    } else if (/^Invalid display/.test(line)) {
      flush();
    } else if (inDisplay) {
      var busMatch = line.match(/\/dev\/i2c-(\d+)/);
      if (busMatch) {
        bus = parseInt(busMatch[1], 10);
      }
      var connMatch = line.match(/DRM connector:\s*(\S+)/);
      if (connMatch) {
        connector = connectorName(connMatch[1]);
      }
    }
  }
  flush();
  return out;
}

function parseVcp(text) {
  if (typeof text !== "string" || text === "") {
    return null;
  }
  var m = text.match(/VCP\s+\d+\s+\S+\s+(\d+)\s+(\d+)/);
  if (!m) {
    return null;
  }
  return {value: parseInt(m[1], 10), max: parseInt(m[2], 10)};
}

function isDeviceName(value) {
  return typeof value === "string" && value !== "" && DEVICE_NAME.test(value) && value.indexOf("..") === -1 && value.indexOf("/") === -1;
}

function buildDisplays(names, backlightDevice, ddcDisplays) {
  var rows = [];
  if (!Array.isArray(names)) {
    return rows;
  }
  var hasBacklight = isDeviceName(backlightDevice);
  var detectDone = Array.isArray(ddcDisplays);
  for (var i = 0; i < names.length; i++) {
    var name = names[i];
    var kind = outputKind(name);
    if (kind === "internal") {
      if (hasBacklight) {
        rows.push({name: name, kind: "backlight", device: backlightDevice, bus: null});
      } else {
        rows.push({name: name, kind: "unsupported", device: null, bus: null});
      }
    } else {
      if (!detectDone) {
        rows.push({name: name, kind: "pending", device: null, bus: null});
      } else {
        var found = null;
        for (var j = 0; j < ddcDisplays.length; j++) {
          if (ddcDisplays[j].connector === name) {
            found = ddcDisplays[j];
            break;
          }
        }
        if (found) {
          rows.push({name: name, kind: "ddc", device: null, bus: found.bus});
        } else {
          rows.push({name: name, kind: "unsupported", device: null, bus: null});
        }
      }
    }
  }
  return rows;
}

// Hardware key target: prefer the connected built-in display with a
// working backlight, otherwise the first DDC/CI display in
// connector-name order. Writes go only to the picked display.
function pickKeyTarget(rows) {
  if (!Array.isArray(rows) || rows.length === 0) {
    return null;
  }
  var i;
  for (i = 0; i < rows.length; i++) {
    if (rows[i] && rows[i].kind === "backlight" && typeof rows[i].name === "string") {
      return rows[i].name;
    }
  }
  var ddc = [];
  for (i = 0; i < rows.length; i++) {
    if (rows[i] && rows[i].kind === "ddc" && typeof rows[i].name === "string") {
      ddc.push(rows[i].name);
    }
  }
  if (ddc.length === 0) {
    return null;
  }
  ddc.sort();
  return ddc[0];
}

var KEY_STEP_MIN = -20;
var KEY_STEP_MAX = 20;

function clampKeySteps(steps) {
  if (!isFiniteNumber(steps)) {
    return 0;
  }
  var next = Math.round(steps);
  if (next < KEY_STEP_MIN) {
    next = KEY_STEP_MIN;
  }
  if (next > KEY_STEP_MAX) {
    next = KEY_STEP_MAX;
  }
  return next;
}

function headerPercent(rows) {
  if (!Array.isArray(rows)) {
    return "";
  }
  for (var i = 0; i < rows.length; i++) {
    if (typeof rows[i].percent === "number" && isFinite(rows[i].percent)) {
      return Math.round(rows[i].percent) + "%";
    }
  }
  return "";
}

function backlightWriteCommand(device, raw) {
  if (!isDeviceName(device)) {
    return null;
  }
  if (!Number.isInteger(raw) || raw < 1) {
    return null;
  }
  return ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1/session/auto", "org.freedesktop.login1.Session", "SetBrightness", "ssu", "backlight", device, String(raw)];
}

function isNonNegativeInt(value) {
  return Number.isInteger(value) && value >= 0;
}

function ddcGetCommand(bus) {
  if (!isNonNegativeInt(bus)) {
    return null;
  }
  return ["ddcutil", "getvcp", "10", "--bus", String(bus), "--brief"];
}

function ddcSetCommand(bus, value) {
  if (!isNonNegativeInt(bus) || !isNonNegativeInt(value)) {
    return null;
  }
  return ["ddcutil", "setvcp", "10", String(value), "--bus", String(bus), "--noverify"];
}

function planWrite(state, value) {
  var current = {running: !!state.running, pending: state.pending === undefined ? null : state.pending};
  if (current.running) {
    return {state: {running: true, pending: value}, start: null};
  }
  return {state: {running: true, pending: null}, start: value};
}

function finishWrite(state) {
  var pending = state.pending === undefined ? null : state.pending;
  if (pending !== null) {
    return {state: {running: true, pending: null}, start: pending};
  }
  return {state: {running: false, pending: null}, start: null};
}

var DEFAULT_NIGHT_LIGHT_TEMPERATURE = 4000;
var DEFAULT_NIGHT_LIGHT_SUNRISE = "06:30";
var DEFAULT_NIGHT_LIGHT_SUNSET = "18:30";

function isNightLightTemperature(value) {
  return Number.isInteger(value) && value >= 1000 && value <= 6500;
}

function isTimeString(value) {
  if (typeof value !== "string" || value.length !== 5 || value.charAt(2) !== ":") {
    return false;
  }
  var h = parseInt(value.substring(0, 2), 10);
  var m = parseInt(value.substring(3, 5), 10);
  if (!Number.isInteger(h) || !Number.isInteger(m)) {
    return false;
  }
  if (value.substring(0, 2) !== (h < 10 ? "0" + h : "" + h)) {
    return false;
  }
  if (value.substring(3, 5) !== (m < 10 ? "0" + m : "" + m)) {
    return false;
  }
  return h >= 0 && h <= 23 && m >= 0 && m <= 59;
}

function nightLightCommand(temperature, sunrise, sunset) {
  if (!isNightLightTemperature(temperature) || !isTimeString(sunrise) || !isTimeString(sunset)) {
    return null;
  }
  return ["wlsunset", "-t", String(temperature), "-T", "6500", "-S", sunrise, "-s", sunset];
}

function nightLightImmediateCommand(temperature) {
  if (!isNightLightTemperature(temperature)) {
    return null;
  }
  return ["wlsunset", "-t", String(temperature), "-T", String(temperature + 1)];
}
