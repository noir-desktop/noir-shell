.pragma library

// Panel id rules for the four independent content panels. Pure logic,
// tested without a compositor.

var PANEL_IDS = ["clock", "media", "weather", "settings"];

function isKnownPanel(id) {
  return typeof id === "string" && PANEL_IDS.indexOf(id) !== -1;
}

function clickPanelId(button) {
  if (button === 2) {
    return "clock";
  }
  if (button === 4) {
    return "settings";
  }
  return "";
}

function nextPanel(current, requested) {
  if (requested === current) {
    return "";
  }
  if (isKnownPanel(requested)) {
    return requested;
  }
  return current;
}
