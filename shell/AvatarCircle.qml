import QtQuick
import Quickshell
import "lib/profile.js" as ProfileLogic
import "ui" as Ui

// Circular avatar image from Config.profileAvatar (or ~/.face.icon when
// empty), delegating rendering and amber border to Ui.Avatar.
Item {
  id: root

  required property int size
  property int initialPixelSize: 16
  property string fallbackName: ""

  readonly property string faceUrl: {
    const expanded = ProfileLogic.avatarPath(Config.profileAvatar, Quickshell.env("HOME") || "");
    return expanded !== "" ? "file://" + expanded : "";
  }

  implicitWidth: root.size
  implicitHeight: root.size
  width: root.size
  height: root.size

  Ui.Avatar {
    anchors.fill: parent
    size: root.size
    fallbackPixelSize: root.initialPixelSize
    source: root.faceUrl
    fallbackName: root.fallbackName
  }
}
