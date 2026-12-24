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

// The eleven panels owned by a bar. anyPanelOpen reads them off the holder
// so the bar keeps one panelOpen property instead of eleven open terms.
var OWNED_PANEL_PROPS = ["clockPanel", "mediaPanel", "weatherPanel", "settingsPanel",
  "audioPanel", "bluetoothPanel", "brightnessPanel", "wifiPanel", "vpnPanel",
  "batteryPanel", "updatesPanel"];

function anyPanelOpen(holder) {
  if (!holder) {
    return false;
  }
  for (var i = 0; i < OWNED_PANEL_PROPS.length; i++) {
    var panel = holder[OWNED_PANEL_PROPS[i]];
    if (panel && panel.open === true) {
      return true;
    }
  }
  return false;
}

// Plugin panels owned by this bar: keep input order, drop duplicates,
// and never throw on bad input or a throwing predicate.
function ownedPluginIds(enabledIds, ownsFn) {
  if (!Array.isArray(enabledIds) || typeof ownsFn !== "function") {
    return [];
  }
  var out = [];
  for (var i = 0; i < enabledIds.length; i++) {
    var id = enabledIds[i];
    var owned = false;
    try {
      owned = ownsFn(id) === true;
    } catch (e) {
      continue;
    }
    if (owned && out.indexOf(id) === -1) {
      out.push(id);
    }
  }
  return out;
}
