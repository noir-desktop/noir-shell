pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Services.SystemTray
import "lib/tray.js" as TrayLogic
import "ui" as Ui

// Hidden-icons popover: the Panel chrome with a 4-column grid of app
// icons, an empty state, and a hover tooltip on the outer side.
Panel {
  id: root

  property int currentIndex: 0
  property var menu: null

  signal openSettings()

  panelId: "tray"
  contentWidth: root.hasHidden ? 172 : 208
  contentPadding: 12

  readonly property string home: Quickshell.env("HOME") || ""
  readonly property var liveItems: SystemTray.items ? SystemTray.items.values : []
  readonly property var plainItems: root.liveItems.map(item => ({
      ref: item,
      id: item.id,
      title: item.title,
      tooltipTitle: item.tooltipTitle,
      status: item.status === Status.NeedsAttention ? "attention"
        : (item.status === Status.Active ? "active" : "passive"),
      icon: TrayLogic.iconSource(item.icon, root.home),
      hasMenu: item.hasMenu,
      onlyMenu: item.onlyMenu
    }))
  readonly property var split: TrayLogic.partition(root.plainItems,
    { pinned: Config.barTrayPinned, hideRest: Config.barTrayHideRest })
  readonly property bool hasHidden: root.split.hidden.length > 0

  onOpenChanged: {
    if (open) {
      root.currentIndex = 0;
      Qt.callLater(() => {
        const first = gridRepeater.itemAt(0);
        if (first) {
          first.focusCell();
        }
      });
    } else {
      cellTip.hideNow();
    }
  }

  function itemLabel(entry: var): string {
    return TrayLogic.tooltipText(entry);
  }

  function activateAt(index: int): void {
    const entry = root.split.hidden[index];
    if (!entry || entry.onlyMenu) {
      return;
    }
    entry.ref.activate();
    console.log("noir-shell: tray activate");
    root.closeNow();
  }

  function secondaryAt(index: int): void {
    const entry = root.split.hidden[index];
    if (!entry) {
      return;
    }
    entry.ref.secondaryActivate();
    console.log("noir-shell: tray secondary");
    root.closeNow();
  }

  function openCellMenu(index: int): void {
    const entry = root.split.hidden[index];
    if (!entry || entry.hasMenu !== true || !root.menu) {
      return;
    }
    root.closeNow();
    root.menu.openFor(entry.ref.menu, root.trigger, root.trigger);
  }

  function handleKey(event: var): void {
    const count = root.split.hidden.length;
    if (count === 0) {
      return;
    }
    let next = root.currentIndex;
    if (event.key === Qt.Key_Left) {
      next = Math.max(0, next - 1);
    } else if (event.key === Qt.Key_Right) {
      next = Math.min(count - 1, next + 1);
    } else if (event.key === Qt.Key_Up) {
      next = Math.max(0, next - 4);
    } else if (event.key === Qt.Key_Down) {
      next = Math.min(count - 1, next + 4);
    } else if (event.key === Qt.Key_Home) {
      next = 0;
    } else if (event.key === Qt.Key_End) {
      next = count - 1;
    } else {
      return;
    }
    event.accepted = true;
    root.currentIndex = next;
    const cell = gridRepeater.itemAt(next);
    if (cell) {
      cell.focusCell();
    }
  }

  Grid {
    id: grid

    visible: root.hasHidden
    columns: 4
    spacing: 4

    Repeater {
      id: gridRepeater

      model: root.split.hidden

      Item {
        id: cell

        required property var modelData
        required property int index

        width: 40
        height: 40
        opacity: 0

        function focusCell(): void {
          cellIcon.forceActiveFocus(Qt.PopupFocusReason);
        }

        Rectangle {
          anchors.fill: parent
          radius: 8
          color: (cellIcon.hovered || cellIcon.visualFocus) ? Theme.elevated : "transparent"
          border.width: cellIcon.visualFocus ? 1 : 0
          border.color: cellIcon.visualFocus ? Theme.primary : Theme.border

          Behavior on color {
            enabled: Motion.speed("popover") !== 0
            ColorAnimation {
              duration: Motion.duration(Motion.blendMs, "popover")
            }
          }
        }

        TrayIcon {
          id: cellIcon

          anchors.centerIn: parent
          focusRingWidth: 0
          iconSource: modelData.icon || ""
          attention: modelData.status === "attention"
          accessibleName: root.itemLabel(modelData)
          Accessible.description: root.itemLabel(modelData)
          onClicked: {
            root.currentIndex = index;
            if (modelData.onlyMenu) {
              root.openCellMenu(index);
              return;
            }
            root.activateAt(index);
          }
          onSecondaryClicked: {
            root.currentIndex = index;
            root.secondaryAt(index);
          }
          onMenuRequested: root.openCellMenu(index)
          onMenuKeyPressed: root.openCellMenu(index)
          onHoveredChanged: {
            if (hovered) {
              cellTip.requestShow(cell, root.itemLabel(modelData));
            } else {
              cellTip.hideNow();
            }
          }
          onVisualFocusChanged: {
            if (visualFocus) {
              root.currentIndex = index;
              cellTip.showNow(cell, root.itemLabel(modelData));
            } else {
              cellTip.hideNow();
            }
          }
        }

        SequentialAnimation {
          id: fadeIn

          PauseAnimation {
            duration: Motion.stagger(index, Motion.cascadeStepMs, "popover")
          }

          PropertyAnimation {
            target: cell
            property: "opacity"
            to: 1
            duration: Motion.duration(Motion.fadeMs, "popover")
          }
        }

        Connections {
          target: root
          function onOpenChanged() {
            if (root.open) {
              cell.opacity = 0;
              fadeIn.restart();
            }
          }
        }
      }
    }
  }

  Column {
    visible: !root.hasHidden
    width: root.contentWidth
    spacing: 8
    anchors.top: parent.top
    anchors.topMargin: 8
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 8
    anchors.left: parent.left
    anchors.leftMargin: 4
    anchors.right: parent.right
    anchors.rightMargin: 4

    Ui.Icon {
      anchors.horizontalCenter: parent.horizontalCenter
      width: 18
      height: 18
      name: "eye-off"
      tint: Theme.mutedForeground
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      color: Theme.foreground
      font.family: "Inter"
      font.pixelSize: 14
      font.weight: Font.Medium
      text: qsTr("No hidden apps")
    }

    Text {
      anchors.left: parent.left
      anchors.right: parent.right
      horizontalAlignment: Text.AlignHCenter
      wrapMode: Text.WordWrap
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      text: qsTr("Apps that show a tray icon appear here.")
    }
  }

  Controls.AbstractButton {
    id: settingsFooter

    width: root.contentWidth
    implicitHeight: 20
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Pin icons in Settings")

    contentItem: Text {
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      text: qsTr("Pin icons in Settings")
      textFormat: Text.PlainText
    }

    background: Rectangle {
      color: "transparent"
      border.width: settingsFooter.visualFocus ? 1 : 0
      border.color: Theme.primary
      radius: 6
    }

    HoverHandler {
      cursorShape: Qt.PointingHandCursor
    }

    Keys.onPressed: event => {
      if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
        clicked();
        event.accepted = true;
      }
    }

    onClicked: root.openSettings()
  }

  TrayTooltip {
    id: cellTip

    barEdge: root.barEdge
  }
}
