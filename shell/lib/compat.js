.pragma library

// Pure protocol helpers for the `noir-compat serve` client: frame
// encode and decode, the reconnect backoff sequence and the
// capabilities parser. The socket itself lives in CompatClient.qml.

var PROTO = "noir-compat/1";
var MAX_LINE = 1024 * 1024;

// Reconnect waits in milliseconds: fast first retries, then a steady
// five second poll. Indexed by attempts since the last connection.
function backoffSequence() {
  return [500, 1000, 2000, 4000, 5000];
}

function backoffFor(attempt) {
  var steps = backoffSequence();
  if (typeof attempt !== "number" || !(attempt >= 0)) {
    return steps[0];
  }
  var index = Math.min(Math.floor(attempt), steps.length - 1);
  return steps[index];
}

// Encode one request frame. Returns "" for anything unserializable so
// the client never writes a partial line.
function encodeFrame(value) {
  if (value === null || typeof value !== "object") {
    return "";
  }
  try {
    return JSON.stringify(value);
  } catch (_) {
    return "";
  }
}

// Decode one socket line. Returns the object, or null for blank,
// oversized and malformed lines.
function decodeFrame(line) {
  if (typeof line !== "string" || line === "" || line.length > MAX_LINE) {
    return null;
  }
  try {
    var parsed = JSON.parse(line);
    if (parsed === null || typeof parsed !== "object" || parsed instanceof Array) {
      return null;
    }
    return parsed;
  } catch (_) {
    return null;
  }
}

// True for a pushed snapshot line the shell parses.
function isSnapshot(message) {
  return message !== null && typeof message === "object"
    && typeof message.topic === "string"
    && (message.topic === "workspaces" || message.topic === "outputs");
}

// Validate the hello capabilities object. Returns the flags with the
// compositor name, or null when the shape is wrong.
function parseCapabilities(message) {
  if (message === null || typeof message !== "object" || message instanceof Array) {
    return null;
  }
  if (message.op !== "hello" || message.proto !== PROTO) {
    return null;
  }
  var caps = message.capabilities;
  if (caps === null || typeof caps !== "object" || caps instanceof Array) {
    return null;
  }
  var flags = ["corner_radius", "output_position", "workspace_events", "blur_switch",
    "keybinds", "keybinds_list", "shortcuts_inhibit"];
  var parsed = {
    compositor: typeof message.compositor === "string" ? message.compositor : ""
  };
  if (parsed.compositor === "") {
    return null;
  }
  for (var i = 0; i < flags.length; i++) {
    if (typeof caps[flags[i]] !== "boolean") {
      return null;
    }
    parsed[flags[i]] = caps[flags[i]];
  }
  return parsed;
}
