import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "lib/idleHibernate.js" as IdleHibernate

// Session-scoped idle hibernation controller. Arms one Wayland IdleMonitor
// when power.hibernate_on_idle is true, runs logind capability and noir-lock
// observer preflight checks, and dispatches Hibernate(false) at most once per
// eligible idle interval.
Item {
  id: root

  property var state: IdleHibernate.createState()
  property int currentUid: -1
  property string statusMessage: ""

  function reconfigure(): void {
    deadlineTimer.stop();
    monitorLoader.active = false;
    IdleHibernate.reconfigure(root.state, {
      enabled: Config.powerHibernateOnIdle,
      delayMinutes: Config.powerHibernateAfterMinutes,
      nowMs: Date.now()
    });
    if (Config.powerHibernateOnIdle) {
      monitorLoader.active = true;
    }
  }

  function handleAction(res): void {
    if (!res || res.action === "none" || res.action === "succeeded") {
      if (res && res.action === "succeeded") {
        root.statusMessage = "";
      }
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
    if (res.action === "check_can_hibernate") {
      canHibernateProcess.intervalId = res.intervalId;
      canHibernateProcess.stdoutBuffer = "";
      canHibernateProcess.running = true;
      return;
    }
    if (res.action === "check_observer") {
      observerProcess.intervalId = res.intervalId;
      observerProcess.stdoutBuffer = "";
      observerProcess.running = true;
      return;
    }
    if (res.action === "request_hibernate") {
      console.log("noir-shell: idle hibernate request");
      hibernateProcess.intervalId = res.intervalId;
      hibernateProcess.running = true;
      return;
    }
    if (res.action === "report_failure") {
      root.statusMessage = res.message;
      console.warn("noir-shell: idle hibernate " + res.kind + " failed: " + res.message);
    }
  }

  Component.onCompleted: {
    uidProcess.running = true;
    reconfigure();
  }

  Connections {
    target: Config

    function onPowerHibernateOnIdleChanged(): void {
      root.reconfigure();
    }

    function onPowerHibernateAfterMinutesChanged(): void {
      root.reconfigure();
    }
  }

  Loader {
    id: monitorLoader

    active: false
    sourceComponent: Component {
      IdleMonitor {
        enabled: Config.powerHibernateOnIdle
        timeout: Config.powerHibernateAfterMinutes * 60
        respectInhibitors: true
        onIsIdleChanged: root.handleAction(IdleHibernate.onIdleChanged(root.state, isIdle, Date.now()))
      }
    }
  }

  Timer {
    id: deadlineTimer

    property int intervalId: 0

    repeat: false
    onTriggered: root.handleAction(IdleHibernate.onDeadlineExpired(root.state, intervalId, Date.now()))
  }

  Process {
    id: uidProcess

    property string stdoutBuffer: ""

    command: ["id", "-u"]
    running: false
    stdout: SplitParser {
      onRead: data => {
        uidProcess.stdoutBuffer += data;
      }
    }
    onExited: exitCode => {
      if (exitCode === 0) {
        const parsed = parseInt(uidProcess.stdoutBuffer.trim(), 10);
        if (Number.isInteger(parsed) && parsed >= 0) {
          root.currentUid = parsed;
        }
      } else {
        console.warn("noir-shell: failed to resolve current UID for idle hibernate");
      }
    }
  }

  Process {
    id: canHibernateProcess

    property int intervalId: 0
    property string stdoutBuffer: ""

    command: IdleHibernate.BUSCTL_BASE.concat(["CanHibernate"])
    running: false
    stdout: SplitParser {
      onRead: data => {
        canHibernateProcess.stdoutBuffer += data;
      }
    }
    onExited: exitCode => {
      root.handleAction(IdleHibernate.onCanHibernateResult(
        root.state,
        canHibernateProcess.intervalId,
        exitCode,
        canHibernateProcess.stdoutBuffer
      ));
    }
  }

  Process {
    id: observerProcess

    property int intervalId: 0
    property string stdoutBuffer: ""

    command: IdleHibernate.BUSCTL_BASE.concat(["ListInhibitors"])
    running: false
    stdout: SplitParser {
      onRead: data => {
        observerProcess.stdoutBuffer += data;
      }
    }
    onExited: exitCode => {
      root.handleAction(IdleHibernate.onObserverResult(
        root.state,
        observerProcess.intervalId,
        exitCode,
        observerProcess.stdoutBuffer,
        root.currentUid
      ));
    }
  }

  Process {
    id: hibernateProcess

    property int intervalId: 0

    command: IdleHibernate.BUSCTL_BASE.concat(["Hibernate", "b", "false"])
    running: false
    onExited: exitCode => {
      root.handleAction(IdleHibernate.onHibernateResult(
        root.state,
        hibernateProcess.intervalId,
        exitCode
      ));
    }
  }
}
