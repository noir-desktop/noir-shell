pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import "lib/session.js" as SessionLogic
import "ui" as Ui

// Session menu on the shared panel frame: Lock, Sleep, Restart, Shutdown
// and Logout rows, each running its configured command. The selection
// starts on Lock every time the menu opens. Arrows move it, Enter or Space
// runs it, Escape closes, Tab closes and moves focus on from the button.
Panel {
  id: root

  property int selectedIndex: -1

  panelId: "session"
  title: qsTr("Session")
  contentWidth: 224

  onOpenChanged: {
    if (open) {
      selectedIndex = -1;
    }
  }

  function activateSelected(): void {
    if (selectedIndex < 0 || selectedIndex >= SessionLogic.ACTIONS.length) {
      return;
    }
    const action = SessionLogic.ACTIONS[selectedIndex].id;
    Session.run(action);
    root.open = false;
  }

  function handleKey(event: var): void {
    switch (event.key) {
    case Qt.Key_Up:
      selectedIndex = selectedIndex < 0
        ? SessionLogic.ACTIONS.length - 1
        : SessionLogic.moveSelection(selectedIndex, -1, SessionLogic.ACTIONS.length);
      break;
    case Qt.Key_Down:
      selectedIndex = selectedIndex < 0
        ? 0
        : SessionLogic.moveSelection(selectedIndex, 1, SessionLogic.ACTIONS.length);
      break;
    case Qt.Key_Home:
      selectedIndex = 0;
      break;
    case Qt.Key_End:
      selectedIndex = SessionLogic.ACTIONS.length - 1;
      break;
    case Qt.Key_Return:
    case Qt.Key_Enter:
    case Qt.Key_Space:
      root.activateSelected();
      break;
    case Qt.Key_Tab:
    case Qt.Key_Backtab:
      root.closeNow();
      {
        const forward = event.key === Qt.Key_Tab && !(event.modifiers & Qt.ShiftModifier);
        const next = root.trigger.nextItemInFocusChain(forward);
        if (next) {
          next.forceActiveFocus(Qt.TabFocusReason);
        }
      }
      break;
    default:
      return;
    }
    event.accepted = true;
  }

  Column {
    width: root.contentWidth
    spacing: 8

    Repeater {
      model: SessionLogic.ACTIONS

      Controls.AbstractButton {
        id: row

        required property int index
        required property var modelData

        width: root.contentWidth
        height: 44
        hoverEnabled: true
        focusPolicy: Qt.NoFocus
        Accessible.role: Accessible.Button
        Accessible.name: modelData.label
        onHoveredChanged: {
          if (hovered) {
            root.selectedIndex = index;
          } else if (root.selectedIndex === index) {
            root.selectedIndex = -1;
          }
        }
        onClicked: {
          root.selectedIndex = index;
          root.activateSelected();
        }

        HoverHandler {
          cursorShape: Qt.PointingHandCursor
        }

        background: Rectangle {
          radius: 12
          color: row.index === root.selectedIndex
            ? Qt.alpha(Theme.primary, 0.2)
            : Qt.alpha(Theme.foreground, 0.05)

          Behavior on color {
            enabled: Motion.speed("panel") !== 0
            ColorAnimation {
              duration: Motion.duration(Motion.blendMs, "panel")
            }
          }
        }

        contentItem: Row {
          anchors.fill: parent
          anchors.leftMargin: 12
          anchors.rightMargin: 12
          spacing: 12

          Ui.Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            name: row.modelData.icon
            tint: row.modelData.destructive ? Theme.destructive : Theme.foreground
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 28
            color: row.modelData.destructive ? Theme.destructive : Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.Medium
            elide: Text.ElideRight
            text: row.modelData.label
          }
        }
      }
    }
  }
}
