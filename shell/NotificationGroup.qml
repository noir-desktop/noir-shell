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
  property bool groupActive: true
  property bool isExpanded: false
  property real nowMs: Date.now()

  signal toggled()

  readonly property string firstAppIcon: group && group.entries && group.entries.length > 0
    ? (group.entries[0].appIcon || "")
    : ""
  readonly property var rowKeys: group ? group.entries.map(entry => entry.id) : []
  readonly property int animationMs: Motion.duration(Motion.blendMs, "panel")

  onRowKeysChanged: Qt.callLater(syncRows)
  Component.onCompleted: syncRows()

  function syncRows(): void {
    Logic.syncModel(rowModel, rowKeys);
  }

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
    activeFocusOnTab: root.groupActive

    Accessible.role: Accessible.Button
    Accessible.name: Logic.groupLabel(root.group)
    Accessible.description: root.isExpanded ? qsTr("Expanded") : qsTr("Collapsed")
    Accessible.onPressAction: root.toggled()

    Keys.onReturnPressed: event => {
      root.toggled();
      event.accepted = true;
    }
    Keys.onEnterPressed: root.toggled()
    Keys.onSpacePressed: event => {
      root.toggled();
      event.accepted = true;
    }

    HoverHandler {
      id: headerHover
      cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
      onTapped: {
        headerButton.forceActiveFocus();
        root.toggled();
      }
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
    clip: !root.isExpanded
    implicitHeight: root.isExpanded ? rowsColumn.height + 4 : 0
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

    ListModel { id: rowModel }

    ListView {
      id: rowsColumn

      width: rowsContainer.width
      height: contentHeight
      y: 4
      interactive: false
      spacing: 4
      model: rowModel

      displaced: Transition {
        NumberAnimation { property: "y"; duration: root.animationMs; easing.type: Easing.OutCubic }
      }
      remove: Transition {
        NumberAnimation { property: "opacity"; to: 0; duration: root.animationMs }
      }

      delegate: NotificationRow {
        required property int entryKey
        required property int index
        readonly property var liveEntry: root.group?.entries.find(item => item.id === entryKey)

        width: rowsColumn.width
        entry: null
        rowActive: !!liveEntry && root.isExpanded && root.groupActive
        isFirstRowInFirstGroup: root.isFirstGroup && root.isExpanded && index === 0
        nowMs: root.nowMs
        onLiveEntryChanged: {
          if (liveEntry) {
            entry = liveEntry;
          }
        }
        Component.onCompleted: entry = liveEntry
      }
    }
  }
}
