import QtQuick
import QtQuick.Layouts
import "lib/notifications.js" as Logic
import "ui" as Ui

Item {
  id: root

  required property var entry
  property bool rowActive: true
  property bool isFirstRowInFirstGroup: false
  property real nowMs: Date.now()

  readonly property bool isCritical: entry?.urgency === "critical"

  implicitWidth: parent ? parent.width : 402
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

  Rectangle {
    id: rowRect

    width: root.width
    implicitHeight: Math.max(48, rowLayout.implicitHeight + 10)
    radius: 12
    color: bodyHover.hovered ? Theme.border : Theme.elevated

    RowLayout {
      id: rowLayout

      anchors {
        left: parent.left
        right: parent.right
        verticalCenter: parent.verticalCenter
        leftMargin: 12
        rightMargin: 12
      }
      spacing: 8

      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        HoverHandler {
          id: bodyHover
          enabled: root.rowActive && !!root.entry && root.entry.hasAction
          cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
          enabled: bodyHover.enabled
          onTapped: Notifications.open(root.entry.id)
        }

        Item {
          Layout.preferredWidth: 24
          Layout.preferredHeight: 18

          Ui.Icon {
            anchors.centerIn: parent
            name: root.isCritical ? "circle-alert" : "check"
            width: 18
            height: width
            tint: root.isCritical ? Theme.destructive : Theme.success
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 2

          Text {
            Layout.fillWidth: true
            text: root.entry ? root.entry.summary : ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.Medium
          }

          Text {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.entry?.body ?? ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 14
          }

          Text {
            Layout.fillWidth: true
            text: root.entry ? Logic.relativeTime(root.nowMs, root.entry.receivedMs) : ""
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
          }
        }
      }

      Rectangle {
        id: actionButton

        visible: !!root.entry && root.entry.hasAction
        implicitWidth: Math.min(actionText.implicitWidth + 16, root.width / 2)
        implicitHeight: Math.max(28, actionText.implicitHeight + 8)
        radius: height / 2
        color: actionHover.hovered ? Theme.elevated : Theme.border
        border.width: root.isFirstRowInFirstGroup || activeFocus ? 1 : 0
        border.color: Theme.primary
        activeFocusOnTab: visible && root.rowActive

        Accessible.role: Accessible.Button
        Accessible.name: root.entry ? root.entry.destinationLabel : ""

        function activate(): void {
          if (root.entry && root.rowActive) {
            Notifications.open(root.entry.id);
          }
        }

        Accessible.onPressAction: activate()
        Keys.onEnterPressed: activate()
        Keys.onReturnPressed: activate()
        Keys.onSpacePressed: activate()

        Text {
          id: actionText
          anchors.centerIn: parent
          width: parent.width - 16
          horizontalAlignment: Text.AlignHCenter
          wrapMode: Text.Wrap
          text: root.entry ? root.entry.destinationLabel : ""
          textFormat: Text.PlainText
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 12
          font.weight: Font.Medium
        }

        HoverHandler {
          id: actionHover
          cursorShape: Qt.PointingHandCursor
        }

        TapHandler { onTapped: actionButton.activate() }
      }

      Rectangle {
        id: dismissButton

        width: 28
        height: 28
        radius: height / 2
        color: dismissHover.hovered ? Theme.elevated : Theme.border
        border.width: activeFocus ? 1 : (root.isCritical ? 1 : 0)
        border.color: activeFocus ? Theme.primary : Theme.destructive
        activeFocusOnTab: root.rowActive

        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Dismiss")

        function activate(): void {
          if (root.entry && root.rowActive) {
            Notifications.dismiss(root.entry.id);
          }
        }

        Accessible.onPressAction: activate()
        Keys.onEnterPressed: activate()
        Keys.onReturnPressed: activate()
        Keys.onSpacePressed: activate()

        Ui.Icon {
          anchors.centerIn: parent
          name: "x"
          width: 18
          height: 18
          tint: root.isCritical ? Theme.destructive : Theme.mutedForeground
        }

        HoverHandler {
          id: dismissHover
          cursorShape: Qt.PointingHandCursor
        }

        TapHandler { onTapped: dismissButton.activate() }
      }
    }
  }
}
