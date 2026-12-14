.pragma library

// Pure Bluetooth logic for the bar item and the panel.
// The QML layer converts the Quickshell enums to plain strings before it
// calls these helpers, so the tests need no Quickshell module.
// Tested without a compositor by tst_bluetooth.qml.

function isBusy(device) {
  if (!device) {
    return false;
  }
  return device.state === "Connecting" || device.state === "Disconnecting" || device.pairing === true;
}

function displayName(device) {
  if (device && typeof device.deviceName === "string" && device.deviceName !== "") {
    return device.deviceName;
  }
  return "Unknown device";
}

function statusText(device) {
  if (!device) {
    return "Available";
  }
  if (device.state === "Connecting") {
    return "Connecting...";
  }
  if (device.state === "Disconnecting") {
    return "Disconnecting...";
  }
  if (device.pairing === true) {
    return "Pairing...";
  }
  if (device.connected === true) {
    return "Connected";
  }
  if (device.paired === true) {
    return "Paired";
  }
  return "Available";
}

function actionFor(device) {
  if (isBusy(device)) {
    return "none";
  }
  if (device && device.connected === true) {
    return "disconnect";
  }
  if (device && device.paired === true) {
    return "connect";
  }
  return "pair";
}

function iconName(icon) {
  if (icon === "audio-headphones" || icon === "audio-headset") {
    return "headphones";
  }
  if (icon === "input-keyboard") {
    return "keyboard";
  }
  if (icon === "input-mouse") {
    return "mouse";
  }
  if (icon === "phone") {
    return "smartphone";
  }
  return "bluetooth";
}

function groupRank(device) {
  if (device && device.connected === true) {
    return 0;
  }
  if (device && device.paired === true) {
    return 1;
  }
  return 2;
}

function compareByName(a, b) {
  var nameA = a && typeof a.deviceName === "string" ? a.deviceName : "";
  var nameB = b && typeof b.deviceName === "string" ? b.deviceName : "";
  var emptyA = nameA === "";
  var emptyB = nameB === "";
  if (emptyA && !emptyB) {
    return 1;
  }
  if (emptyB && !emptyA) {
    return -1;
  }
  return nameA.toLowerCase().localeCompare(nameB.toLowerCase());
}

function sortDevices(devices) {
  if (!Array.isArray(devices)) {
    return [];
  }
  var result = devices.slice();
  result.sort(function (a, b) {
    var rank = groupRank(a) - groupRank(b);
    if (rank !== 0) {
      return rank;
    }
    return compareByName(a, b);
  });
  return result;
}

function barState(adapter) {
  if (!adapter) {
    return "unavailable";
  }
  if (adapter.state === "Blocked") {
    return "blocked";
  }
  if (adapter.enabled !== true) {
    return "off";
  }
  var devices = Array.isArray(adapter.devices) ? adapter.devices : [];
  for (var i = 0; i < devices.length; i++) {
    if (devices[i] && devices[i].connected === true) {
      return "connected";
    }
  }
  return "on";
}

function visibleDevices(devices, scanned) {
  if (!Array.isArray(devices)) {
    return [];
  }
  if (scanned === true) {
    return devices.slice();
  }
  var result = [];
  for (var i = 0; i < devices.length; i++) {
    var device = devices[i];
    if (device && (device.connected === true || device.paired === true)) {
      result.push(device);
    }
  }
  return result;
}

function connectedLabel(devices) {
  if (!Array.isArray(devices)) {
    return "";
  }
  var connected = [];
  for (var i = 0; i < devices.length; i++) {
    if (devices[i] && devices[i].connected === true) {
      connected.push(devices[i]);
    }
  }
  if (connected.length === 0) {
    return "";
  }
  if (connected.length === 1) {
    return "Connected to " + displayName(connected[0]);
  }
  return "Connected to " + connected.length + " devices";
}

function barIconName(state) {
  if (state === "connected") {
    return "bluetooth-connected";
  }
  if (state === "on") {
    return "bluetooth";
  }
  return "bluetooth-off";
}

function groupDevices(devices) {
  var groups = { connected: [], paired: [], available: [] };
  if (!Array.isArray(devices)) {
    return groups;
  }
  for (var i = 0; i < devices.length; i++) {
    var device = devices[i];
    if (!device) {
      continue;
    }
    if (device.connected === true) {
      groups.connected.push(device);
    } else if (device.paired === true) {
      groups.paired.push(device);
    } else {
      groups.available.push(device);
    }
  }
  return groups;
}
