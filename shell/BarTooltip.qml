import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import "lib/placement.js" as Placement
import "ui" as Ui

// Animated, transitioning hover tooltip for bar items. Anchors to the
// hovered item toward the screen interior, morphs size and cross-fades
// content when moving between adjacent items, and hides on click.
PopupWindow {
  id: root

  property string barEdge: "bottom"
  property bool suppressed: false
  property Item currentTarget: null
  property string currentKey: ""
  property var model: null

  property Item pendingTarget: null
  property string pendingKey: ""
  property bool closing: false

  readonly property string direction: Placement.panelEdge(root.barEdge)
  readonly property bool sideways: direction === "left" || direction === "right"
  readonly property int openingEdge: {
    switch (root.direction) {
    case "bottom": return Edges.Bottom;
    case "left": return Edges.Left;
    case "right": return Edges.Right;
    default: return Edges.Top;
    }
  }
  readonly property real startOffset: direction === "bottom" || direction === "right" ? -6 : 6
  readonly property var rows: root.model && root.model.rows ? root.model.rows : []
  readonly property bool animate: Motion.speed("bar") !== 0

  anchor.item: root.currentTarget
  anchor.edges: root.openingEdge
  anchor.gravity: root.openingEdge
  anchor.adjustment: PopupAdjustment.Slide
  color: "transparent"
  visible: false
  grabFocus: false

  implicitWidth: frame.implicitWidth + 16
  implicitHeight: frame.implicitHeight + 16

  onSuppressedChanged: {
    if (suppressed) {
      hideNow();
    }
  }

  function requestShow(target: Item, key: string): void {
    if (root.suppressed || !target || key === "") {
      return;
    }
    hideTimer.stop();
    if (root.visible && !root.closing) {
      if (root.currentTarget !== target || root.currentKey !== key) {
        root.currentTarget = target;
        root.currentKey = key;
      }
      return;
    }
    if (root.visible && root.closing) {
      root.closing = false;
      root.pendingTarget = null;
      root.pendingKey = "";
      root.currentTarget = target;
      root.currentKey = key;
      reveal.shown = true;
      return;
    }
    root.pendingTarget = target;
    root.pendingKey = key;
    showTimer.restart();
  }

  function scheduleHide(target: Item): void {
    if (root.pendingTarget === target) {
      showTimer.stop();
      root.pendingTarget = null;
      root.pendingKey = "";
    }
    if (root.visible && root.currentTarget === target) {
      hideTimer.restart();
    }
  }

  function showNow(): void {
    showTimer.stop();
    hideTimer.stop();
    if (root.pendingTarget) {
      root.currentTarget = root.pendingTarget;
      root.currentKey = root.pendingKey;
      root.pendingTarget = null;
      root.pendingKey = "";
    }
    if (root.suppressed || !root.currentTarget) {
      return;
    }
    root.closing = false;
    root.visible = true;
    reveal.shown = true;
  }

  function beginHide(): void {
    if (!root.visible || root.closing) {
      return;
    }
    if (!root.animate) {
      hideNow();
      return;
    }
    root.closing = true;
    reveal.shown = false;
  }

  function hideNow(): void {
    showTimer.stop();
    hideTimer.stop();
    switchFade.stop();
    root.closing = false;
    root.pendingTarget = null;
    root.pendingKey = "";
    root.currentTarget = null;
    root.currentKey = "";
    reveal.shown = false;
    root.visible = false;
  }

  Timer {
    id: showTimer

    interval: 400
    repeat: false
    onTriggered: root.showNow()
  }

  Timer {
    id: hideTimer

    interval: 220
    repeat: false
    onTriggered: root.beginHide()
  }

  SequentialAnimation {
    id: switchFade

    Ui.EaseNumber {
      target: contentCol
      property: "opacity"
      to: 0.35
      kind: "exit"
      surface: "bar"
    }

    Ui.EaseNumber {
      target: contentCol
      property: "opacity"
      to: 1
      kind: "enter"
      surface: "bar"
    }
  }

  Ui.Reveal {
    id: reveal

    width: root.implicitWidth
    height: root.implicitHeight
    shown: false
    surface: "bar"
    axis: root.sideways ? "x" : "y"
    distance: root.startOffset
    onFinished: {
      if (root.closing && !shown) {
        root.hideNow();
      }
    }

    RectangularShadow {
      x: frame.x
      y: frame.y
      width: frame.width
      height: frame.height
      radius: 12
      blur: 22
      offset: Qt.vector2d(0, 6)
      color: Qt.rgba(0, 0, 0, 0.35)
    }

    Rectangle {
      id: frame

      anchors.centerIn: parent
      implicitWidth: contentCol.implicitWidth + 24
      implicitHeight: contentCol.implicitHeight + 20
      radius: 12
      color: Config.barBlur ? Qt.alpha(Theme.neutral, 0.92) : Theme.neutral
      border.width: 1
      border.color: Theme.border
      clip: true

      ColumnLayout {
        id: contentCol

        anchors.centerIn: parent
        spacing: 4

        Repeater {
          model: root.rows

          RowLayout {
            required property var modelData

            Layout.fillWidth: true
            spacing: 18

            Text {
              Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
              color: Theme.primary
              font.family: "Inter"
              font.pixelSize: 12
              font.weight: Font.Medium
              text: modelData.label
              textFormat: Text.PlainText
            }

            Item {
              Layout.fillWidth: true
            }

            Text {
              Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
              color: Theme.foreground
              font.family: "JetBrains Mono"
              font.pixelSize: 12
              text: modelData.value
              textFormat: Text.PlainText
            }
          }
        }
      }
    }
  }
}
