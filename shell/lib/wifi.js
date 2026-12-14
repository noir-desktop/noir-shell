.pragma library

function strengthValue(strength) {
  return typeof strength === "number" && isFinite(strength) ? strength : 0;
}

function signalLabel(strength) {
  var value = strengthValue(strength);
  return value >= 0.66 ? "Strong" : value >= 0.33 ? "Fair" : "Weak";
}

function actionFor(network) {
  if (network.connecting || network.disconnecting) {
    return "none";
  }
  return network.connected ? "disconnect" : "connect";
}

function statusText(network) {
  if (network.connecting) {
    return "Connecting...";
  }
  if (network.disconnecting) {
    return "Disconnecting...";
  }
  return (network.connected ? "Connected · " : "") + signalLabel(network.strength)
    + (network.secured ? "" : " · Open");
}

function rowIconName(network) {
  return network.secured ? "lock" : "wifi";
}

function sortNetworks(networks) {
  return networks.filter(function (network) {
    return network && typeof network.name === "string" && network.name !== "";
  }).sort(function (a, b) {
    return Number(Boolean(b.connected)) - Number(Boolean(a.connected))
      || strengthValue(b.strength) - strengthValue(a.strength)
      || a.name.toLowerCase().localeCompare(b.name.toLowerCase());
  });
}

function barState(info) {
  if (!info.ready || !info.hasDevice) {
    return "unavailable";
  }
  if (!info.hardwareEnabled) {
    return "blocked";
  }
  if (!info.enabled) {
    return "off";
  }
  return info.connected ? "connected" : "on";
}

function barIconName(state, strength) {
  if (state === "on") {
    return "wifi-zero";
  }
  if (state !== "connected") {
    return "wifi-off";
  }
  if (typeof strength !== "number" || !isFinite(strength)) {
    return "wifi";
  }
  var signal = signalLabel(strength);
  return signal === "Strong" ? "wifi" : signal === "Fair" ? "wifi-high" : "wifi-low";
}

function failureText(reason) {
  if (reason === "NoSecrets") {
    return "Password needed";
  }
  if (reason === "WifiAuthTimeout") {
    return "Connection timed out";
  }
  return "Connection failed";
}

function connectedLabel(networks) {
  var network = networks.find(function (entry) { return entry.connected; });
  if (!network) {
    return "Not connected";
  }
  return network.name ? "Connected · " + network.name : "Connected";
}

function opOutcome(op, network, nowMs) {
  var disconnect = op.kind === "disconnect";
  if (disconnect && (!network || (!network.connected && !network.disconnecting))) {
    return "done";
  }
  if (!disconnect && network && network.connected) {
    return "done";
  }
  var timeout = disconnect ? 15000 : 20000;
  return nowMs - op.since >= timeout ? "failed" : "pending";
}

function groupNetworks(networks) {
  var groups = { connected: [], saved: [], available: [] };
  for (var i = 0; i < networks.length; i++) {
    var network = networks[i];
    var group = network.connected ? "connected" : network.known ? "saved" : "available";
    groups[group].push(network);
  }
  return groups;
}
