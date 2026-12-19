import QtQuick
import Quickshell
import Quickshell.Wayland
import "lib/idleLock.js" as IdleLock

// Session-scoped idle lock controller. Arms one Wayland IdleMonitor when
// power.lock_on_idle is true and dispatches Session.run("lock") at most once
// per eligible idle interval.
Item {
  id: root

  property var state: IdleLock.createState()

  function reconfigure(): void {
    deadlineTimer.stop();
    monitorLoader.active = false;
    IdleLock.reconfigure(root.state, {
      enabled: Config.powerLockOnIdle,
      delayMinutes: Config.powerLockAfterMinutes,
      nowMs: Date.now()
    });
    if (Config.powerLockOnIdle) {
      monitorLoader.active = true;
    }
  }

  function handleAction(res): void {
    if (!res || res.action === "none") {
      return;
    }
    if (res.action === "cancel_deadline") {
      deadlineTimer.stop();
      return;
    }
    if (res.action === "schedule_deadline") {
      deadlineTimer.intervalId = res.intervalId;
      deadlineTimer.interval = Math.max(1, res.delayMs);
      deadlineTimer.restart();
      return;
    }
    if (res.action === "request_lock") {
      console.log("noir-shell: idle lock request");
      Session.run("lock");
    }
  }

  Component.onCompleted: reconfigure()

  Connections {
    target: Config

    function onPowerLockOnIdleChanged(): void {
      root.reconfigure();
    }

    function onPowerLockAfterMinutesChanged(): void {
      root.reconfigure();
    }
  }

  Loader {
    id: monitorLoader

    active: false
    sourceComponent: Component {
      IdleMonitor {
        enabled: Config.powerLockOnIdle
        timeout: Config.powerLockAfterMinutes * 60
        respectInhibitors: true
        onIsIdleChanged: root.handleAction(IdleLock.onIdleChanged(root.state, isIdle, Date.now()))
      }
    }
  }

  Timer {
    id: deadlineTimer

    property int intervalId: 0

    repeat: false
    onTriggered: root.handleAction(IdleLock.onDeadlineExpired(root.state, intervalId, Date.now()))
  }
}
