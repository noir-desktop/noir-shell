.pragma library

// Panel id rules for the four independent content panels. Pure logic,
// tested without a compositor.

var PANEL_IDS = ["clock", "media", "weather", "settings"];

function isKnownPanel(id) {
  return typeof id === "string" && PANEL_IDS.indexOf(id) !== -1;
}

function clickPanelId(button) {
  if (button === 2 || button === 4) {
    return "settings";
  }
  return "";
}

// Media panel spectrum demand: registered only while the panel is open
// and its artwork card is visible. Released at the start of close, even
// if the panel content stays loaded for the exit animation.
function mediaPanelDemand(open, artVisible) {
  return open === true && artVisible === true;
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
