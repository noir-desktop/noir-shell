import QtQuick
import "ui" as Ui

// Cover-art square: the player image with a fade, or the placeholder.
Rectangle {
  id: root

  property string artUrl: ""
  property int artSize: 300
  property int iconSize: 48
  property int cornerRadius: 8
  property bool showPlaceholderText: true
  property string lastFailedUrl: ""

  width: artSize
  height: artSize
  radius: cornerRadius
  color: "transparent"
  clip: true

  Column {
    anchors.centerIn: parent
    spacing: 8
    visible: artImage.status !== Image.Ready

    Ui.Icon {
      anchors.horizontalCenter: parent.horizontalCenter
      width: iconSize
      height: iconSize
      name: "music"
      tint: Theme.mutedForeground
    }

    Text {
      visible: root.showPlaceholderText
      anchors.horizontalCenter: parent.horizontalCenter
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      text: qsTr("No cover art")
    }
  }

  Image {
    id: artImage
    anchors.fill: parent
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    cache: true
    sourceSize.width: 600
    sourceSize.height: 600
    source: root.artUrl
    visible: status === Image.Ready
    opacity: 0

    Behavior on opacity {
      Ui.EaseNumber {
        kind: "enter"
        surface: "popover"
      }
    }

    onStatusChanged: {
      if (status === Image.Ready) {
        opacity = 1;
      } else if (status === Image.Error && root.artUrl !== "" && root.artUrl !== root.lastFailedUrl) {
        root.lastFailedUrl = root.artUrl;
        console.warn("noir-shell: media art failed");
      }
    }
  }
}
