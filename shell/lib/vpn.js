.pragma library

var UUID_PATTERN = /^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/;
var VPN_TYPES = { "vpn": true, "wireguard": true };

function isValidUuid(value) {
  return typeof value === "string" && UUID_PATTERN.test(value);
}

var TAILSCALE_ID = "tailscale";
var TAILSCALE_NAME = "Tailscale";

function isTailscaleId(value) {
  return value === TAILSCALE_ID;
}

// Classifies a `tailscale up`/`tailscale down` stderr. The common case is
// a missing operator grant (writes need root or --operator); anything
// else stays a generic failure. Matching is English-only: tailscaled
// does not localize its errors.
function tailscaleFailureHint(stderr) {
  if (typeof stderr !== "string" || stderr === "") {
    return "";
  }
  if (/operator|without sudo|permission denied|must be root|requires root/i.test(stderr)) {
    return "operator";
  }
  return "";
}

// Parses `tailscale status --json`. Anything unparsable (a missing binary,
// a stopped daemon) means Tailscale is unavailable, never an error.
function parseTailscaleStatus(text) {
  var empty = { available: false, connected: false, name: TAILSCALE_NAME };
  if (typeof text !== "string" || text === "") {
    return empty;
  }
  var parsed;
  try {
    parsed = JSON.parse(text);
  } catch (error) {
    return empty;
  }
  if (parsed === null || typeof parsed !== "object" || Array.isArray(parsed)) {
    return empty;
  }
  return {
    available: true,
    connected: parsed.BackendState === "Running",
    name: TAILSCALE_NAME
  };
}

// Adds the Tailscale entry to an already merged list and re-sorts it.
// An unavailable Tailscale leaves the list untouched.
function mergeTailscale(merged, tailscale) {
  if (!tailscale || tailscale.available !== true) {
    return merged;
  }
  var next = (merged || []).concat([{
    name: TAILSCALE_NAME,
    uuid: TAILSCALE_ID,
    type: "tailscale",
    state: tailscale.connected ? "connected" : "ready"
  }]);
  next.sort(function (a, b) {
    return (orderOf(a.state) - orderOf(b.state))
      || a.name.toLowerCase().localeCompare(b.name.toLowerCase());
  });
  return next;
}

// A terse nmcli field escapes a colon as \: and a backslash as \\.
function unescapeField(text) {
  var out = "";
  for (var i = 0; i < text.length; i++) {
    var c = text.charAt(i);
    if (c === "\\" && i + 1 < text.length) {
      var next = text.charAt(i + 1);
      if (next === ":" || next === "\\") {
        out += next;
        i++;
        continue;
      }
    }
    out += c;
  }
  return out;
}

// Splits on unescaped colons only; the name may hold escaped ones.
function splitFields(line) {
  var fields = [];
  var current = "";
  for (var i = 0; i < line.length; i++) {
    var c = line.charAt(i);
    if (c === "\\" && i + 1 < line.length) {
      current += c + line.charAt(i + 1);
      i++;
      continue;
    }
    if (c === ":") {
      fields.push(current);
      current = "";
      continue;
    }
    current += c;
  }
  fields.push(current);
  return fields;
}

// Parses `nmcli -t -f NAME,UUID,TYPE connection show` into VPN profiles.
function parseProfiles(text) {
  if (typeof text !== "string" || text === "") {
    return [];
  }
  var profiles = [];
  var lines = text.split("\n");
  for (var i = 0; i < lines.length; i++) {
    if (lines[i] === "") {
      continue;
    }
    var fields = splitFields(lines[i]);
    if (fields.length !== 3) {
      continue;
    }
    var type = fields[2];
    if (!VPN_TYPES[type]) {
      continue;
    }
    var uuid = fields[1];
    if (!isValidUuid(uuid)) {
      continue;
    }
    profiles.push({ name: unescapeField(fields[0]), uuid: uuid, type: type });
  }
  return profiles;
}

// Parses `nmcli -t -f UUID,TYPE,STATE connection show --active` into
// a map of VPN UUID to "activated" or "activating".
function parseActive(text) {
  var active = {};
  if (typeof text !== "string" || text === "") {
    return active;
  }
  var lines = text.split("\n");
  for (var i = 0; i < lines.length; i++) {
    if (lines[i] === "") {
      continue;
    }
    var fields = splitFields(lines[i]);
    if (fields.length !== 3) {
      continue;
    }
    var uuid = fields[0];
    if (!VPN_TYPES[fields[1]] || !isValidUuid(uuid)) {
      continue;
    }
    if (fields[2] === "activated" || fields[2] === "activating") {
      active[uuid] = fields[2];
    }
  }
  return active;
}

function orderOf(state) {
  if (state === "connected") {
    return 0;
  }
  if (state === "connecting") {
    return 1;
  }
  return 2;
}

// Joins profiles with the active map; sorts connected first, then
// connecting, then ready, each group by name (case-insensitive).
function mergeProfiles(profiles, active) {
  var map = active || {};
  var merged = (profiles || []).map(function (profile) {
    var state = map[profile.uuid] === "activated" ? "connected"
      : map[profile.uuid] === "activating" ? "connecting" : "ready";
    return { name: profile.name, uuid: profile.uuid, type: profile.type, state: state };
  });
  merged.sort(function (a, b) {
    return (orderOf(a.state) - orderOf(b.state))
      || a.name.toLowerCase().localeCompare(b.name.toLowerCase());
  });
  return merged;
}

function actionFor(profile) {
  if (!profile || profile.state === "connecting") {
    return "none";
  }
  return profile.state === "connected" ? "disconnect" : "connect";
}

function statusText(profile) {
  if (!profile || profile.state === "ready") {
    return "Ready";
  }
  return profile.state === "connected" ? "Connected" : "Connecting...";
}

// Precedence: disabled, error, loading, empty, list.
function panelState(info) {
  var data = info || {};
  if (data.enabled === false) {
    return "disabled";
  }
  if (data.failed === true) {
    return "error";
  }
  if (data.loaded !== true) {
    return "loading";
  }
  return data.count > 0 ? "list" : "empty";
}
