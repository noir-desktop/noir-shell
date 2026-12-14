import QtQuick
import QtQuick.Layouts
import "lib/notifications.js" as Logic
import "ui" as Ui

Item {
  id: root

  required property var entry
  property bool isFirstRowInFirstGroup: false
  property real nowMs: Date.now()

  readonly property bool isCritical: entry && entry.urgency === "critical"

  implicitWidth: parent ? parent.width : 404
  implicitHeight: rowRect.implicitHeight
  opacity: 0

  Component.onCompleted: {
    const ms = Motion.duration(Motion.blendMs, "panel");
    if (ms <= 0) {
      opacity = 1;
      return;
    }
    fadeIn.duration = ms;
    fadeIn.restart();
  }

  NumberAnimation {
    id: fadeIn
    target: root
    property: "opacity"
    to: 1
    easing.type: Easing.OutCubic
  }

  Behavior on y {
    enabled: Motion.speed("panel") > 0
    NumberAnimation {
      duration: Motion.duration(Motion.blendMs, "panel")
      easing.type: Easing.OutCubic
    }
  }

  Rectangle {
    id: rowRect

    width: root.width
    implicitHeight: rowLayout.implicitHeight + 16
    radius: 8
    color: (root.entry && root.entry.hasAction && bodyHover.hovered) ? Theme.elevated : Theme.neutral
    border.width: 1
    border.color: Theme.border

    HoverHandler {
      id: bodyHover
      enabled: root.entry && root.entry.hasAction
      cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    TapHandler {
      enabled: root.entry && root.entry.hasAction
      onTapped: {
        if (root.entry && root.entry.hasAction) {
          Notifications.open(root.entry.id);
        }
      }
    }

    RowLayout {
      id: rowLayout

      anchors {
        left: parent.left
        right: parent.right
        verticalCenter: parent.verticalCenter
        leftMargin: 10
        rightMargin: 10
      }
      spacing: 8

      Ui.Icon {
        name: root.isCritical ? "circle-alert" : "check"
        width: 14
        height: 14
        tint: root.isCritical ? Theme.destructive : Theme.mutedForeground
      }

      ColumnLayout {
        Layout.fillWidth: true
        spacing: 2

        Text {
          Layout.fillWidth: true
          text: root.entry ? root.entry.summary : ""
          textFormat: Text.PlainText
          maximumLineCount: 1
          elide: Text.ElideRight
          color: Theme.foreground
          font.pixelSize: 12
          font.weight: Font.Medium
        }

        Text {
          Layout.fillWidth: true
          text: root.entry ? Logic.relativeTime(root.nowMs, root.entry.receivedMs) : ""
          color: Theme.mutedForeground
          font.pixelSize: 11
        }
      }

      Rectangle {
        id: actionButton

        visible: root.entry && root.entry.hasAction
        implicitWidth: actionText.implicitWidth + 16
        implicitHeight: 24
        radius: 6
        color: actionHover.hovered ? Theme.elevated : Theme.secondary
        border.width: 1
        border.color: (root.isFirstRowInFirstGroup || activeFocus) ? Theme.primary : Theme.border
        activeFocusOnTab: visible

        Accessible.role: Accessible.Button
        Accessible.name: root.entry ? root.entry.destinationLabel : ""

        Keys.onReturnPressed: event => {
          if (root.entry) {
            Notifications.open(root.entry.id);
            event.accepted = true;
          }
        }
        Keys.onSpacePressed: event => {
          if (root.entry) {
            Notifications.open(root.entry.id);
            event.accepted = true;
          }
        }

        Text {
          id: actionText
          anchors.centerIn: parent
          text: root.entry ? root.entry.destinationLabel : ""
          textFormat: Text.PlainText
          color: Theme.foreground
          font.pixelSize: 11
          font.weight: Font.Medium
        }

        HoverHandler {
          id: actionHover
          cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
          onTapped: {
            if (root.entry) {
              Notifications.open(root.entry.id);
            }
          }
        }
      }

      Rectangle {
        id: dismissButton

        width: 24
        height: 24
        radius: 12
        color: dismissHover.hovered ? Theme.elevated : "transparent"
        border.width: activeFocus ? 1 : (root.isCritical ? 1 : 0)
        border.color: activeFocus ? Theme.primary : Theme.destructive
        activeFocusOnTab: true

        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Dismiss")

        Keys.onReturnPressed: event => {
          if (root.entry) {
            Notifications.dismiss(root.entry.id);
            event.accepted = true;
          }
        }
        Keys.onSpacePressed: event => {
          if (root.entry) {
            Notifications.dismiss(root.entry.id);
            event.accepted = true;
          }
        }

        Ui.Icon {
          anchors.centerIn: parent
          name: "x"
          width: 14
          height: 14
          tint: root.isCritical ? Theme.destructive : Theme.mutedForeground
        }

        HoverHandler {
          id: dismissHover
          cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
          onTapped: {
            if (root.entry) {
              Notifications.dismiss(root.entry.id);
            }
          }
        }
      }
    }
  }
}
