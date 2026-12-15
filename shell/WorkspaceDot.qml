import QtQuick
import QtQuick.Controls as Controls
import Quickshell.Io
import "lib/workspaces.js" as WorkspacesLogic

// One workspace mark in the bar: an 8 px outline circle, or a 24 x 8 px
// amber pill when active. The mark is centered in a 24 px high hit area
// that is 3 px wider than the mark; hover and press tints cover the mark.
// Task 4 connects clicks to the workspace switch.
Controls.AbstractButton {
  id: root

  required property var ws
  property string outputName: ""
  property bool vertical: false
  property bool active: ws !== null && ws.active === true
  property bool showFailure: false

  signal failed

  implicitWidth: root.vertical ? 24 : (root.active ? 27 : 11)
  implicitHeight: root.vertical ? (root.active ? 27 : 11) : 24
  hoverEnabled: true

  Behavior on implicitWidth {
    enabled: Motion.speed("bar") !== 0
    NumberAnimation {
      duration: Motion.duration(Motion.fadeMs, "bar")
      easing.type: Easing.OutCubic
    }
  }

  Behavior on implicitHeight {
    enabled: Motion.speed("bar") !== 0
    NumberAnimation {
      duration: Motion.duration(Motion.fadeMs, "bar")
      easing.type: Easing.OutCubic
    }
  }

  Accessible.name: WorkspacesLogic.accessibleName(root.ws)
  Accessible.description: root.showFailure
    ? qsTr("Could not switch workspace")
    : WorkspacesLogic.accessibleDescription(root.ws)
  Accessible.role: Accessible.Button

  HoverHandler {
    cursorShape: Qt.PointingHandCursor
  }

  // AbstractButton answers Space on its own; Enter needs a handler.
  Keys.onPressed: event => {
    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
      root.clicked();
      event.accepted = true;
    }
  }

  onClicked: root.switchWorkspace()

  function switchWorkspace(): void {
    if (!root.ws) {
      return;
    }
    const args = WorkspacesLogic.switchArgs(root.outputName, root.ws.index);
    if (args === null) {
      console.log("noir-shell: workspace switch refused");
      return;
    }
    const child = switchComponent.createObject(root, {
      command: ["setsid"].concat(args)
    });
    console.log("noir-shell: workspace switch umbriel");
    child.running = true;
  }

  Component {
    id: switchComponent

    Process {
      running: false
      onExited: exitCode => {
        if (exitCode !== 0) {
          console.warn("noir-shell: workspace switch failed umbriel");
          root.failed();
        }
        destroy();
      }
    }
  }

  contentItem: Item {
    Rectangle {
      id: mark

      anchors.centerIn: parent
      width: root.active ? (root.vertical ? 8 : 24) : 8
      height: root.active ? (root.vertical ? 24 : 8) : 8
      radius: 4
      color: root.active ? Theme.primary : "transparent"
      border.width: root.active ? 0 : 1
      border.color: Theme.foreground

      Behavior on width {
        enabled: Motion.speed("bar") !== 0
        NumberAnimation {
          duration: Motion.duration(Motion.fadeMs, "bar")
          easing.type: Easing.OutCubic
        }
      }

      Behavior on height {
        enabled: Motion.speed("bar") !== 0
        NumberAnimation {
          duration: Motion.duration(Motion.fadeMs, "bar")
          easing.type: Easing.OutCubic
        }
      }

      Behavior on color {
        enabled: Motion.speed("bar") !== 0
        ColorAnimation {
          duration: Motion.duration(Motion.fadeMs, "bar")
          easing.type: Easing.OutCubic
        }
      }
    }
  }

  background: Item {
    Rectangle {
      id: tint

      anchors.centerIn: parent
      width: root.vertical ? 24 : mark.width
      height: root.vertical ? mark.height : 24
      radius: 3
      color: root.down ? Theme.border : (root.hovered ? Theme.elevated : "transparent")

      Behavior on color {
        enabled: Motion.speed("bar") !== 0
        ColorAnimation {
          duration: Motion.duration(Motion.blendMs, "bar")
        }
      }
    }

    Rectangle {
      id: focusRing

      anchors.centerIn: parent
      width: mark.width + 4
      height: mark.height + 4
      radius: height / 2
      color: "transparent"
      border.width: 2
      border.color: Theme.primary
      visible: root.activeFocus && !root.showFailure
    }

    Rectangle {
      id: errorRing

      anchors.centerIn: parent
      width: mark.width + 4
      height: mark.height + 4
      radius: height / 2
      color: "transparent"
      border.width: 2
      border.color: Theme.destructive
      visible: root.showFailure
      opacity: root.showFailure ? 1 : 0

      Behavior on opacity {
        enabled: Motion.speed("bar") !== 0
        NumberAnimation {
          duration: Motion.duration(Motion.blendMs, "bar")
        }
      }
    }
  }
}
