.pragma library

var BUSCTL_BASE = [
  "busctl",
  "--system",
  "--timeout=5s",
  "--json=short",
  "call",
  "org.freedesktop.login1",
  "/org/freedesktop/login1",
  "org.freedesktop.login1.Manager"
];

function createState() {
  return {
    enabled: false,
    delayMinutes: 30,
    armedAtMs: 0,
    isIdle: false,
    intervalId: 0,
    attemptedIntervalId: 0,
    pendingIntervalId: 0,
    inFlight: false,
    phase: "idle"
  };
}

function parseCanHibernate(text) {
  if (typeof text !== "string" || text.trim() === "") {
    return false;
  }
  var parsed;
  try {
    parsed = JSON.parse(text);
  } catch (e) {
    return false;
  }
  if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
    return false;
  }
  return parsed.type === "s" &&
    Array.isArray(parsed.data) &&
    parsed.data.length === 1 &&
    parsed.data[0] === "yes";
}

function parseHasLockObserver(text, uid) {
  if (typeof text !== "string" || text.trim() === "") {
    return false;
  }
  if (!Number.isInteger(uid) || uid < 0) {
    return false;
  }
  var parsed;
  try {
    parsed = JSON.parse(text);
  } catch (e) {
    return false;
  }
  if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
    return false;
  }
  if (parsed.type !== "a(ssssuu)" || !Array.isArray(parsed.data) || parsed.data.length < 1) {
    return false;
  }
  var rows = parsed.data[0];
  if (!Array.isArray(rows)) {
    return false;
  }
  for (var i = 0; i < rows.length; i++) {
    var row = rows[i];
    if (
      Array.isArray(row) &&
      row.length === 6 &&
      row[0] === "sleep" &&
      row[1] === "noir-lock" &&
      row[3] === "delay" &&
      row[4] === uid
    ) {
      return true;
    }
  }
  return false;
}

function reconfigure(state, options) {
  state.intervalId += 1;
  state.pendingIntervalId = 0;
  state.phase = "idle";
  state.isIdle = false;
  state.enabled = !!(options && options.enabled);
  state.delayMinutes = options && Number.isInteger(options.delayMinutes) ? options.delayMinutes : 30;
  state.armedAtMs = state.enabled && options && typeof options.nowMs === "number" ? options.nowMs : 0;
}

function startPreflight(state) {
  state.attemptedIntervalId = state.intervalId;
  state.pendingIntervalId = state.intervalId;
  state.phase = "preflight_can_hibernate";
  state.inFlight = true;
  return { action: "check_can_hibernate", intervalId: state.intervalId };
}

function onIdleChanged(state, isIdle, nowMs) {
  state.isIdle = !!isIdle;
  if (!state.isIdle) {
    state.intervalId += 1;
    state.pendingIntervalId = 0;
    state.phase = "idle";
    return { action: "cancel_deadline" };
  }
  if (!state.enabled || state.inFlight || state.attemptedIntervalId === state.intervalId) {
    return { action: "none" };
  }
  var requiredMs = state.delayMinutes * 60000;
  var elapsedMs = nowMs - state.armedAtMs;
  if (elapsedMs < requiredMs) {
    state.phase = "waiting_deadline";
    state.pendingIntervalId = state.intervalId;
    return {
      action: "schedule_deadline",
      delayMs: requiredMs - elapsedMs,
      intervalId: state.intervalId
    };
  }
  return startPreflight(state);
}

function onDeadlineExpired(state, intervalId, nowMs) {
  if (
    !state.enabled ||
    !state.isIdle ||
    state.inFlight ||
    intervalId !== state.intervalId ||
    state.phase !== "waiting_deadline" ||
    state.attemptedIntervalId === state.intervalId
  ) {
    if (intervalId === state.intervalId && state.phase === "waiting_deadline") {
      state.phase = "idle";
    }
    return { action: "none" };
  }
  var requiredMs = state.delayMinutes * 60000;
  var elapsedMs = nowMs - state.armedAtMs;
  if (elapsedMs < requiredMs) {
    return {
      action: "schedule_deadline",
      delayMs: requiredMs - elapsedMs,
      intervalId: state.intervalId
    };
  }
  return startPreflight(state);
}

function onCanHibernateResult(state, intervalId, exitCode, stdout) {
  state.inFlight = false;
  if (
    !state.enabled ||
    !state.isIdle ||
    intervalId !== state.intervalId ||
    intervalId !== state.pendingIntervalId ||
    state.phase !== "preflight_can_hibernate"
  ) {
    if (state.phase === "preflight_can_hibernate" && intervalId === state.pendingIntervalId) {
      state.phase = "idle";
    }
    return { action: "none" };
  }
  if (exitCode !== 0 || !parseCanHibernate(stdout)) {
    state.phase = "idle";
    return {
      action: "report_failure",
      kind: "capability",
      message: "Hibernation is unavailable on this system"
    };
  }
  state.phase = "preflight_observer";
  state.inFlight = true;
  return { action: "check_observer", intervalId: intervalId };
}

function onObserverResult(state, intervalId, exitCode, stdout, uid) {
  state.inFlight = false;
  if (
    !state.enabled ||
    !state.isIdle ||
    intervalId !== state.intervalId ||
    intervalId !== state.pendingIntervalId ||
    state.phase !== "preflight_observer"
  ) {
    if (state.phase === "preflight_observer" && intervalId === state.pendingIntervalId) {
      state.phase = "idle";
    }
    return { action: "none" };
  }
  if (exitCode !== 0 || !parseHasLockObserver(stdout, uid)) {
    state.phase = "idle";
    return {
      action: "report_failure",
      kind: "observer",
      message: "noir-lock sleep observer is not active"
    };
  }
  state.phase = "requesting";
  state.inFlight = true;
  return { action: "request_hibernate", intervalId: intervalId };
}

function onHibernateResult(state, intervalId, exitCode) {
  state.inFlight = false;
  state.phase = "idle";
  if (exitCode !== 0) {
    return {
      action: "report_failure",
      kind: "request",
      message: "logind rejected the Hibernate request"
    };
  }
  return { action: "succeeded" };
}
