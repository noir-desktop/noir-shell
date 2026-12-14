pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import "lib/notifications.js" as Logic
import "ui" as Ui

Column {
  id: root

  required property var group
  property bool isFirstGroup: false
  property bool isExpanded: false
  property real nowMs: Date.now()

  signal toggled()

  readonly property string firstAppIcon: group && group.entries && group.entries.length > 0
    ? (group.entries[0].appIcon || "")
    : ""

  width: parent ? parent.width : 404
  spacing: 0

  Rectangle {
    id: headerButton

    width: root.width
    implicitHeight: 36
    radius: 8
    color: headerHover.hovered ? Theme.elevated : Theme.surface
    border.width: activeFocus ? 1 : 0
    border.color: Theme.primary
    activeFocusOnTab: true

    Accessible.role: Accessible.Button
    Accessible.name: Logic.groupLabel(root.group)
    Accessible.description: root.isExpanded ? qsTr("Expanded") : qsTr("Collapsed")

    Keys.onReturnPressed: event => {
      root.toggled();
      event.accepted = true;
    }
    Keys.onSpacePressed: event => {
      root.toggled();
      event.accepted = true;
    }

    HoverHandler {
      id: headerHover
      cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
      onTapped: root.toggled()
    }

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: 10
      anchors.rightMargin: 10
      spacing: 8

      Item {
        width: 16
        height: 16

        readonly property string resolvedIcon: root.firstAppIcon !== ""
          ? Quickshell.iconPath(root.firstAppIcon, true)
          : ""

        Image {
          id: groupIconImage
          anchors.fill: parent
          source: parent.resolvedIcon
          sourceSize.width: 16
          sourceSize.height: 16
          visible: parent.resolvedIcon !== "" && status === Image.Ready
        }

        Ui.Icon {
          anchors.centerIn: parent
          name: "app-window"
          width: 16
          height: 16
          tint: Theme.mutedForeground
          visible: !groupIconImage.visible
        }
      }

      Text {
        Layout.fillWidth: true
        text: root.group ? root.group.appName : ""
        textFormat: Text.PlainText
        maximumLineCount: 1
        elide: Text.ElideRight
        color: Theme.foreground
        font.pixelSize: 13
        font.weight: Font.Medium
      }

      Text {
        text: root.group ? String(root.group.count) : "0"
        color: Theme.mutedForeground
        font.pixelSize: 12
      }

      Ui.Icon {
        name: root.isExpanded ? "chevron-up" : "chevron-down"
        width: 14
        height: 14
        tint: Theme.mutedForeground
      }
    }
  }

  Item {
    id: rowsContainer

    width: root.width
    clip: true
    implicitHeight: root.isExpanded ? rowsColumn.implicitHeight : 0
    opacity: root.isExpanded ? 1 : 0
    visible: implicitHeight > 0 || opacity > 0

    Behavior on implicitHeight {
      enabled: Motion.speed("panel") > 0
      NumberAnimation {
        duration: Motion.duration(Motion.blendMs, "panel")
        easing.type: Easing.OutCubic
      }
    }

    Behavior on opacity {
      enabled: Motion.speed("panel") > 0
      NumberAnimation {
        duration: Motion.duration(Motion.blendMs, "panel")
        easing.type: Easing.OutCubic
      }
    }

    Column {
      id: rowsColumn

      width: rowsContainer.width
      topPadding: 4
      spacing: 4

      Repeater {
        model: root.group ? root.group.entries : []

        delegate: NotificationRow {
          required property var modelData
          required property int index

          width: rowsColumn.width
          entry: modelData
          isFirstRowInFirstGroup: root.isFirstGroup && root.isExpanded && index === 0
          nowMs: root.nowMs
        }
      }
    }
  }
}
