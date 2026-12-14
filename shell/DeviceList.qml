pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "ui" as Ui

// Inline device picker list inside the Audio panel. Supports Up/Down/Enter
// and Escape (closes only the list while keeping the panel open).
Rectangle {
  id: root

  property var devices: []
  property int currentId: -1
  property int highlightedIndex: 0

  signal deviceSelected(int id)
  signal closed

  implicitHeight: listColumn.implicitHeight + 16
  radius: 8
  color: Theme.neutral
  border.width: 1
  border.color: Theme.border
  focus: true

  onVisibleChanged: {
    if (visible) {
      let found = 0;
      for (let i = 0; i < devices.length; i++) {
        if (devices[i].id === currentId) {
          found = i;
          break;
        }
      }
      highlightedIndex = found;
      forceActiveFocus(Qt.PopupFocusReason);
    }
  }

  Keys.onPressed: event => {
    if (event.key === Qt.Key_Escape) {
      root.closed();
      event.accepted = true;
    } else if (event.key === Qt.Key_Up) {
      if (devices.length > 0) {
        highlightedIndex = (highlightedIndex - 1 + devices.length) % devices.length;
      }
      event.accepted = true;
    } else if (event.key === Qt.Key_Down) {
      if (devices.length > 0) {
        highlightedIndex = (highlightedIndex + 1) % devices.length;
      }
      event.accepted = true;
    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
      if (devices.length > 0 && highlightedIndex >= 0 && highlightedIndex < devices.length) {
        root.deviceSelected(devices[highlightedIndex].id);
      }
      event.accepted = true;
    }
  }

  ColumnLayout {
    id: listColumn

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: 8
    spacing: 4

    Text {
      visible: root.devices.length === 0
      Layout.fillWidth: true
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      text: qsTr("No devices found")
    }

    Repeater {
      model: root.devices

      Controls.AbstractButton {
        id: option

        required property var modelData
        required property int index

        readonly property bool isCurrent: modelData.id === root.currentId
        readonly property bool isHighlighted: root.activeFocus && index === root.highlightedIndex

        Layout.fillWidth: true
        implicitHeight: 28
        leftPadding: 8
        rightPadding: 8
        hoverEnabled: true
        Accessible.role: Accessible.MenuItem
        Accessible.name: modelData.name
        onClicked: root.deviceSelected(modelData.id)

        HoverHandler {
          cursorShape: Qt.PointingHandCursor
        }

        contentItem: RowLayout {
          spacing: 8

          Text {
            Layout.fillWidth: true
            color: option.isCurrent ? Theme.primary : Theme.foreground
            font.family: "Inter"
            font.pixelSize: 12
            font.weight: option.isCurrent ? Font.Medium : Font.Normal
            elide: Text.ElideRight
            text: option.modelData.name
            verticalAlignment: Text.AlignVCenter
          }

          Ui.Icon {
            visible: option.isCurrent
            name: "check"
            tint: Theme.primary
          }
        }

        background: Rectangle {
          radius: 6
          color: option.down ? Theme.border : (option.hovered || option.isHighlighted) ? Qt.alpha(Theme.foreground, 0.06) : "transparent"
        }
      }
    }
  }
}
