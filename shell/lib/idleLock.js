.pragma library

function createState() {
  return {
    enabled: false,
    delayMinutes: 15,
    armedAtMs: 0,
    isIdle: false,
    intervalId: 0,
    attemptedIntervalId: 0,
    pendingIntervalId: 0,
    phase: "idle"
  };
}

function reconfigure(state, options) {
  state.intervalId += 1;
  state.pendingIntervalId = 0;
  state.phase = "idle";
  state.isIdle = false;
  state.enabled = !!(options && options.enabled);
  state.delayMinutes = options && Number.isInteger(options.delayMinutes) ? options.delayMinutes : 15;
  state.armedAtMs = state.enabled && options && typeof options.nowMs === "number" ? options.nowMs : 0;
}

function requestLock(state) {
  state.attemptedIntervalId = state.intervalId;
  state.pendingIntervalId = 0;
  state.phase = "idle";
  return { action: "request_lock", intervalId: state.intervalId };
}

function onIdleChanged(state, isIdle, nowMs) {
  state.isIdle = !!isIdle;
  if (!state.isIdle) {
    state.intervalId += 1;
    state.pendingIntervalId = 0;
    state.phase = "idle";
    return { action: "cancel_deadline" };
  }
  if (!state.enabled || state.attemptedIntervalId === state.intervalId) {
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
  return requestLock(state);
}

function onDeadlineExpired(state, intervalId, nowMs) {
  if (
    !state.enabled ||
    !state.isIdle ||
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
  return requestLock(state);
}
