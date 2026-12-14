import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "lib/profile.js" as ProfileLogic

// Profile card for the Overview popover: a 56 px avatar circle (the user's
// ~/.face cropped to a circle, or the initial on a bordered circle), the
// user name, the compositor line and the uptime line. Read-only: choosing
// the avatar and name belongs to Personalization (v2).
Rectangle {
  id: root

  height: 98
  radius: 12
  color: Theme.elevated
  border.width: 1
  border.color: profileHover.hovered ? Theme.mutedForeground : Theme.border
  Accessible.role: Accessible.Grouping
  Accessible.name: userName.text

  HoverHandler {
    id: profileHover

    cursorShape: Qt.PointingHandCursor
  }

  Behavior on border.color {
    enabled: Motion.speed("popover") !== 0
    ColorAnimation {
      duration: Motion.duration(Motion.fadeMs, "popover")
    }
  }

  readonly property string userNameText: Quickshell.env("USER") || "user"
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

  // Circular crop of ~/.face through a mask. Without the file the
  // bordered circle shows the initial instead.
  Item {
    id: avatar

    anchors.left: parent.left
    anchors.leftMargin: 16
    anchors.verticalCenter: parent.verticalCenter
    width: 56
    height: 56

    Image {
      id: faceImage

      anchors.fill: parent
      source: "file://" + Quickshell.env("HOME") + "/.face"
      fillMode: Image.PreserveAspectCrop
      visible: false
    }

    Rectangle {
      id: avatarShape

      anchors.fill: parent
      radius: 28
      color: "black"
      visible: false
    }

    MultiEffect {
      anchors.fill: parent
      source: faceImage
      maskEnabled: true
      maskSource: avatarShape
      visible: faceImage.status === Image.Ready
    }

    Rectangle {
      anchors.fill: parent
      radius: 28
      color: Theme.border
      visible: faceImage.status !== Image.Ready

      Text {
        anchors.centerIn: parent
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 20
        font.weight: Font.DemiBold
        text: ProfileLogic.initial(root.userNameText)
      }
    }

    Rectangle {
      anchors.fill: parent
      radius: 28
      color: "transparent"
      border.width: 1
      border.color: Theme.border
      visible: faceImage.status === Image.Ready
    }
  }

  Column {
    anchors.left: avatar.right
    anchors.leftMargin: 14
    anchors.right: parent.right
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
      width: parent.width
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      elide: Text.ElideRight
      text: root.compositorText
    }

    Text {
      visible: root.uptimeText !== ""
      width: parent.width
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      elide: Text.ElideRight
      text: root.uptimeText
    }
  }
}
