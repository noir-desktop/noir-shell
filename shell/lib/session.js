.pragma library

// Session menu commands and selection. The commands live in
// session.commands.* with fixed defaults; each entry is a non-empty array
// of non-empty strings run with no shell. Tested without a compositor.

var ACTIONS = [
  { id: "lock", label: "Lock", icon: "lock", destructive: false },
  { id: "sleep", label: "Sleep", icon: "moon", destructive: false },
  { id: "restart", label: "Restart", icon: "rotate-cw", destructive: false },
  { id: "shutdown", label: "Shutdown", icon: "power", destructive: true },
  { id: "logout", label: "Logout", icon: "log-out", destructive: false }
];

var DEFAULT_COMMANDS = {
  lock: ["noir-lock"],
  sleep: ["systemctl", "suspend"],
  restart: ["systemctl", "reboot"],
  shutdown: ["systemctl", "poweroff"],
  logout: ["umbriel", "msg", "session-quit", "skip-confirmation"]
};

function defaultCommands() {
  var copy = {};
  for (var i = 0; i < ACTIONS.length; i++) {
    copy[ACTIONS[i].id] = DEFAULT_COMMANDS[ACTIONS[i].id].slice();
  }
  return copy;
}

// True when the logout command is the stock compositor logout the
// daemon runs itself. Custom logout commands keep spawning so user
// overrides keep working.
function isDefaultLogout(command) {
  if (!Array.isArray(command)) {
    return false;
  }
  var stock = DEFAULT_COMMANDS.logout;
  if (command.length !== stock.length) {
    return false;
  }
  for (var i = 0; i < stock.length; i++) {
    if (command[i] !== stock[i]) {
      return false;
    }
  }
  return true;
}

function isPlainObject(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

// Same rule as the launcher and audio settings commands: a non-empty
// array of non-empty strings. Kept local so config.js can import this
// module without a circular dependency.
function isCommandArray(value) {
  if (!Array.isArray(value) || value.length === 0) {
    return false;
  }
  for (var i = 0; i < value.length; i++) {
    if (typeof value[i] !== "string" || value[i] === "") {
      return false;
    }
  }
  return true;
}

function parseSessionCommands(raw) {
  if (raw === undefined) {
    return { value: defaultCommands(), valid: true };
  }
  if (!isPlainObject(raw)) {
    return { value: defaultCommands(), valid: false };
  }
  var commands = raw.commands;
  if (commands === undefined) {
    return { value: defaultCommands(), valid: true };
  }
  if (!isPlainObject(commands)) {
    return { value: defaultCommands(), valid: false };
  }
  var value = defaultCommands();
  var valid = true;
  for (var key in commands) {
    var known = false;
    for (var i = 0; i < ACTIONS.length; i++) {
      if (ACTIONS[i].id === key) {
        known = true;
        break;
      }
    }
    if (!known) {
      valid = false;
      continue;
    }
    if (isCommandArray(commands[key])) {
      value[key] = commands[key].slice();
    } else {
      valid = false;
    }
  }
  return { value: value, valid: valid };
}

function moveSelection(current, delta, count) {
  if (typeof count !== "number" || !isFinite(count) || count <= 0) {
    return 0;
  }
  return ((current + delta) % count + count) % count;
}
