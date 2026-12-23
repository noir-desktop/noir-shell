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

  signal activated()

  height: compact ? 40 : 98
  radius: 12
  color: Theme.elevated
  border.width: 1
  border.color: (profileHover.hovered || root.visualFocus) ? Theme.mutedForeground : Theme.border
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

  readonly property string userNameText: ProfileLogic.displayName(Config.profileName, Quickshell.env("USER") || "user")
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

      // Configured avatar, or ~/.face.icon when empty. An empty result or a
      // file that fails to load keeps the initial fallback visible.
      property string faceUrl: {
        const expanded = ProfileLogic.avatarPath(Config.profileAvatar, Quickshell.env("HOME") || "");
        return expanded !== "" ? "file://" + expanded : "";
      }
      property bool faceReady: false

      anchors.fill: parent
      visible: faceReady
      renderTarget: Canvas.FramebufferObject

      onFaceUrlChanged: {
        faceReady = false;
        if (faceUrl !== "") {
          loadImage(faceUrl);
        }
      }
      Component.onCompleted: {
        if (faceUrl !== "") {
          loadImage(faceUrl);
        }
      }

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
