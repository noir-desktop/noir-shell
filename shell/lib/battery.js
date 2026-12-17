.pragma library

var PROFILES = [
  { id: "saver", label: "Saver", icon: "leaf" },
  { id: "balanced", label: "Balanced", icon: "chart-line" },
  { id: "performance", label: "Performance", icon: "zap" }
];

function batteryState(present, stateName, percent, lowWarning) {
  if (!present) {
    return "unavailable";
  }
  if (typeof percent !== "number" || !isFinite(percent)) {
    return "unavailable";
  }
  if (stateName === "Charging") {
    return "charging";
  }
  if (stateName === "FullyCharged") {
    return "full";
  }
  if (stateName === "Empty") {
    return "low";
  }
  if (stateName === "Discharging") {
    return percent <= lowWarning ? "low" : "discharging";
  }
  return "pending";
}

function barIcon(state, percent) {
  if (state === "charging") {
    return "battery-charging";
  }
  if (state === "low") {
    return "battery-low";
  }
  if (state === "full") {
    return "battery-full";
  }
  if (state === "unavailable") {
    return "battery";
  }
  if (typeof percent !== "number" || !isFinite(percent) || percent >= 80) {
    return "battery-full";
  }
  if (percent >= 40) {
    return "battery-medium";
  }
  return "battery-low";
}

function formatDuration(seconds) {
  if (typeof seconds !== "number" || !isFinite(seconds) || seconds <= 0) {
    return "";
  }
  if (seconds < 60) {
    return "< 1 min";
  }
  var minutes = Math.floor(seconds / 60);
  var hours = Math.floor(minutes / 60);
  var rest = minutes % 60;
  if (hours === 0) {
    return minutes + " min";
  }
  return hours + " h " + rest + " min";
}

function remainingText(state, timeToEmpty, timeToFull) {
  if (state === "unavailable") {
    return "";
  }
  if (state === "full") {
    return "Fully charged";
  }
  if (state === "pending") {
    return "Not charging";
  }
  if (state === "charging") {
    var full = formatDuration(timeToFull);
    return full === "" ? "Calculating..." : full + " until full";
  }
  var remaining = formatDuration(timeToEmpty);
  return remaining === "" ? "Calculating..." : remaining + " remaining";
}

function badgeText(state) {
  if (state === "discharging") {
    return "Discharging";
  }
  if (state === "charging") {
    return "Charging";
  }
  if (state === "full") {
    return "Fully charged";
  }
  if (state === "pending") {
    return "Not charging";
  }
  if (state === "low") {
    return "Low";
  }
  return "";
}

function healthText(supported, percent) {
  if (!supported) {
    return "n/a";
  }
  if (typeof percent !== "number" || !isFinite(percent)) {
    return "n/a";
  }
  if (percent === 0) {
    return "";
  }
  return Math.round(percent) + "%";
}

function cyclesText(count) {
  if (typeof count !== "number" || !isFinite(count)) {
    return "n/a";
  }
  if (count === 0) {
    return "";
  }
  if (count < 0) {
    return "n/a";
  }
  return String(Math.round(count));
}

function drawText(watts) {
  if (typeof watts !== "number" || isNaN(watts)) {
    return "n/a";
  }
  if (!isFinite(watts)) {
    return "";
  }
  return Math.abs(watts).toFixed(1) + " W";
}

function chipState(id, activeId, hasPerformance, available) {
  if (!available) {
    return "disabled";
  }
  if (id === "performance" && !hasPerformance) {
    return "disabled";
  }
  return id === activeId ? "active" : "inactive";
}

function degradedText(reason) {
  if (reason === "HighTemperature") {
    return "Performance is limited by high temperature";
  }
  if (reason === "LapDetected") {
    return "Performance is limited while the device is on a lap";
  }
  return "";
}

function cyclePath(nativePath) {
  if (typeof nativePath !== "string" || nativePath === "" || nativePath.length > 32) {
    return null;
  }
  if (nativePath.indexOf("/") !== -1 || nativePath.indexOf(" ") !== -1 || nativePath.indexOf("..") !== -1) {
    return null;
  }
  if (!/^[A-Za-z0-9_-][A-Za-z0-9._-]*$/.test(nativePath)) {
    return null;
  }
  return "/sys/class/power_supply/" + nativePath + "/cycle_count";
}

function enteredLow(prev, next) {
  return next === "low" && prev !== "low";
}
