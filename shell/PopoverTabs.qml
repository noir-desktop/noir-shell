pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import "lib/overview.js" as OverviewLogic
import "ui" as Ui

// Tab row for the Overview popover: 67 px high, icon above label, the
// active tab in primary with a 2 px underline that slides to the new tab.
// Hidden until a second tab registers.
Item {
  id: root

  property var tabs: []
  property int currentIndex: 0
  signal selected(int index)

  readonly property bool tabsVisible: OverviewLogic.tabRowVisible(tabs)
  readonly property real tabWidth: tabs.length > 0 ? width / tabs.length : 0
  readonly property var activeButton: tabs.length > 0
    ? tabRepeater.itemAt(Math.min(currentIndex, tabs.length - 1))
    : null
  readonly property real labelWidth: activeButton ? activeButton.labelWidth : 0

  width: 720
  height: tabsVisible ? 72 : 0
  visible: tabsVisible
  Accessible.role: Accessible.Grouping

  Row {
    id: tabRow

    anchors.fill: parent

    Repeater {
      id: tabRepeater

      model: root.tabs

      Controls.AbstractButton {
        id: tabButton

        required property int index
        required property var modelData
        readonly property real labelWidth: tabLabel.implicitWidth

        width: root.tabWidth
        height: 72
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        Accessible.role: Accessible.PageTab
        Accessible.name: modelData.label

        onClicked: root.selected(index)

        HoverHandler {
          cursorShape: Qt.PointingHandCursor
        }

        Keys.onPressed: event => {
          if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
            const delta = event.key === Qt.Key_Right ? 1 : -1;
            const next = OverviewLogic.nextTab(tabButton.index, delta, tabRepeater.count);
            root.selected(next);
            tabRepeater.itemAt(next).forceActiveFocus(Qt.TabFocusReason);
            event.accepted = true;
          }
        }

        background: Rectangle {
          color: tabButton.hovered && tabButton.index !== root.currentIndex
            ? Qt.alpha(Theme.foreground, 0.04)
            : "transparent"

          Behavior on color {
            enabled: Motion.speed("popover") !== 0
            ColorAnimation {
              duration: Motion.duration(Motion.fadeMs, "popover")
            }
          }
        }

        padding: 0
        contentItem: Item {
          Column {
            anchors.centerIn: parent
            spacing: 5

            Ui.Icon {
              anchors.horizontalCenter: parent.horizontalCenter
              width: 20
              height: 20
              name: tabButton.modelData.icon
              tint: tabButton.index === root.currentIndex ? Theme.primary : Theme.foreground
            }

            Text {
              id: tabLabel

              anchors.horizontalCenter: parent.horizontalCenter
              color: tabButton.index === root.currentIndex ? Theme.primary : Theme.foreground
              font.family: "Inter"
              font.pixelSize: 14
              text: tabButton.modelData.label

              Behavior on color {
                enabled: Motion.speed("popover") !== 0
                ColorAnimation {
                  duration: Motion.duration(Motion.fadeMs, "popover")
                }
              }
            }
          }
        }
      }
    }
  }

  Rectangle {
    id: underline

    height: 2
    width: root.labelWidth
    x: root.currentIndex * root.tabWidth + (root.tabWidth - root.labelWidth) / 2
    y: root.height - 3
    color: Theme.primary

    Behavior on x {
      enabled: Motion.speed("popover") !== 0
      NumberAnimation {
        duration: Motion.duration(Motion.tabSlideMs, "popover")
        easing.type: Easing.OutCubic
      }
    }

    Behavior on width {
      enabled: Motion.speed("popover") !== 0
      NumberAnimation {
        duration: Motion.duration(Motion.tabSlideMs, "popover")
        easing.type: Easing.OutCubic
      }
    }
  }

  Rectangle {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: 1
    color: Theme.border
  }
}
