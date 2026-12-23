import QtQuick
import Qt5Compat.GraphicalEffects
import Quickshell
import "lib/profile.js" as ProfileLogic

// Circular avatar image from Config.profileAvatar (or ~/.face.icon when
// empty), with an initial fallback on a bordered circle while loading or
// when missing.
Item {
  id: root

  required property int size
  property int initialPixelSize: 16
  property string fallbackName: ""

  readonly property string faceUrl: {
    const expanded = ProfileLogic.avatarPath(Config.profileAvatar, Quickshell.env("HOME") || "");
    return expanded !== "" ? "file://" + expanded : "";
  }
  readonly property bool faceReady: avatarImage.status === Image.Ready

  implicitWidth: root.size
  implicitHeight: root.size
  width: root.size
  height: root.size

  Image {
    id: avatarImage

    anchors.fill: parent
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    smooth: true
    cache: false
    source: root.faceUrl
    visible: false
  }

  Rectangle {
    id: avatarMask

    anchors.fill: parent
    radius: root.size / 2
    visible: false
  }

  OpacityMask {
    anchors.fill: parent
    source: avatarImage
    maskSource: avatarMask
    visible: root.faceReady
  }

  Rectangle {
    anchors.fill: parent
    radius: root.size / 2
    color: Theme.border
    visible: !root.faceReady

    Text {
      anchors.centerIn: parent
      color: Theme.foreground
      font.family: "Inter"
      font.pixelSize: root.initialPixelSize
      font.weight: Font.DemiBold
      text: ProfileLogic.initial(root.fallbackName)
    }
  }

  Rectangle {
    anchors.fill: parent
    radius: root.size / 2
    color: "transparent"
    border.width: 1
    border.color: Theme.border
    visible: root.faceReady
  }
}
