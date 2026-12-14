pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "ui" as Ui

Panel {
  id: root

  panelId: "notifications"
  title: qsTr("Notifications")
  contentWidth: 404

  onOpenChanged: {
    if (open) {
      Notifications.markSeen();
    }
  }

  trailing: Rectangle {
    id: clearAllButton

    readonly property bool hasEntries: Notifications.entries.length > 0

    enabled: hasEntries
    implicitWidth: clearAllRow.implicitWidth + 16
    implicitHeight: 26
    radius: 13
    color: (enabled && clearHover.hovered) ? Theme.elevated : "transparent"
    border.width: activeFocus ? 1 : 0
    border.color: Theme.primary
    activeFocusOnTab: enabled
    opacity: enabled ? 1.0 : 0.5

    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Clear all")

    Keys.onReturnPressed: event => {
      if (enabled) {
        Notifications.clearAll();
        event.accepted = true;
      }
    }
    Keys.onSpacePressed: event => {
      if (enabled) {
        Notifications.clearAll();
        event.accepted = true;
      }
    }

    Row {
      id: clearAllRow
      anchors.centerIn: parent
      spacing: 4

      Ui.Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: "x"
        width: 14
        height: 14
        tint: clearAllButton.enabled ? Theme.foreground : Theme.mutedForeground
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: qsTr("Clear all")
        color: clearAllButton.enabled ? Theme.foreground : Theme.mutedForeground
        font.pixelSize: 12
        font.weight: Font.Medium
      }
    }

    HoverHandler {
      id: clearHover
      cursorShape: clearAllButton.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    TapHandler {
      onTapped: {
        if (clearAllButton.enabled) {
          Notifications.clearAll();
        }
      }
    }
  }

  ColumnLayout {
    width: parent.width
    spacing: 8

    Rectangle {
      id: dndRow

      Layout.fillWidth: true
      implicitHeight: 36
      radius: 8
      color: Theme.surface

      RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 8

        Ui.Icon {
          name: "bell-off"
          width: 16
          height: 16
          tint: Theme.mutedForeground
        }

        Text {
          Layout.fillWidth: true
          text: qsTr("Do not disturb")
          color: Theme.foreground
          font.pixelSize: 13
        }

        Ui.Toggle {
          checked: Notifications.dnd
          Accessible.name: qsTr("Do not disturb")
          onToggled: Notifications.dnd = checked
        }
      }
    }

    Item {
      Layout.fillWidth: true
      implicitHeight: 160
      visible: Notifications.entries.length === 0

      Column {
        anchors.centerIn: parent
        spacing: 8

        Ui.Icon {
          anchors.horizontalCenter: parent.horizontalCenter
          name: "bell"
          width: 28
          height: 28
          tint: Theme.mutedForeground
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: qsTr("No notifications")
          color: Theme.foreground
          font.pixelSize: 14
          font.weight: Font.DemiBold
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: qsTr("New notifications will appear here.")
          color: Theme.mutedForeground
          font.pixelSize: 12
        }
      }
    }
  }
}
