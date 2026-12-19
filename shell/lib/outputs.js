.pragma library

function recordFailure(records, name, nowMs) {
  const next = Object.assign({}, records || {});
  if (!Object.prototype.hasOwnProperty.call(next, name)) {
    next[name] = {attempts: 0, since: nowMs};
  }
  return next;
}

function clearFailure(records, name) {
  const next = Object.assign({}, records || {});
  delete next[name];
  return next;
}

function recordRetry(records, name, kind) {
  const next = Object.assign({}, records || {});
  if (!Object.prototype.hasOwnProperty.call(next, name)) {
    return next;
  }
  const record = next[name];
  next[name] = {
    attempts: kind === "timer" ? record.attempts + 1 : 0,
    since: record.since
  };
  return next;
}

function retryDue(record, kind) {
  if (!record) {
    return false;
  }
  return kind === "change" ? true : kind === "timer" ? record.attempts < 3 : false;
}

function withoutNames(screens, names) {
  const excluded = new Set(names || []);
  return (screens || []).filter(screen =>
    screen && !excluded.has(screen.name)
  );
}

function pruneRecords(records, names) {
  const connected = new Set(names || []);
  const next = {};
  for (const name of Object.keys(records || {})) {
    if (connected.has(name)) {
      next[name] = Object.assign({}, records[name]);
    }
  }
  return next;
}

function isValidOutputName(name) {
  if (typeof name !== "string" || name.length < 1 || name.length > 64) {
    return false;
  }
  for (let i = 0; i < name.length; i++) {
    const code = name.charCodeAt(i);
    if (code < 32 || code > 126) {
      return false;
    }
  }
  return true;
}
