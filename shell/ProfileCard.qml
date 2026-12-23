import QtQuick
import Quickshell
import Quickshell.Io
import "lib/profile.js" as ProfileLogic
import "ui" as Ui

// Profile card for the Settings panel: a 56 px avatar circle (the configured
// profile avatar cropped to a circle, or the initial on a bordered circle),
// the display name, the compositor line and the uptime line. Activating the
// card opens the Personalization page, where the avatar and name are edited.
Rectangle {
  id: root

  property bool compact: false
  property alias actionItem: actionSlot.data

  signal activated()

  height: compact ? 44 : 88
  radius: compact ? 22 : 16
  color: compact ? Theme.elevated : Theme.surface
  border.width: root.visualFocus ? 2 : 0
  border.color: Theme.primary
  focusPolicy: Qt.StrongFocus
  Accessible.role: Accessible.Button
  Accessible.name: userName.text

  Keys.onPressed: event => {
    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
      root.activated();
      event.accepted = true;
    }
  }

  HoverHandler {
    id: profileHover

    cursorShape: Qt.PointingHandCursor
  }

  TapHandler {
    onTapped: root.activated()
  }

  Behavior on border.color {
    Ui.EaseColor {
      kind: "hover"
      surface: "popover"
    }
  }

  readonly property string userNameText: ProfileLogic.displayName(Config.profileName, Identity.login)
  readonly property string compositorText: "on " + ProfileLogic.compositorName(Quickshell.env("XDG_CURRENT_DESKTOP"))
  readonly property string uptimeText: {
    const seconds = ProfileLogic.parseUptimeSeconds(uptimeSource.text());
    if (seconds === null) {
      return "";
    }
    return ProfileLogic.formatUptimeLong(seconds);
  }

  FileView {
    id: uptimeSource

    path: "/proc/uptime"
    blockAllReads: true
    printErrors: false
  }

  Timer {
    interval: 60000
    running: true
    repeat: true
    onTriggered: uptimeSource.reload()
  }

  AvatarCircle {
    id: avatar

    anchors.left: parent.left
    anchors.leftMargin: compact ? 8 : 16
    anchors.verticalCenter: parent.verticalCenter
    size: compact ? 28 : 56
    initialPixelSize: compact ? 12 : 20
    fallbackName: root.userNameText
  }

  Column {
    anchors.left: avatar.right
    anchors.leftMargin: 14
    anchors.right: actionSlot.visible ? actionSlot.left : parent.right
    anchors.rightMargin: 16
    anchors.verticalCenter: parent.verticalCenter
    spacing: 2

    Text {
      id: userName

      width: parent.width
      color: Theme.foreground
      font.family: "Inter"
      font.pixelSize: 16
      font.weight: Font.DemiBold
      elide: Text.ElideRight
      text: root.userNameText
      Accessible.role: Accessible.StaticText
      Accessible.name: text
    }

    Text {
      visible: !compact
      width: parent.width
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      elide: Text.ElideRight
      text: root.compositorText
    }

    Text {
      visible: !compact && root.uptimeText !== ""
      width: parent.width
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      elide: Text.ElideRight
      text: root.uptimeText
    }
  }

  Item {
    id: actionSlot

    visible: !compact && children.length > 0
    anchors.right: parent.right
    anchors.rightMargin: 16
    anchors.verticalCenter: parent.verticalCenter
    width: childrenRect.width
    height: childrenRect.height
  }
}
