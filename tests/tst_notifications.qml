import QtQuick
import QtTest
import "../shell/lib/notifications.js" as Notifications

TestCase {
  name: "NotificationsLogic"

  ListModel { id: toastModel }

  function test_sync_model_retains_existing_rows() {
    toastModel.clear();
    Notifications.syncModel(toastModel, [2, 1]);
    const existing = toastModel.get(0);
    Notifications.syncModel(toastModel, [3, 2]);
    compare(toastModel.count, 2);
    compare(toastModel.get(0).entryKey, 3);
    compare(toastModel.get(1).entryKey, 2);
    compare(toastModel.get(1), existing);
  }

  function test_expire_seconds() {
    compare(Notifications.expireSeconds(3, false), 3);
    compare(Notifications.expireSeconds(3000, true), 3);
    compare(Notifications.expireSeconds(1250, true), 1.25);
    compare(Notifications.expireSeconds(250, true), 0.25);
    compare(Notifications.expireSeconds(0, false), 0);
    compare(Notifications.expireSeconds(0, true), 0);
    compare(Notifications.expireSeconds(-1, false), -1);
    compare(Notifications.expireSeconds(-1, true), -1);
  }

  function test_toast_policy_timeouts() {
    compare(
      Notifications.toastPolicy({ urgency: "normal", expireSeconds: 3 }, { dnd: false, defaultSeconds: 5 }),
      { show: true, seconds: 3 }
    );
    compare(
      Notifications.toastPolicy({ urgency: "normal", expireSeconds: 0 }, { dnd: false, defaultSeconds: 5 }),
      { show: true, seconds: 5 }
    );
    compare(
      Notifications.toastPolicy({ urgency: "normal", expireSeconds: -1 }, { dnd: false, defaultSeconds: 5 }),
      { show: true, seconds: 5 }
    );
    compare(
      Notifications.toastPolicy({ urgency: "critical", expireSeconds: -1 }, { dnd: false, defaultSeconds: 5 }),
      { show: true, seconds: 0 }
    );
    compare(
      Notifications.toastPolicy({ urgency: "critical", expireSeconds: 0 }, { dnd: false, defaultSeconds: 5 }),
      { show: true, seconds: 0 }
    );
    compare(
      Notifications.toastPolicy({ urgency: "critical", expireSeconds: 10 }, { dnd: false, defaultSeconds: 5 }),
      { show: true, seconds: 10 }
    );
  }

  function test_toast_policy_dnd() {
    compare(
      Notifications.toastPolicy({ urgency: "low", expireSeconds: 0 }, { dnd: true, defaultSeconds: 5 }),
      { show: false, seconds: 5 }
    );
    compare(
      Notifications.toastPolicy({ urgency: "normal", expireSeconds: 3 }, { dnd: true, defaultSeconds: 5 }),
      { show: false, seconds: 3 }
    );
    compare(
      Notifications.toastPolicy({ urgency: "critical", expireSeconds: -1 }, { dnd: true, defaultSeconds: 5 }),
      { show: true, seconds: 0 }
    );
    compare(
      Notifications.toastPolicy({ urgency: "low", expireSeconds: 0 }, { dnd: false, defaultSeconds: 5 }),
      { show: true, seconds: 5 }
    );
    compare(
      Notifications.toastPolicy({ urgency: "normal", expireSeconds: 0 }, { dnd: false, defaultSeconds: 5 }),
      { show: true, seconds: 5 }
    );
    compare(
      Notifications.toastPolicy({ urgency: "critical", expireSeconds: 0 }, { dnd: false, defaultSeconds: 5 }),
      { show: true, seconds: 0 }
    );
  }

  function test_toast_ids() {
    const five = [{ id: 5 }, { id: 4 }, { id: 3 }, { id: 2 }, { id: 1 }];
    compare(Notifications.toastIds(five, 3), [5, 4, 3]);
    compare(Notifications.toastIds([{ id: 2 }, { id: 1 }], 3), [2, 1]);
    compare(Notifications.toastIds([], 3), []);
  }

  function test_destination_action() {
    compare(
      Notifications.destinationAction([
        { identifier: "x", text: "A" },
        { identifier: "default", text: "Open" }
      ]),
      { index: 1, label: "Open" }
    );
    compare(
      Notifications.destinationAction([
        { identifier: "reply", text: "Reply" },
        { identifier: "archive", text: "Archive" }
      ]),
      { index: 0, label: "Reply" }
    );
    compare(
      Notifications.destinationAction([{ identifier: "default", text: "" }]),
      { index: 0, label: "Open" }
    );
    compare(Notifications.destinationAction([]), null);
    compare(Notifications.destinationAction(null), null);
  }

  function test_group_by_app() {
    const entries = [
      { id: 3, appName: "B", summary: "b2" },
      { id: 2, appName: "A", summary: "a1" },
      { id: 1, appName: "B", summary: "b1" }
    ];
    const groups = Notifications.groupByApp(entries);
    compare(groups.length, 2);
    compare(groups[0].appName, "B");
    compare(groups[0].count, 2);
    compare(groups[0].entries.map(e => e.id), [3, 1]);
    compare(groups[1].appName, "A");
    compare(groups[1].count, 1);
    compare(groups[1].entries.map(e => e.id), [2]);

    const unnamed = Notifications.groupByApp([{ id: 4, appName: "", summary: "s" }]);
    compare(unnamed[0].appName, "Unknown app");
  }

  function test_relative_time() {
    const now = 1000000000;
    compare(Notifications.relativeTime(now, now - 30 * 1000), "just now");
    compare(Notifications.relativeTime(now, now + 10 * 1000), "just now");
    compare(Notifications.relativeTime(now, now - 5 * 60 * 1000), "5 min ago");
    compare(Notifications.relativeTime(now, now - 60 * 60 * 1000), "1 h ago");
    compare(Notifications.relativeTime(now, now - 2 * 60 * 60 * 1000), "2 h ago");
    compare(Notifications.relativeTime(now, now - 24 * 60 * 60 * 1000), "1 d ago");
    compare(Notifications.relativeTime(now, now - 3 * 24 * 60 * 60 * 1000), "3 d ago");
  }

  function test_group_by_app_accepts_object_property_names() {
    const groups = Notifications.groupByApp([
      { id: 3, appName: "__proto__" },
      { id: 2, appName: "constructor" },
      { id: 1, appName: "__proto__" }
    ]);
    compare(groups.map(group => group.appName), ["__proto__", "constructor"]);
    compare(groups[0].entries.map(entry => entry.id), [3, 1]);
    compare(groups[1].count, 1);
  }

  function test_overflow_ids() {
    const entries = [];
    for (let i = 52; i >= 1; i--) {
      entries.push({ id: i });
    }
    compare(Notifications.overflowIds(entries, 50), [2, 1]);
    compare(Notifications.overflowIds(entries.slice(2), 50), []);
    compare(Notifications.overflowIds([], 50), []);
  }

  function test_unseen_count() {
    const entries = [
      { id: 3, receivedMs: 300 },
      { id: 2, receivedMs: 200 },
      { id: 1, receivedMs: 100 }
    ];
    compare(Notifications.unseenCount(entries, 200), 1);
    compare(Notifications.unseenCount([], 200), 0);
  }

  function test_accessible_descriptions() {
    compare(Notifications.bellDescription(0, false), "No notifications");
    compare(Notifications.bellDescription(0, true), "No notifications");
    compare(Notifications.bellDescription(1, false), "1 notification");
    compare(Notifications.bellDescription(3, false), "3 notifications");
    compare(Notifications.bellDescription(3, true), "3 notifications, do not disturb on");
    compare(Notifications.groupLabel({ appName: "Terminal", count: 2 }), "Terminal, 2 notifications");
    compare(Notifications.groupLabel({ appName: "Terminal", count: 1 }), "Terminal, 1 notification");
  }
}
