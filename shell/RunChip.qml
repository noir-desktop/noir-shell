import QtQuick
import Quickshell
import Quickshell.Io
import "ui" as Ui

// One action chip that runs a fixed shell command: busy guard, watchdog,
// success swap and a destructive ring on failure. The pill visuals come
// from Ui.Button; only the command running is shell domain logic.
Ui.Button {
  id: root

  property string successIcon: "check"
  property string successLabel: ""
  property var command: []
  property var buildCommand: null
  property string runVerb: ""
  property string failureDescription: ""
  property string baseDescription: ""
  property bool busy: false
  property bool failed: false

  Accessible.description: root.failed ? root.failureDescription : root.baseDescription

  property string baseLabel: ""
  property string baseIcon: ""

  Component.onCompleted: {
    root.baseLabel = root.label;
    root.baseIcon = root.iconName;
  }

  function showSuccess(): void {
    if (root.successLabel === "") {
      return;
    }
    root.label = root.successLabel;
    root.iconName = root.successIcon;
    root.iconTint = Theme.success;
    successTimer.restart();
  }

  function showNormal(): void {
    root.label = root.baseLabel;
    root.iconName = root.baseIcon;
    root.iconTint = Theme.foreground;
  }

  onClicked: {
    if (root.busy) {
      return;
    }
    const argv = root.buildCommand !== null ? root.buildCommand() : root.command;
    console.log("noir-shell: about run " + root.runVerb);
    root.busy = true;
    watchdog.restart();
    runner.command = argv;
    runner.running = true;
  }

  function handleExited(exitCode: int): void {
    watchdog.stop();
    if (!root.busy) {
      return;
    }
    root.busy = false;
    if (exitCode !== 0) {
      handleFailure();
      return;
    }
    root.showSuccess();
  }

  function handleFailure(): void {
    if (!root.busy && !root.failed) {
      return;
    }
    watchdog.stop();
    root.busy = false;
    if (root.failed) {
      return;
    }
    root.failed = true;
    failTimer.restart();
    console.warn("noir-shell: about failed " + root.runVerb);
  }

  Timer {
    id: watchdog

    interval: 3000
    repeat: false
    onTriggered: root.handleFailure()
  }

  Timer {
    id: successTimer

    interval: 2000
    repeat: false
    onTriggered: root.showNormal()
  }

  Timer {
    id: failTimer

    interval: 2000
    repeat: false
    onTriggered: root.failed = false
  }

  Process {
    id: runner

    onExited: exitCode => root.handleExited(exitCode)
  }

  Rectangle {
    anchors.fill: parent
    radius: Ui.Tokens.radiusPill
    color: "transparent"
    border.width: 2
    border.color: Theme.destructive
    visible: root.failed
  }
}
