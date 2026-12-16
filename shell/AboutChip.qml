import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Io
import "ui" as Ui

// One About action chip: a 28 px pill with a 14 px icon and a 13 px label.
// It runs one fixed setsid command, shows a busy state while it runs, a
// success swap for the copy chip and a destructive ring on failure.
Controls.AbstractButton {
  id: root

  property string iconName: ""
  property string successIcon: "check"
  property string successLabel: ""
  property var command: []
  property var buildCommand: null
  property string runVerb: ""
  property string failureDescription: ""
  property string baseDescription: ""
  property bool busy: false
  property bool failed: false
  property bool succeeded: false

  leftPadding: 14
  rightPadding: 14
  topPadding: 0
  bottomPadding: 0
  implicitHeight: 28
  implicitWidth: Math.max(normalMetrics.width, successMetrics.width) + 14 + 6 + 14 + 14
  hoverEnabled: true
  focusPolicy: Qt.StrongFocus
  font.family: "Inter"
  font.pixelSize: 13

  Accessible.name: root.succeeded && root.successLabel !== "" ? root.successLabel : root.text
  Accessible.description: root.failed ? root.failureDescription : root.baseDescription
  Accessible.role: Accessible.Button

  // AbstractButton answers Space on its own; Enter needs a handler.
  Keys.onPressed: event => {
    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
      root.clicked();
      event.accepted = true;
    }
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
    if (root.successLabel !== "") {
      root.succeeded = true;
      successTimer.restart();
    }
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

  TextMetrics {
    id: normalMetrics

    font.family: "Inter"
    font.pixelSize: 13
    text: root.text
  }

  TextMetrics {
    id: successMetrics

    font.family: "Inter"
    font.pixelSize: 13
    text: root.successLabel !== "" ? root.successLabel : root.text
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
    onTriggered: root.succeeded = false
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

  background: Rectangle {
    radius: 999
    color: root.down
      ? Qt.tint(Ui.Theme.border, Qt.alpha(Ui.Theme.foreground, 0.14))
      : root.hovered ? Qt.tint(Ui.Theme.border, Qt.alpha(Ui.Theme.foreground, 0.08)) : Ui.Theme.border

    Behavior on color {
      enabled: Ui.Motion.speed("popover") !== 0
      ColorAnimation {
        duration: Ui.Motion.duration(Ui.Motion.popoverEnterMs, "popover")
      }
    }

    Rectangle {
      anchors.fill: parent
      radius: 999
      color: "transparent"
      border.width: 2
      border.color: Ui.Theme.primary
      visible: root.visualFocus && !root.failed
    }

    Rectangle {
      anchors.fill: parent
      radius: 999
      color: "transparent"
      border.width: 2
      border.color: Ui.Theme.destructive
      visible: root.failed
    }
  }

  contentItem: Row {
    anchors.centerIn: parent
    spacing: 6

    Ui.Icon {
      anchors.verticalCenter: parent.verticalCenter
      width: 14
      height: 14
      name: root.succeeded && root.successLabel !== "" ? root.successIcon : root.iconName
      tint: root.succeeded && root.successLabel !== "" ? Ui.Theme.success : Ui.Theme.foreground
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      color: Ui.Theme.foreground
      font: root.font
      text: root.succeeded && root.successLabel !== "" ? root.successLabel : root.text
    }
  }
}
