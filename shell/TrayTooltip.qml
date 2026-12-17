import QtQuick
import Quickshell
import "lib/placement.js" as Placement

// 24 px hover tooltip on the outer side of the tray popover or bar icon.
// Shows 500 ms after hover starts, at once on keyboard focus, and hides
// on exit, press or focus loss.
PopupWindow {
  id: root

  property Item currentTarget: null
  property string labelText: ""
  property string barEdge: "bottom"
  property Item pendingTarget: null
  property string pendingText: ""

  readonly property string outward: Placement.panelEdge(root.barEdge)
  readonly property int outwardEdge: root.outward === "top" ? Edges.Top
    : root.outward === "bottom" ? Edges.Bottom
    : root.outward === "left" ? Edges.Left : Edges.Right

  anchor.item: root.currentTarget
  anchor.edges: root.outwardEdge
  anchor.gravity: root.outwardEdge
  anchor.adjustment: PopupAdjustment.Slide
  implicitWidth: tipBox.implicitWidth
  implicitHeight: tipBox.implicitHeight
  color: "transparent"
  visible: false
  grabFocus: false

  function requestShow(target: Item, text: string): void {
    pendingTarget = target;
    pendingText = text;
    showTimer.restart();
  }

  function showNow(target: Item, text: string): void {
    showTimer.stop();
    pendingTarget = null;
    currentTarget = target;
    labelText = text;
    visible = true;
  }

  function hideNow(): void {
    showTimer.stop();
    pendingTarget = null;
    currentTarget = null;
    visible = false;
  }

  Timer {
    id: showTimer

    interval: 500
    repeat: false
    onTriggered: {
      if (root.pendingTarget) {
        root.currentTarget = root.pendingTarget;
        root.labelText = root.pendingText;
        root.pendingTarget = null;
        root.visible = true;
      }
    }
  }

  Rectangle {
    id: tipBox

    implicitWidth: tipText.implicitWidth + 16
    implicitHeight: 24
    radius: 6
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    Text {
      id: tipText

      anchors.centerIn: parent
      color: Theme.foreground
      font.family: "Inter"
      font.pixelSize: 12
      font.weight: Font.Medium
      text: root.labelText
      textFormat: Text.PlainText
    }
  }
}
