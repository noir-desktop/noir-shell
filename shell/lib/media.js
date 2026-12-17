.pragma library

var MAX_LENGTH_SECONDS = 604800;
var MIN_BAR_WIDTH = 1000;
var MAX_ART_URL_LENGTH = 2048;
var MARQUEE_MAX_WIDTH = 188;
var MARQUEE_PX_PER_SECOND = 35;
var MARQUEE_PAUSE_MS = 1200;

function isFiniteNumber(value) {
  return typeof value === "number" && isFinite(value);
}

function formatTime(seconds) {
  if (!isFiniteNumber(seconds) || seconds < 0) {
    return "0:00";
  }
  var total = Math.floor(seconds);
  var hours = Math.floor(total / 3600);
  var minutes = Math.floor((total % 3600) / 60);
  var secs = total % 60;
  var mm = hours > 0 ? (minutes < 10 ? "0" + minutes : "" + minutes) : "" + minutes;
  var ss = secs < 10 ? "0" + secs : "" + secs;
  if (hours > 0) {
    return hours + ":" + mm + ":" + ss;
  }
  return mm + ":" + ss;
}

function lengthKnown(length) {
  if (!isFiniteNumber(length) || length <= 0 || length > MAX_LENGTH_SECONDS) {
    return false;
  }
  return true;
}

function progress(position, length) {
  if (!lengthKnown(length) || !isFiniteNumber(position)) {
    return 0;
  }
  if (position <= 0) {
    return 0;
  }
  if (position >= length) {
    return 1;
  }
  return position / length;
}

function seekTarget(fraction, length) {
  if (!lengthKnown(length) || !isFiniteNumber(fraction)) {
    return null;
  }
  var clamped = fraction;
  if (clamped < 0) {
    clamped = 0;
  }
  if (clamped > 1) {
    clamped = 1;
  }
  return Math.round(clamped * length);
}

// Pointer position on a flat seek bar as a 0..1 fraction, clamped.
function seekFractionAt(x, width) {
  if (!isFiniteNumber(x) || !isFiniteNumber(width) || width <= 0) {
    return 0;
  }
  if (x <= 0) {
    return 0;
  }
  if (x >= width) {
    return 1;
  }
  return x / width;
}

function seekByTarget(position, delta, length) {
  if (!lengthKnown(length) || !isFiniteNumber(position) || !isFiniteNumber(delta)) {
    return null;
  }
  var next = position + delta;
  if (next < 0) {
    next = 0;
  }
  if (next > length) {
    next = length;
  }
  return next;
}

function artSource(url) {
  if (typeof url !== "string" || url === "" || url.length > MAX_ART_URL_LENGTH) {
    return "";
  }
  for (var i = 0; i < url.length; i++) {
    var code = url.charCodeAt(i);
    if (code < 32 || code === 127) {
      return "";
    }
  }
  if (url.indexOf("file:///") === 0 && url.length > 8) {
    return url;
  }
  if (url.indexOf("https://") === 0 && url.length > 8) {
    return url;
  }
  return "";
}

function hasTitle(player) {
  return !!player && typeof player.title === "string" && player.title.trim() !== "";
}

function pickPlayer(players, lastActiveId) {
  if (!Array.isArray(players) || players.length === 0) {
    return null;
  }
  var i;
  for (i = 0; i < players.length; i++) {
    if (players[i] && players[i].state === "playing" && players[i].id === lastActiveId) {
      return players[i];
    }
  }
  var playing = null;
  for (i = 0; i < players.length; i++) {
    if (players[i] && players[i].state === "playing") {
      playing = players[i];
    }
  }
  if (playing) {
    return playing;
  }
  for (i = 0; i < players.length; i++) {
    if (players[i] && players[i].id === lastActiveId && (players[i].state === "paused" || hasTitle(players[i]))) {
      return players[i];
    }
  }
  for (i = 0; i < players.length; i++) {
    if (players[i] && players[i].state === "paused") {
      return players[i];
    }
  }
  for (i = 0; i < players.length; i++) {
    if (hasTitle(players[i])) {
      return players[i];
    }
  }
  return null;
}

function barLabel(title, identity) {
  var trimmed = typeof title === "string" ? title.trim() : "";
  if (trimmed !== "") {
    return trimmed;
  }
  if (typeof identity === "string" && identity.trim() !== "") {
    return identity.trim();
  }
  return "";
}

function displayTitle(title) {
  var trimmed = typeof title === "string" ? title.trim() : "";
  if (trimmed === "") {
    return "Unknown title";
  }
  return trimmed;
}

function describe(state, title, artist) {
  var base = displayTitle(title);
  if (typeof artist === "string" && artist.trim() !== "") {
    base += " by " + artist.trim();
  }
  return base + ", " + state;
}

function playIconName(state) {
  return state === "playing" ? "pause" : "play";
}

function playLabel(state) {
  return state === "playing" ? "Pause" : "Play";
}

function chipIconName(state) {
  if (state === "playing") {
    return "play";
  }
  if (state === "paused") {
    return "pause";
  }
  return "music";
}

// Bar title ticker: scrolls only the overflowing tail while the track
// plays. Duration scales with the distance so the speed stays constant.
function marqueeOverflow(fullWidth, visibleWidth) {
  if (!isFiniteNumber(fullWidth) || !isFiniteNumber(visibleWidth)) {
    return 0;
  }
  return Math.max(0, fullWidth - visibleWidth);
}

function marqueeDurationMs(overflow) {
  if (!isFiniteNumber(overflow) || overflow <= 0) {
    return 0;
  }
  return Math.round(overflow / MARQUEE_PX_PER_SECOND * 1000);
}

function marqueeScrolling(overflow, playing, motionSpeed) {
  return isFiniteNumber(overflow) && overflow > 0 && playing === true
    && typeof motionSpeed === "number" && isFinite(motionSpeed) && motionSpeed > 0;
}

// Hardware key dispatch gates: one shared check for IPC handlers,
// the bar and the Media controls so all three stay consistent.
function controllable(caps) {
  return !!caps && caps.canControl !== false;
}

function allowPlayPause(caps) {
  return controllable(caps) && caps.canTogglePlaying === true;
}

function allowNext(caps) {
  return controllable(caps) && caps.canGoNext === true;
}

function allowPrevious(caps) {
  return controllable(caps) && caps.canGoPrevious === true;
}

function allowPause(caps, state) {
  return controllable(caps) && caps.canPause === true && state === "playing";
}

function allowStop(caps, state) {
  return controllable(caps) && (state === "playing" || state === "paused");
}

function barVisible(width, enabled, hasPlayer) {
  return enabled === true && hasPlayer === true && isFiniteNumber(width) && width >= MIN_BAR_WIDTH;
}

function matchStream(identity, dbusName, streams) {
  if (!Array.isArray(streams) || streams.length === 0) {
    return null;
  }
  var idLower = typeof identity === "string" ? identity.trim().toLowerCase() : "";
  var dbusLower = typeof dbusName === "string" ? dbusName.toLowerCase() : "";
  var i;
  if (idLower !== "") {
    for (i = 0; i < streams.length; i++) {
      if (streams[i] && typeof streams[i].name === "string" && streams[i].name.toLowerCase() === idLower) {
        return streams[i];
      }
    }
    for (i = 0; i < streams.length; i++) {
      if (streams[i] && typeof streams[i].name === "string") {
        var nameLower = streams[i].name.toLowerCase();
        if (nameLower.indexOf(idLower) !== -1 || idLower.indexOf(nameLower) !== -1) {
          return streams[i];
        }
      }
    }
  }
  if (dbusLower !== "") {
    for (i = 0; i < streams.length; i++) {
      if (streams[i] && typeof streams[i].name === "string") {
        var token = streams[i].name.toLowerCase().split(" ")[0];
        if (token.length >= 3 && dbusLower.indexOf(token) !== -1) {
          return streams[i];
        }
      }
    }
  }
  return null;
}
