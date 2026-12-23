import QtQuick
import Qt5Compat.GraphicalEffects

// Tinted SVG icon from shell/icons/ for icons not bundled in vendor/noir-ui.
Item {
  id: root

  property url source: ""
  property color tint: Theme.foreground

  implicitWidth: 16
  implicitHeight: 16

  Image {
    id: img

    anchors.fill: parent
    fillMode: Image.PreserveAspectFit
    sourceSize.width: Math.max(1, Math.ceil(root.width))
    sourceSize.height: Math.max(1, Math.ceil(root.height))
    smooth: true
    source: root.source
    visible: false
  }

  Rectangle {
    id: fill

    anchors.fill: parent
    color: root.tint
    visible: false
  }

  OpacityMask {
    anchors.fill: parent
    source: fill
    maskSource: img
    visible: img.status === Image.Ready
  }
}
