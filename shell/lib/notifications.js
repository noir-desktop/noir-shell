.pragma library

function expireSeconds(raw, rawIsMs) {
  if (raw <= 0) {
    return raw;
  }
  return rawIsMs ? raw / 1000 : raw;
}

function toastPolicy(entry, options) {
  const opts = options || {};
  const dnd = !!opts.dnd;
  const defaultSeconds = opts.defaultSeconds > 0 ? opts.defaultSeconds : 5;
  const critical = entry && entry.urgency === "critical";
  const show = critical ? true : !dnd;
  const rawSeconds = entry && entry.expireSeconds > 0 ? entry.expireSeconds : 0;
  const seconds = rawSeconds > 0 ? rawSeconds : (critical ? 0 : defaultSeconds);
  return { show: show, seconds: seconds };
}

function toastIds(entries, max) {
  if (!entries || max <= 0) {
    return [];
  }
  return entries.slice(0, max).map(entry => entry.id);
}

function syncModel(model, keys) {
  for (let i = model.count - 1; i >= 0; i--) {
    if (!keys.includes(model.get(i).entryKey)) {
      model.remove(i);
    }
  }
  for (let i = 0; i < keys.length; i++) {
    let row = i;
    while (row < model.count && model.get(row).entryKey !== keys[i]) {
      row++;
    }
    if (row === model.count) {
      model.insert(i, { entryKey: keys[i] });
    } else if (row !== i) {
      model.move(row, i, 1);
    }
  }
}

function destinationAction(actions) {
  if (!actions || actions.length === 0) {
    return null;
  }
  let index = actions.findIndex(action => action && action.identifier === "default");
  if (index < 0) {
    index = 0;
  }
  const rawText = actions[index] && actions[index].text ? String(actions[index].text).trim() : "";
  return {
    index: index,
    label: rawText.length > 0 ? rawText : "Open"
  };
}

function groupByApp(entries) {
  if (!entries || entries.length === 0) {
    return [];
  }
  const groups = [];
  const byApp = Object.create(null);
  for (const entry of entries) {
    const rawName = entry && entry.appName ? String(entry.appName).trim() : "";
    const appName = rawName.length > 0 ? rawName : "Unknown app";
    if (!byApp[appName]) {
      const group = { appName: appName, count: 0, entries: [] };
      byApp[appName] = group;
      groups.push(group);
    }
    byApp[appName].entries.push(entry);
    byApp[appName].count += 1;
  }
  return groups;
}

function relativeTime(nowMs, receivedMs) {
  const diff = nowMs - receivedMs;
  if (diff < 60000) {
    return "just now";
  }
  if (diff < 3600000) {
    return Math.floor(diff / 60000) + " min ago";
  }
  if (diff < 86400000) {
    return Math.floor(diff / 3600000) + " h ago";
  }
  return Math.floor(diff / 86400000) + " d ago";
}

function overflowIds(entries, max) {
  if (!entries || max < 0 || entries.length <= max) {
    return [];
  }
  return entries.slice(max).map(entry => entry.id);
}

function unseenCount(entries, lastSeenMs) {
  if (!entries || entries.length === 0) {
    return 0;
  }
  let count = 0;
  for (const entry of entries) {
    if (entry.receivedMs > lastSeenMs) {
      count += 1;
    }
  }
  return count;
}

function pluralNotifications(count) {
  return count === 1 ? "1 notification" : count + " notifications";
}

function bellDescription(count, dnd) {
  if (!count || count <= 0) {
    return "No notifications";
  }
  const base = pluralNotifications(count);
  return dnd ? base + ", do not disturb on" : base;
}

function groupLabel(group) {
  const appName = group && group.appName ? group.appName : "Unknown app";
  const count = group && group.count ? group.count : 0;
  return appName + ", " + pluralNotifications(count);
}
