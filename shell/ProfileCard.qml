import QtQuick
import Quickshell
import Quickshell.Io
import "lib/profile.js" as ProfileLogic

// Profile card for the Overview popover: a 56 px avatar circle (the user's
// ~/.face.icon cropped to a circle, or the initial on a bordered circle),
// the user name, the compositor line and the uptime line. Read-only:
// choosing the avatar and name belongs to Personalization (v2).
Rectangle {
  id: root

  property bool compact: false

  height: compact ? 40 : 98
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

  // Circular crop of ~/.face.icon through a mask. Without the file the
  // bordered circle shows the initial instead.
  Item {
    id: avatar

    anchors.left: parent.left
    anchors.leftMargin: compact ? 8 : 16
    anchors.verticalCenter: parent.verticalCenter
    width: compact ? 28 : 56
    height: compact ? 28 : 56

    Canvas {
      id: avatarCanvas

      property string faceUrl: "file://" + Quickshell.env("HOME") + "/.face.icon"
      property bool faceReady: false

      anchors.fill: parent
      visible: faceReady
      renderTarget: Canvas.FramebufferObject

      onFaceUrlChanged: loadImage(faceUrl)
      Component.onCompleted: loadImage(faceUrl)

      onImageLoaded: {
        faceReady = true;
        requestPaint();
      }

      onPaint: {
        var ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        ctx.save();
        ctx.beginPath();
        ctx.arc(width / 2, height / 2, width / 2, 0, Math.PI * 2);
        ctx.clip();
        ctx.drawImage(faceUrl, 0, 0, width, height);
        ctx.restore();
      }
    }

    Rectangle {
      anchors.fill: parent
      radius: compact ? 14 : 28
      color: Theme.border
      visible: !avatarCanvas.faceReady

      Text {
        anchors.centerIn: parent
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: compact ? 12 : 20
        font.weight: Font.DemiBold
        text: ProfileLogic.initial(root.userNameText)
      }
    }

    Rectangle {
      anchors.fill: parent
      radius: compact ? 14 : 28
      color: "transparent"
      border.width: 1
      border.color: Theme.border
      visible: avatarCanvas.faceReady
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
}
