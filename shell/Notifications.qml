pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "lib/notifications.js" as Logic

Singleton {
  id: root

  property var entries: []
  property bool dnd: false
  property real lastSeenMs: Date.now()
  property var liveById: ({})

  readonly property int unseen: Logic.unseenCount(entries, lastSeenMs)
  readonly property var toastIds: Logic.toastIds(
    entries.filter(function(entry) {
      return !entry.hidden && Logic.toastPolicy(entry, {
        dnd: root.dnd,
        defaultSeconds: Config.notificationDefaultTimeout
      }).show;
    }),
    3
  )

  function start(): void {
  }

  function entryById(id: int): var {
    for (let i = 0; i < root.entries.length; i++) {
      if (root.entries[i].id === id) {
        return root.entries[i];
      }
    }
    return null;
  }

  function urgencyString(urgency: int): string {
    if (urgency === NotificationUrgency.Low) {
      return "low";
    }
    if (urgency === NotificationUrgency.Critical) {
      return "critical";
    }
    return "normal";
  }

  function closeReasonName(reason: int): string {
    const names = ["Expired", "Dismissed", "CloseRequested"];
    return names[reason] || "Dismissed";
  }

  function removeEntry(id: int): void {
    const key = String(id);
    if (root.liveById[key]) {
      const nextMap = Object.assign({}, root.liveById);
      delete nextMap[key];
      root.liveById = nextMap;
    }
    root.entries = root.entries.filter(function(entry) {
      return entry.id !== id;
    });
  }

  function markSeen(): void {
    root.lastSeenMs = Date.now();
  }

  function hideToast(id: int): void {
    root.entries = root.entries.map(function(entry) {
      if (entry.id !== id || entry.hidden) {
        return entry;
      }
      return Object.assign({}, entry, { hidden: true });
    });
  }

  function dismiss(id: int): void {
    const live = root.liveById[String(id)];
    if (live && live.notification) {
      live.notification.dismiss();
      return;
    }
    root.removeEntry(id);
  }

  function open(id: int): void {
    const live = root.liveById[String(id)];
    if (live && live.notification && live.actionIndex >= 0) {
      const actions = live.notification.actions;
      if (actions && live.actionIndex < actions.length && actions[live.actionIndex]) {
        actions[live.actionIndex].invoke();
      }
    }
    root.dismiss(id);
  }

  function clearAll(): void {
    const ids = root.entries.map(function(entry) {
      return entry.id;
    });
    for (let i = 0; i < ids.length; i++) {
      root.dismiss(ids[i]);
    }
  }

  NotificationServer {
    id: server

    keepOnReload: false
    actionsSupported: true
    bodySupported: true

    onNotification: function(notification) {
      notification.tracked = true;
      const id = notification.id;
      const urgencyStr = root.urgencyString(notification.urgency);
      const expSec = Logic.expireSeconds(notification.expireTimeout, false);
      const dest = Logic.destinationAction(notification.actions);
      const entry = {
        id: id,
        appName: notification.appName || "",
        appIcon: notification.appIcon || "",
        summary: notification.summary || "",
        body: notification.body || "",
        urgency: urgencyStr,
        expireSeconds: expSec,
        receivedMs: Date.now(),
        hidden: false,
        destinationLabel: dest ? dest.label : "",
        hasAction: dest !== null
      };

      const nextMap = Object.assign({}, root.liveById);
      nextMap[String(id)] = {
        notification: notification,
        actionIndex: dest ? dest.index : -1
      };
      root.liveById = nextMap;

      notification.closed.connect(function(reason) {
        root.removeEntry(id);
        console.log("noir-shell: notification closed " + id + " " + root.closeReasonName(reason));
      });

      const nextEntries = [entry].concat(root.entries);
      root.entries = nextEntries;
      console.log(
        "noir-shell: notification received " + id + " "
        + (entry.appName || "Unknown") + " " + urgencyStr
        + " timeout=" + notification.expireTimeout
      );

      const overflow = Logic.overflowIds(nextEntries, 50);
      for (let i = 0; i < overflow.length; i++) {
        root.dismiss(overflow[i]);
      }
    }
  }

  IpcHandler {
    target: "notifications"

    function dismissLatest(): void {
      if (root.toastIds.length > 0) {
        root.dismiss(root.toastIds[0]);
      }
    }

    function openLatest(): void {
      if (root.toastIds.length > 0) {
        root.open(root.toastIds[0]);
      }
    }
  }
}
