pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import "lib/notifications.js" as Logic
import "ui" as Ui

Panel {
  id: root

  panelId: "notifications"
  title: qsTr("Notifications")
  contentWidth: 402
  contentPadding: 17
  titleHeight: 40
  titlePixelSize: 20
  titleSpacing: 8
  frameColor: Theme.neutral
  horizontalInset: 12
  gapFromBar: 8

  readonly property var groups: Logic.groupByApp(Notifications.entries)
  readonly property var groupKeys: groups.map(group => group.appName)
  readonly property int animationMs: Motion.duration(Motion.blendMs, "panel")
  readonly property bool showingGroups: groupModel.count > 0 || emptyTransition.running
  property var expanded: Object.create(null)
  property real lastListHeight: 0

  onGroupKeysChanged: Qt.callLater(syncGroups)
  Component.onCompleted: syncGroups()

  function syncGroups(): void {
    if (groupKeys.length === 0 && groupModel.count > 0 && animationMs > 0 && open) {
      lastListHeight = listFlickable.height;
      emptyTransition.restart();
    } else if (groupKeys.length > 0) {
      emptyTransition.stop();
    }
    Logic.syncModel(groupModel, groupKeys);
  }

  onOpenChanged: {
    if (open) {
      Notifications.openPanel = root;
      Notifications.markSeen();
      if (groups.length === 1) {
        const initial = Object.create(null);
        initial[groups[0].appName] = true;
        expanded = initial;
      } else {
        expanded = Object.create(null);
      }
    } else if (Notifications.openPanel === root) {
      Notifications.openPanel = null;
    }
  }

  function toggleGroup(appName: string): void {
    const next = Object.assign(Object.create(null), root.expanded);
    next[appName] = !next[appName];
    root.expanded = next;
  }

  SystemClock {
    id: minuteClock
    precision: SystemClock.Minutes
  }

  Timer {
    id: emptyTransition
    interval: root.animationMs
  }

  trailing: Rectangle {
    id: clearAllButton

    readonly property bool hasEntries: Notifications.entries.length > 0

    enabled: hasEntries
    implicitWidth: clearAllRow.implicitWidth + 16
    implicitHeight: 28
    radius: height / 2
    color: (enabled && clearHover.hovered) ? Theme.elevated : Theme.border
    border.width: activeFocus ? 1 : 0
    border.color: Theme.primary
    activeFocusOnTab: enabled

    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Clear all")
    Accessible.onPressAction: {
      if (enabled) {
        Notifications.clearAll();
      }
    }
    Keys.onEnterPressed: {
      if (enabled) {
        Notifications.clearAll();
      }
    }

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
        width: 18
        height: 18
        tint: clearAllButton.enabled ? Theme.foreground : Theme.mutedForeground
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: qsTr("Clear all")
        color: clearAllButton.enabled ? Theme.foreground : Theme.mutedForeground
        font.family: "Inter"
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
      implicitHeight: 48
      radius: 12
      color: Theme.elevated

      RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 8

        Item {
          Layout.preferredWidth: 24
          Layout.preferredHeight: 18

          Ui.Icon {
            anchors.centerIn: parent
            name: "bell-off"
            width: 18
            height: 18
            tint: Theme.mutedForeground
          }
        }

        Text {
          Layout.fillWidth: true
          text: qsTr("Do not disturb")
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 14
          font.weight: Font.Medium
        }

        Ui.Toggle {
          id: dndToggle

          implicitWidth: 32
          checked: Notifications.dnd
          Accessible.name: qsTr("Do not disturb")
          onToggled: Notifications.dnd = checked

          background: Item {
            Rectangle {
              anchors.centerIn: parent
              width: 32
              height: 20
              radius: height / 2
              color: dndToggle.checked ? Theme.primary : Theme.elevated
              border.width: dndToggle.visualFocus ? 2 : 1
              border.color: dndToggle.checked || dndToggle.visualFocus ? Theme.primary : Theme.outline

              Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: dndToggle.checked ? 16 : 4
                width: 12
                height: 12
                radius: height / 2
                color: dndToggle.checked ? Theme.background : Theme.mutedForeground

                Behavior on x {
                  Ui.EaseNumber {
                    kind: "enter"
                    playful: true
                    surface: "panel"
                  }
                }
              }
            }
          }
        }
      }
    }

    Item { Layout.preferredHeight: 0 }

    Item {
      Layout.fillWidth: true
      implicitHeight: 118
      visible: !root.showingGroups

      Column {
        anchors.centerIn: parent
        spacing: 8

        Ui.Icon {
          anchors.horizontalCenter: parent.horizontalCenter
          name: "bell"
          width: 18
          height: 18
          tint: Theme.mutedForeground
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: qsTr("No notifications")
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 20
          font.weight: Font.DemiBold
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: qsTr("New notifications will appear here.")
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
        }
      }
    }

    ListModel { id: groupModel }

    ListView {
      id: listFlickable

      Layout.fillWidth: true
      Layout.preferredHeight: emptyTransition.running ? root.lastListHeight
        : Math.min(contentHeight, 520 - dndRow.height - 16)
      visible: root.showingGroups
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      spacing: 8
      model: groupModel

      displaced: Transition {
        NumberAnimation { property: "y"; duration: root.animationMs; easing.type: Easing.OutCubic }
      }
      remove: Transition {
        Ui.EaseNumber { property: "opacity"; to: 0; kind: "exit"; surface: "panel" }
      }

      delegate: NotificationGroup {
        required property string entryKey
        required property int index
        readonly property var liveGroup: root.groups.find(item => item.appName === entryKey)

        width: listFlickable.width
        group: null
        groupActive: !!liveGroup
        isFirstGroup: index === 0
        isExpanded: !!root.expanded[entryKey]
        nowMs: minuteClock.date.getTime()
        onToggled: root.toggleGroup(entryKey)
        onLiveGroupChanged: {
          if (liveGroup) {
            group = liveGroup;
          }
        }
        Component.onCompleted: group = liveGroup
      }
    }
  }
}
