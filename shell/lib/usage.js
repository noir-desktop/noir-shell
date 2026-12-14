.pragma library

// Pure Claude AI-usage logic for the bar item and the panel.
// The QML layer reads files and runs curl; every rule lives here so the
// tests need no Quickshell module and no network.
// Tested without a compositor by tst_usage.qml.

var TOKEN_RE = /^[A-Za-z0-9._~+/=-]+$/;
var EXPIRY_MARGIN_MS = 60000;
var DEFAULT_USER_AGENT = "claude-cli/2.1.281 (external, cli)";
var FIVE_HOURS_MS = 5 * 3600 * 1000;
var WEEK_MS = 7 * 24 * 3600 * 1000;

var WINDOW_ORDER = [
  { key: "five_hour", id: "session", lengthMs: FIVE_HOURS_MS },
  { key: "seven_day", id: "weekly", lengthMs: WEEK_MS },
  { key: "seven_day_opus", id: "weekly-opus", lengthMs: WEEK_MS },
  { key: "seven_day_sonnet", id: "weekly-sonnet", lengthMs: WEEK_MS }
];

var WINDOW_TITLES = {
  "session": "Session (5h)",
  "weekly": "Weekly",
  "weekly-opus": "Weekly Opus",
  "weekly-sonnet": "Weekly Sonnet"
};

function isPlainObject(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

function capitalize(text) {
  if (typeof text !== "string" || text === "") {
    return "";
  }
  return text.charAt(0).toUpperCase() + text.slice(1);
}

function isValidToken(token) {
  return typeof token === "string" && token !== "" && TOKEN_RE.test(token);
}

function isValidUserAgent(userAgent) {
  if (typeof userAgent !== "string" || userAgent === "" || userAgent.length > 200) {
    return false;
  }
  if (userAgent.indexOf('"') !== -1 || userAgent.indexOf("\\") !== -1) {
    return false;
  }
  for (var i = 0; i < userAgent.length; i++) {
    var code = userAgent.charCodeAt(i);
    if (code < 32 || code > 126) {
      return false;
    }
  }
  return true;
}

function claudeToken(data, nowMs) {
  var oauth = isPlainObject(data) ? data.claudeAiOauth : null;
  if (!isPlainObject(oauth) || !isValidToken(oauth.accessToken)) {
    return { ok: false, error: "claude-login" };
  }
  if (typeof oauth.expiresAt !== "number" || oauth.expiresAt - nowMs <= EXPIRY_MARGIN_MS) {
    return { ok: false, error: "claude-expired" };
  }
  return { ok: true, token: oauth.accessToken, plan: capitalize(oauth.subscriptionType) };
}

function parseWindow(key, entry) {
  if (!isPlainObject(entry)) {
    return null;
  }
  if (typeof entry.utilization !== "number" || !isFinite(entry.utilization)) {
    return null;
  }
  var endMs = null;
  if (typeof entry.resets_at === "string") {
    var parsed = Date.parse(entry.resets_at);
    endMs = isFinite(parsed) ? parsed : null;
  }
  var lengthMs = key.lengthMs;
  return {
    id: key.id,
    percent: entry.utilization,
    startMs: endMs !== null ? endMs - lengthMs : null,
    endMs: endMs
  };
}

function parseExtra(raw) {
  if (!isPlainObject(raw)) {
    return null;
  }
  var decimals = typeof raw.decimal_places === "number" && isFinite(raw.decimal_places) ? raw.decimal_places : 0;
  var scale = Math.pow(10, decimals);
  var usedCredits = typeof raw.used_credits === "number" && isFinite(raw.used_credits) ? raw.used_credits : 0;
  var limit = typeof raw.monthly_limit === "number" && isFinite(raw.monthly_limit) ? raw.monthly_limit / scale : 0;
  return {
    enabled: raw.is_enabled === true,
    used: usedCredits / scale,
    limit: limit,
    percent: typeof raw.utilization === "number" && isFinite(raw.utilization) ? raw.utilization : 0,
    currency: typeof raw.currency === "string" ? raw.currency : ""
  };
}

function parseClaudeUsage(data, plan, nowMs) {
  if (!isPlainObject(data)) {
    return { ok: false, error: "parse" };
  }
  var windows = [];
  for (var i = 0; i < WINDOW_ORDER.length; i++) {
    var window = parseWindow(WINDOW_ORDER[i], data[WINDOW_ORDER[i].key]);
    if (window !== null) {
      windows.push(window);
    }
  }
  if (windows.length === 0) {
    return { ok: false, error: "parse" };
  }
  return {
    ok: true,
    snapshot: {
      provider: "claude",
      plan: typeof plan === "string" ? plan : "",
      windows: windows,
      extra: parseExtra(data.extra_usage),
      fetchedAt: nowMs
    }
  };
}

function pace(window, nowMs) {
  if (!window || window.startMs === null || window.startMs === undefined
      || window.endMs === null || window.endMs === undefined) {
    return {};
  }
  var span = window.endMs - window.startMs;
  if (!(span > 0)) {
    return {};
  }
  var elapsed = Math.round(Math.min(100, Math.max(0, (nowMs - window.startMs) / span * 100)));
  return { elapsed: elapsed, delta: Math.round(window.percent) - elapsed };
}

function status(window, nowMs) {
  if (Math.round(window.percent) >= 90) {
    return "critical";
  }
  if (pace(window, nowMs).delta > 10) {
    return "ahead";
  }
  return "ok";
}

function project(snapshot, nowMs) {
  var ended = false;
  var windows = snapshot.windows.map(function (window) {
    if (window.endMs !== null && window.endMs !== undefined && window.endMs <= nowMs) {
      ended = true;
      return { id: window.id, percent: 0, startMs: null, endMs: null };
    }
    return window;
  });
  if (!ended) {
    return snapshot;
  }
  return {
    provider: snapshot.provider,
    plan: snapshot.plan,
    windows: windows,
    extra: snapshot.extra,
    fetchedAt: snapshot.fetchedAt
  };
}

function formatCountdown(ms) {
  var remaining = Math.max(0, Math.floor(ms));
  var days = Math.floor(remaining / 86400000);
  var hours = Math.floor((remaining % 86400000) / 3600000);
  var minutes = Math.floor((remaining % 3600000) / 60000);
  if (days >= 1) {
    return days + "d" + hours + "h";
  }
  if (hours >= 1) {
    return hours + "h" + minutes + "m";
  }
  if (minutes >= 1) {
    return minutes + "m";
  }
  return "<1m";
}

function formatUpdated(ageMs) {
  var age = Math.max(0, Math.floor(ageMs));
  if (age < 60000) {
    return "just now";
  }
  if (age < 3600000) {
    return Math.floor(age / 60000) + "m ago";
  }
  if (age < 86400000) {
    return Math.floor(age / 3600000) + "h ago";
  }
  return Math.floor(age / 86400000) + "d ago";
}

function paceCaption(window, nowMs) {
  if (window.endMs === null || window.endMs === undefined) {
    return "";
  }
  var text = "resets in " + formatCountdown(window.endMs - nowMs);
  var p = pace(window, nowMs);
  if (p.delta === undefined) {
    return text;
  }
  if (p.delta > 0) {
    return text + " · " + p.delta + " pts ahead";
  }
  if (p.delta < 0) {
    return text + " · " + (-p.delta) + " pts behind";
  }
  return text + " · on pace";
}

function formatMoney(used, limit, currency) {
  return used.toFixed(2) + " / " + limit.toFixed(2) + " " + currency;
}

function primaryWindow(snapshot) {
  if (!snapshot || !Array.isArray(snapshot.windows) || snapshot.windows.length === 0) {
    return null;
  }
  for (var i = 0; i < snapshot.windows.length; i++) {
    if (snapshot.windows[i].id === "session") {
      return snapshot.windows[i];
    }
  }
  return snapshot.windows[0];
}

function barLabel(snapshot, nowMs) {
  var projected = snapshot ? project(snapshot, nowMs) : null;
  var window = primaryWindow(projected);
  if (window === null) {
    return "--";
  }
  var label = String(Math.round(window.percent)) + "%";
  if (window.endMs !== null && window.endMs !== undefined) {
    label += " · " + formatCountdown(window.endMs - nowMs);
  }
  return label;
}

function windowTitle(id) {
  return WINDOW_TITLES[id] || id;
}

function buildCurlConfig(token, userAgent) {
  if (!isValidToken(token) || !isValidUserAgent(userAgent)) {
    return null;
  }
  return "header = \"Authorization: Bearer " + token + "\"\n"
    + "header = \"anthropic-beta: oauth-2025-04-20\"\n"
    + "header = \"User-Agent: " + userAgent + "\"\n";
}

function splitResponse(output) {
  var text = typeof output === "string" ? output : "";
  var index = text.lastIndexOf("\n");
  if (index === -1) {
    return { body: text, status: 0 };
  }
  var code = parseInt(text.slice(index + 1).trim(), 10);
  return { body: text.slice(0, index), status: isFinite(code) ? code : 0 };
}

function nextState(prev, outcome) {
  var kind = outcome ? outcome.kind : "";
  var hasSnapshot = outcome ? outcome.hasSnapshot === true : false;
  if (kind === "ok") {
    return { state: "ready", keepSnapshot: true };
  }
  if (kind === "login") {
    return { state: "signed-out", keepSnapshot: false };
  }
  if (kind === "expired" || kind === "denied") {
    return { state: "expired", keepSnapshot: false };
  }
  if (kind === "rate-limited" || kind === "offline" || kind === "parse") {
    if (hasSnapshot) {
      return { state: "stale", keepSnapshot: true };
    }
    return { state: "error", keepSnapshot: false };
  }
  return { state: prev, keepSnapshot: hasSnapshot };
}

function spokenUnit(value, singular, plural) {
  return value + " " + (value === 1 ? singular : plural);
}

function spokenCountdown(ms) {
  var remaining = Math.max(0, Math.floor(ms));
  var days = Math.floor(remaining / 86400000);
  var hours = Math.floor((remaining % 86400000) / 3600000);
  var minutes = Math.floor((remaining % 3600000) / 60000);
  if (days >= 1) {
    return spokenUnit(days, "day", "days") + " " + spokenUnit(hours, "hour", "hours");
  }
  if (hours >= 1) {
    return spokenUnit(hours, "hour", "hours") + " " + spokenUnit(minutes, "minute", "minutes");
  }
  if (minutes >= 1) {
    return spokenUnit(minutes, "minute", "minutes");
  }
  return "less than a minute";
}

function describeWindow(window, nowMs) {
  var text = windowTitle(window.id) + ", " + Math.round(window.percent) + " percent";
  if (window.endMs === null || window.endMs === undefined) {
    return text;
  }
  text += ", resets in " + spokenCountdown(window.endMs - nowMs);
  var p = pace(window, nowMs);
  if (p.delta === undefined) {
    return text;
  }
  if (p.delta > 0) {
    return text + ", " + p.delta + " points ahead";
  }
  if (p.delta < 0) {
    return text + ", " + (-p.delta) + " points behind";
  }
  return text + ", on pace";
}
