.pragma library
.import "weather.js" as WeatherLogic

function clean(value, maxLen) {
  if (typeof value !== "string") {
    return "";
  }
  var out = "";
  for (var i = 0; i < value.length; i++) {
    var code = value.charCodeAt(i);
    if (code < 32 || code === 127) {
      continue;
    }
    out += value[i];
  }
  out = out.trim();
  var limit = maxLen > 0 ? maxLen : 48;
  if (out.length > limit) {
    return out.slice(0, limit - 1) + "…";
  }
  return out;
}

function row(label, value) {
  return { label: label, value: value };
}

function launcherRows() {
  return {
    rows: [row("Launcher", "Apps, calc & scripts")]
  };
}

function mediaRows(media) {
  if (!media || !media.available) {
    return {
      rows: [row("Media", "Nothing playing")]
    };
  }
  var rows = [];
  var title = clean(media.title, 36);
  var artist = clean(media.artist, 36);
  if (title !== "") {
    rows.push(row("Title", title));
  }
  if (artist !== "") {
    rows.push(row("Artist", artist));
  }
  if (media.identity) {
    rows.push(row("Player", clean(media.identity, 24)));
  }
  if (media.state) {
    rows.push(row("State", media.state === "playing" ? "Playing" : "Paused"));
  }
  if (rows.length === 0) {
    rows.push(row("Media", "Active"));
  }
  return { rows: rows };
}

function aiRows(ai) {
  if (!ai) {
    return { rows: [row("AI Usage", "Unavailable")] };
  }
  var rows = [];
  var provider = clean(ai.provider || "Claude", 20);
  var plan = clean(ai.plan, 20);
  if (plan !== "") {
    rows.push(row(provider, plan));
  } else {
    rows.push(row("Provider", provider));
  }
  if (ai.sessionText) {
    rows.push(row("Session", clean(ai.sessionText, 32)));
  }
  if (ai.weeklyText) {
    rows.push(row("Weekly", clean(ai.weeklyText, 32)));
  }
  return { rows: rows };
}

function metricsRows(m) {
  if (!m) {
    return { rows: [row("Metrics", "Collecting...")] };
  }
  var rows = [];
  if (m.cpuPercent !== undefined && m.cpuPercent !== null) {
    rows.push(row("CPU", String(Math.round(m.cpuPercent)) + "%"));
  }
  if (m.tempText) {
    rows.push(row("Temp", clean(m.tempText, 16)));
  }
  if (m.memText) {
    rows.push(row("RAM", clean(m.memText, 24)));
  }
  if (m.diskText) {
    rows.push(row("Disk", clean(m.diskText, 24)));
  }
  if (m.downText) {
    rows.push(row("Download", clean(m.downText, 18)));
  }
  if (m.upText) {
    rows.push(row("Upload", clean(m.upText, 18)));
  }
  if (rows.length === 0) {
    rows.push(row("Metrics", "Collecting..."));
  }
  return { rows: rows };
}

function updatesRows(u) {
  var rows = [];
  if (!u || u.status === "idle") {
    rows.push(row("Status", "Not checked yet"));
  } else if (u.status === "checking") {
    rows.push(row("Status", "Checking..."));
  } else if (u.status === "error") {
    rows.push(row("Status", "Check failed"));
  } else if (u.status === "offline") {
    rows.push(row("Status", "Offline"));
  } else if (u.pending > 0) {
    rows.push(row("Pending", u.pending === 1 ? "1 package" : String(u.pending) + " packages"));
    if (u.pacman > 0) {
      rows.push(row("Pacman", String(u.pacman)));
    }
    if (u.aur > 0) {
      rows.push(row("AUR", String(u.aur)));
    }
    if (u.flatpak > 0) {
      rows.push(row("Flatpak", String(u.flatpak)));
    }
  } else {
    rows.push(row("Status", "Up to date"));
  }
  if (u && u.newsUnread) {
    rows.push(row("Arch news", "1 unread"));
  }
  if (u && u.checkedText) {
    rows.push(row("Checked", clean(u.checkedText, 16)));
  }
  return { rows: rows };
}

function brightnessRows(b) {
  var rows = [];
  if (b && b.percent) {
    rows.push(row("Brightness", clean(b.percent, 12)));
  } else {
    rows.push(row("Brightness", "Available"));
  }
  if (b && b.nightLight !== undefined) {
    rows.push(row("Night light", b.nightLight ? "On" : "Off"));
  }
  return { rows: rows };
}

function wifiRows(w) {
  if (!w) {
    return { rows: [row("Wi-Fi", "Unavailable")] };
  }
  var rows = [];
  if (w.state === "connected" && w.ssid) {
    rows.push(row("Network", clean(w.ssid, 32)));
    if (w.strength !== undefined && w.strength !== null) {
      rows.push(row("Signal", String(Math.round(w.strength)) + "%"));
    }
  } else if (w.state === "off") {
    rows.push(row("Wi-Fi", "Off"));
  } else if (w.state === "unavailable") {
    rows.push(row("Wi-Fi", "Unavailable"));
  } else {
    rows.push(row("Wi-Fi", "Disconnected"));
  }
  if (w.count > 0) {
    rows.push(row("Networks", String(w.count) + " available"));
  }
  return { rows: rows };
}

function bluetoothRows(bt) {
  if (!bt) {
    return { rows: [row("Bluetooth", "Unavailable")] };
  }
  var rows = [];
  var label = "Off";
  if (bt.state === "connected") {
    label = "Connected";
  } else if (bt.state === "on") {
    label = "On";
  } else if (bt.state === "unavailable") {
    label = "Unavailable";
  }
  rows.push(row("Bluetooth", label));
  if (bt.connectedNames && bt.connectedNames.length > 0) {
    rows.push(row("Devices", clean(bt.connectedNames.join(", "), 32)));
  }
  return { rows: rows };
}

function batteryRows(b) {
  if (!b || b.state === "unavailable") {
    return { rows: [row("Battery", "Unavailable")] };
  }
  var label = "Discharging";
  if (b.state === "charging") {
    label = "Charging";
  } else if (b.state === "full") {
    label = "Fully charged";
  } else if (b.state === "pending") {
    label = "Not charging";
  } else if (b.state === "low") {
    label = "Low";
  }
  var rows = [row("Battery", String(Math.round(b.percent)) + "% · " + label)];
  if (b.remaining) {
    rows.push(row("Remaining", b.remaining));
  }
  return { rows: rows };
}

function audioRows(a) {
  if (!a) {
    return { rows: [row("Audio", "Unavailable")] };
  }
  var rows = [];
  rows.push(row("Volume", a.muted ? "Muted" : String(Math.round(a.volumePercent)) + "%"));
  if (a.sinkName) {
    rows.push(row("Device", clean(a.sinkName, 32)));
  }
  if (a.micMuted !== undefined) {
    rows.push(row("Mic", a.micMuted ? "Muted" : String(Math.round(a.micPercent || 0)) + "%"));
  }
  return { rows: rows };
}

function weatherText(ready, current, units) {
  if (ready !== true || !current || typeof current.temperature !== "number" || !isFinite(current.temperature)) {
    return "";
  }
  return WeatherLogic.formatTemperature(current.temperature)
    + WeatherLogic.unitLabels(units).temperature.slice(1)
    + " " + WeatherLogic.conditionShort(current.code);
}

function clockRows(c) {
  var rows = [];
  if (c && c.dateText) {
    rows.push(row("Date", clean(c.dateText, 32)));
  }
  if (c && c.timeText) {
    rows.push(row("Time", clean(c.timeText, 20)));
  }
  if (c && c.weatherText) {
    rows.push(row("Weather", clean(c.weatherText, 32)));
  }
  if (rows.length === 0) {
    rows.push(row("Calendar", "Open calendar"));
  }
  return { rows: rows };
}

function notificationRows(n) {
  var rows = [];
  var unseen = n && n.unseen ? n.unseen : 0;
  rows.push(row("Unread", String(unseen)));
  rows.push(row("Do Not Disturb", n && n.dnd ? "On" : "Off"));
  return { rows: rows };
}

function sessionRows() {
  return {
    rows: [row("Session", "Lock · Suspend · Reboot · Power off")]
  };
}

function wallpaperRows(w) {
  var rows = [];
  var current = w && w.current ? clean(w.current, 32) : "";
  rows.push(row("Wallpaper", current !== "" ? current : "None"));
  rows.push(row("Auto-change", w && w.autoChange ? "On" : "Off"));
  return { rows: rows };
}

function weatherRows(w) {
  var text = w && w.text ? clean(w.text, 32) : "";
  return {
    rows: [row("Weather", text !== "" ? text : "Open weather")]
  };
}

function settingsRows() {
  return {
    rows: [row("Settings", "Open settings")]
  };
}

function pluginsRows(p) {
  var input = p || {};
  var count = typeof input.enabled === "number" ? input.enabled : 0;
  var names = Array.isArray(input.names) ? input.names : [];
  if (count <= 0 || names.length === 0) {
    return {
      rows: [row("Plugins", "No plugins on")]
    };
  }
  if (count === 1 || names.length === 1) {
    return {
      rows: [row("Plugin", String(names[0]))]
    };
  }
  return {
    rows: [row("Plugins", count + " on")]
  };
}
