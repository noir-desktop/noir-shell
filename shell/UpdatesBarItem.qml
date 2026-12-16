import QtQuick
import "lib/updates.js" as UpdatesLogic
import "ui" as Ui

// Arch updates bar item: a package icon with the pending count, a warning
// dot for unread Arch news, and a spinning loader while checking.
BarItem {
  id: root

  readonly property var label: UpdatesLogic.barLabel({
      pending: Updates.dismissed ? 0 : Updates.packages.length,
      status: Updates.status,
      unread: Updates.news !== null,
      showZero: Config.updatesShowZero
    })

  iconName: root.label.icon
  iconTint: root.label.icon === "loader-circle" ? Theme.mutedForeground
    : root.label.text !== "0" ? Theme.primary : Theme.foreground
  active: updatesPanel.open
  badge: false
  accessibleName: "Arch updates"
  Accessible.description: root.label.text !== ""
    ? qsTr("%1 updates pending").arg(root.label.text)
    : root.label.icon === "loader-circle" ? qsTr("Checking for updates") : qsTr("Up to date")
  onClicked: {
    closeContentPanels();
    audioPanel.closeNow();
    aiPanel.closeNow();
    bluetoothPanel.closeNow();
    brightnessPanel.closeNow();
    wifiPanel.closeNow();
    sessionMenu.closeNow();
    systemPanel.closeNow();
    notificationPanel.closeNow();
    trayPanelLoader.item?.closeNow();
    trayMenuLoader.item?.closeNow();
    updatesPanel.open = !updatesPanel.open;
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor
    onClicked: {
      barTooltip.hideNow();
      Updates.check();
    }
  }

  contentItem: Row {
    anchors.centerIn: parent
    spacing: 6

    Item {
      anchors.verticalCenter: parent.verticalCenter
      width: 16
      height: 16

      Ui.Icon {
        id: statusGlyph

        anchors.fill: parent
        name: root.iconName
        tint: root.iconTint
      }

      RotationAnimator {
        target: statusGlyph
        from: 0
        to: 360
        loops: Animation.Infinite
        duration: Motion.duration(1000, "bar")
        running: root.label.icon === "loader-circle" && Motion.speed("bar") !== 0
        onRunningChanged: {
          if (!running) {
            statusGlyph.rotation = 0;
          }
        }
      }

      Rectangle {
        visible: root.label.dot
        width: 8
        height: 8
        radius: 4
        color: Theme.warning
        anchors.top: parent.top
        anchors.right: parent.right
      }
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      visible: root.label.text !== ""
      color: Theme.foreground
      font.family: "JetBrains Mono"
      font.pixelSize: 13
      font.weight: Font.Medium
      text: root.label.text
      textFormat: Text.PlainText
    }
  }
}
