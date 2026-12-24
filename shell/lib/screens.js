.pragma library

function select(screens, monitor) {
  return monitor ? screens.filter(screen => screen.name === monitor) : screens;
}

function connectedList(screens) {
  var list = (screens && typeof screens.filter === "function") ? screens : [];
  return list.filter(screen => screen && typeof screen.name === "string" && screen.name !== "");
}

// The listed connected outputs; every connected output when the list is
// empty. Names that are not connected are ignored.
function selectMany(screens, monitors) {
  var connected = connectedList(screens);
  if (!Array.isArray(monitors) || monitors.length === 0) {
    return connected;
  }
  return connected.filter(screen => monitors.indexOf(screen.name) !== -1);
}

// Outputs that get bars: the listed connected outputs, or every connected
// output when the list is empty or none of its names is connected.
function barOutputs(screens, monitors) {
  var picked = selectMany(screens, monitors);
  return picked.length > 0 ? picked : connectedList(screens);
}

// Every screen not in the given output list.
function excludingMany(screens, outputs) {
  var names = ((Array.isArray(outputs) ? outputs : [])).map(screen => screen && screen.name);
  var connected = connectedList(screens);
  return connected.filter(screen => names.indexOf(screen.name) === -1);
}

function excluding(screens, monitor) {
  if (!monitor || !screens || typeof screens.filter !== "function") {
    return [];
  }
  return screens.filter(screen => screen && screen.name !== monitor);
}

function focusedOutput(line) {
  try {
    const snapshot = JSON.parse(line);
    if (!snapshot || !Array.isArray(snapshot.data)) {
      return "";
    }
    const workspace = snapshot.data.find(item => item && item.focused === true &&
      typeof item.output === "string" && item.output !== "");
    return workspace ? workspace.output : "";
  } catch (_) {
    return "";
  }
}
