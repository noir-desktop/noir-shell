.pragma library
.import QtQml 2.15 as Qml
.import "wallpaper.js" as WallpaperLogic

var AVATAR_EXTENSIONS = [".png", ".jpg", ".jpeg", ".webp"];

function displayName(name, user) {
  if (typeof name === "string" && name !== "") {
    return name;
  }
  if (typeof user === "string" && user !== "") {
    return user;
  }
  return "user";
}

// System account name for a login from /etc/passwd text: the first GECOS
// field, or the login when it is empty or missing. Mirrors noir-lock.
function systemDisplayName(passwdText, login) {
  if (typeof login !== "string" || login === "") {
    return "user";
  }
  if (typeof passwdText === "string" && passwdText !== "") {
    var lines = passwdText.split("\n");
    for (var i = 0; i < lines.length; i++) {
      var fields = lines[i].split(":");
      if (fields.length > 4 && fields[0] === login) {
        var full = fields[4].split(",")[0].trim();
        return full !== "" ? full : login;
      }
    }
  }
  return login;
}

function avatarPath(path, home) {
  if (typeof path === "string" && path !== "") {
    return WallpaperLogic.expandDirectory(path, home);
  }
  if (typeof home !== "string" || home === "") {
    return "";
  }
  return home.replace(/\/+$/, "") + "/.face.icon";
}

function isAvatarImage(name) {
  if (typeof name !== "string" || name === "") {
    return false;
  }
  var lower = name.toLowerCase();
  for (var i = 0; i < AVATAR_EXTENSIONS.length; i++) {
    var ext = AVATAR_EXTENSIONS[i];
    if (lower.length > ext.length && lower.slice(-ext.length) === ext) {
      return true;
    }
  }
  return false;
}

function formatUptimeLong(seconds) {
  if (typeof seconds !== "number" || !isFinite(seconds) || seconds < 0) {
    return null;
  }
  const total = Math.floor(seconds);
  const days = Math.floor(total / 86400);
  const hours = Math.floor((total % 86400) / 3600);
  const minutes = Math.floor((total % 3600) / 60);
  const parts = [];
  if (days > 0) {
    parts.push(days === 1 ? "1 day" : days + " days");
  }
  if (hours > 0) {
    parts.push(hours === 1 ? "1 hour" : hours + " hours");
  }
  if (minutes > 0) {
    parts.push(minutes === 1 ? "1 minute" : minutes + " minutes");
  }
  if (parts.length === 0) {
    return "up less than a minute";
  }
  return "up " + parts.join(", ");
}

function parseUptimeSeconds(text) {
  if (typeof text !== "string") {
    return null;
  }
  const first = text.trim().split(/\s+/)[0];
  const value = parseFloat(first);
  if (!isFinite(value) || value < 0) {
    return null;
  }
  return value;
}

function compositorName(value) {
  if (typeof value !== "string" || value === "") {
    return "Wayland";
  }
  const first = value.split(":")[0];
  return first === "" ? "Wayland" : first;
}

function initial(name) {
  if (typeof name !== "string" || name === "") {
    return "?";
  }
  return name[0].toUpperCase();
}

function splitTime(date, locale) {
  const text = date.toLocaleTimeString(locale, locale.timeFormat(Qml.Locale.ShortFormat));
  const match = text.match(/(\d+):(\d+)\s*([AaPp])\.?\s*[Mm]?\.?/);
  if (match) {
    const suffix = match[3] ? (match[3].toUpperCase() === "A" ? "AM" : "PM") : "";
    if (suffix !== "") {
      return { hour: String(parseInt(match[1], 10)), minute: match[2].padStart(2, "0"), suffix: suffix };
    }
  }
  const plain = text.match(/(\d+):(\d+)/);
  if (plain) {
    return { hour: plain[1].padStart(2, "0"), minute: plain[2].padStart(2, "0"), suffix: "" };
  }
  return { hour: "", minute: "", suffix: "" };
}

function accountsUserPath(stdout) {
  if (typeof stdout !== "string") {
    return "";
  }
  const match = stdout.match(/"(\/org\/freedesktop\/Accounts\/User[A-Za-z0-9_]+)"/);
  return match ? match[1] : "";
}

function accountsSetArgs(userPath, method, value) {
  if (typeof userPath !== "string" || userPath.indexOf("/org/freedesktop/Accounts/User") !== 0) {
    return [];
  }
  if (method !== "SetRealName" && method !== "SetIconFile") {
    return [];
  }
  return ["busctl", "call", "org.freedesktop.Accounts", userPath, "org.freedesktop.Accounts.User", method, "s", typeof value === "string" ? value : ""];
}
