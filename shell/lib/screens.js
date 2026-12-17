.pragma library

function select(screens, monitor) {
  return monitor ? screens.filter(screen => screen.name === monitor) : screens;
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
