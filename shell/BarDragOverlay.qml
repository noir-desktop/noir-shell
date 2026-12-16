import QtQuick
import Quickshell
import Quickshell.Wayland

// Full-screen click-through overlay shown while dragging a bar item with Super+Click.
PanelWindow {
  id: root

  required property var screenObj
  required property bool dragActive
  required property string dragItemId
  required property real dragScreenX
  required property real dragScreenY
  required property var dragTarget

  visible: dragActive
  screen: screenObj
  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "noir-shell-bar-drag-overlay"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  mask: Region {}

  Rectangle {
    id: dropIndicator

    visible: root.dragTarget !== null && root.dragTarget !== undefined
    x: visible ? root.dragTarget.indicator.x : 0
    y: visible ? root.dragTarget.indicator.y : 0
    width: visible ? root.dragTarget.indicator.width : 0
    height: visible ? root.dragTarget.indicator.height : 0
    radius: 1
    color: Theme.primary
  }

  Rectangle {
    id: dragGhost

    visible: root.dragActive && root.dragItemId !== ""
    x: Math.max(8, Math.min(root.width - width - 8, Math.round(root.dragScreenX - width / 2)))
    y: Math.max(8, Math.min(root.height - height - 8, Math.round(root.dragScreenY - height - 10)))
    width: ghostLabel.implicitWidth + 20
    height: 28
    radius: 6
    color: Theme.elevated
    border.width: 1
    border.color: Theme.primary
    opacity: 0.94

    Text {
      id: ghostLabel

      anchors.centerIn: parent
      text: root.dragItemId
      color: Theme.foreground
      font.family: "Inter"
      font.pixelSize: 12
      font.weight: Font.Medium
    }
  }
}
