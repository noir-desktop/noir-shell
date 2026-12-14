import QtQuick
import QtQuick.Controls as Controls

// Small on/off switch from the Paper audio and Bluetooth panels.
// The 36 by 20 px track sits in a 36 by 24 px hit area; the 14 px knob
// slides with the panel motion speed.
Controls.AbstractButton {
  id: root

  checkable: true
  hoverEnabled: true
  implicitWidth: 36
  implicitHeight: 24

  Accessible.role: Accessible.CheckBox
  Accessible.name: text !== "" ? text : qsTr("Toggle")
  Accessible.checked: checked

  HoverHandler {
    cursorShape: Qt.PointingHandCursor
  }

  Keys.onPressed: event => {
    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
      root.toggle();
      event.accepted = true;
    }
  }

  background: Item {
    Rectangle {
      id: track

      anchors.verticalCenter: parent.verticalCenter
      width: 36
      height: 20
      radius: 10
      color: root.checked ? Theme.primary : Theme.border
      border.width: root.visualFocus ? 2 : 0
      border.color: Theme.primary
      opacity: root.enabled ? 1 : 0.4
    }

    Rectangle {
      id: knob

      width: 14
      height: 14
      radius: 7
      anchors.verticalCenter: parent.verticalCenter
      x: root.checked ? 19 : 3
      color: root.checked ? Theme.background : Theme.foreground
      opacity: root.enabled ? 1 : 0.4

      Behavior on x {
        enabled: Motion.speed("panel") !== 0
        NumberAnimation {
          duration: Motion.duration(Motion.blendMs, "panel")
        }
      }
    }
  }

  contentItem: Item {
  }
}
