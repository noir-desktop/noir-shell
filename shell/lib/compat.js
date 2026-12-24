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

// One protocol frame per request kind. Every frame ends with a newline
// so the socket write is a single line.
function helloFrame() {
  return JSON.stringify({ op: "hello", proto: PROTO }) + "\n";
}

function subFrame(id, topic) {
  return JSON.stringify({ id: id, op: "sub", topic: topic }) + "\n";
}

function reqFrame(id, cmd, args) {
  return JSON.stringify({ id: id, op: "req", cmd: cmd, args: args || {} }) + "\n";
}

var MAX_OFFLINE_QUEUE = 32;

// Queue a request made while the socket is down. Returns false when
// the queue is full and the caller must fail fast instead of waiting.
function enqueueOffline(queue, item) {
  if (!(queue instanceof Array) || queue.length >= MAX_OFFLINE_QUEUE) {
    return false;
  }
  queue.push(item);
  return true;
}

// Classify one decoded line for the client: hello answers, pushed
// snapshots, request replies (ok or daemon error codes) and anything
// else, including wrong-protocol errors, as invalid.
function routeMessage(message) {
  if (message === null || typeof message !== "object" || message instanceof Array) {
    return { kind: "invalid" };
  }
  if (message.op === "hello") {
    return { kind: "hello", message: message };
  }
  if (isSnapshot(message)) {
    return { kind: "snapshot", topic: message.topic };
  }
  if (message.id !== undefined && message.ok !== undefined) {
    return {
      kind: "reply",
      id: message.id,
      ok: message.ok === true,
      data: message.data !== undefined ? message.data : null,
      code: typeof message.code === "string" ? message.code : "",
      message: typeof message.message === "string" ? message.message : ""
    };
  }
  return { kind: "invalid" };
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

// True only when the parsed capabilities object says the compositor
// supports `flag`. Missing capabilities (daemon not connected yet) and
// unknown flags count as unsupported.
function supports(capabilities, flag) {
  if (capabilities === null || capabilities === undefined || typeof capabilities !== "object") {
    return false;
  }
  return capabilities[flag] === true;
}

// True while the client must dial the daemon again: it has a socket path
// and the daemon has not greeted it yet.
function redialDue(greeted, socketPath) {
  return typeof socketPath === "string" && socketPath !== "" && greeted !== true;
}

// True when a frame can go out: the socket is connected and the frame is a
// non-empty string.
function canWrite(connected, frame) {
  return connected === true && typeof frame === "string" && frame !== "";
}
