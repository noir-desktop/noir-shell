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
  property QtObject openPanel: null
  property var soundCandidates: []

  signal soundSyncRequested()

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
    switch (reason) {
    case NotificationCloseReason.Expired: return "Expired";
    case NotificationCloseReason.Dismissed: return "Dismissed";
    case NotificationCloseReason.CloseRequested: return "CloseRequested";
    default: return "Unknown";
    }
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
    const notification = root.liveById[String(id)];
    if (notification) {
      notification.dismiss();
      return;
    }
    root.removeEntry(id);
  }

  function open(id: int): void {
    const notification = root.liveById[String(id)];
    if (notification) {
      const actions = notification.actions;
      const destination = Logic.destinationAction(actions);
      if (destination) {
        actions[destination.index].invoke();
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

  function record(notification: var): void {
    const id = notification.id;
    const urgency = root.urgencyString(notification.urgency);
    // The installed NotificationServer exposes the wire timeout in milliseconds.
    const seconds = Logic.expireSeconds(notification.expireTimeout, true);
    const destination = Logic.destinationAction(notification.actions);
    const entry = {
      id: id,
      appName: notification.appName || "",
      appIcon: notification.appIcon || "",
      summary: notification.summary || "",
      body: notification.body || "",
      urgency: urgency,
      expireSeconds: seconds,
      receivedMs: Date.now(),
      hidden: false,
      destinationLabel: destination ? destination.label : "",
      hasAction: destination !== null
    };

    const nextEntries = [entry].concat(root.entries.filter(item => item.id !== id));
    root.entries = nextEntries;
    const overflow = Logic.overflowIds(nextEntries, 50);
    for (const overflowId of overflow) {
      root.dismiss(overflowId);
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
      const isNew = root.liveById[id] === undefined && notification.lastGeneration !== true;
      root.liveById = Object.assign({}, root.liveById, { [id]: notification });

      notification.closed.connect(function(reason) {
        root.removeEntry(id);
        console.log("noir-shell: notification closed " + id + " " + root.closeReasonName(reason));
      });

      function refresh() {
        if (root.liveById[String(id)] === notification) {
          root.record(notification);
        }
      }
      function changed() {
        Qt.callLater(refresh);
      }
      notification.appNameChanged.connect(changed);
      notification.appIconChanged.connect(changed);
      notification.summaryChanged.connect(changed);
      notification.bodyChanged.connect(changed);
      notification.urgencyChanged.connect(changed);
      notification.expireTimeoutChanged.connect(changed);
      notification.actionsChanged.connect(changed);

      root.record(notification);
      if (isNew) {
        root.soundCandidates = Logic.addSoundCandidate(root.soundCandidates, id, Logic.suppressSound(notification.hints));
        root.soundSyncRequested();
      }
      const appName = (notification.appName || "Unknown").slice(0, 80);
      console.log("noir-shell: notification received " + id + " " + JSON.stringify(appName));
    }
  }

  IpcHandler {
    target: "notifications"

    function dismissLatest(): void {
      if (!root.openPanel && root.toastIds.length > 0) {
        root.dismiss(root.toastIds[0]);
      }
    }

    function openLatest(): void {
      if (!root.openPanel && root.toastIds.length > 0) {
        root.open(root.toastIds[0]);
      }
    }
  }
}
