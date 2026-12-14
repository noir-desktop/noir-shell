import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import "lib/placement.js" as Placement

// Animated, transitioning hover tooltip for bar items. Anchors to the
// hovered item toward the screen interior, morphs size and cross-fades
// content when moving between adjacent items, and hides on click.
PopupWindow {
  id: root

  property string barEdge: "bottom"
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
  readonly property string hintText: root.model && root.model.hint ? root.model.hint : ""
  readonly property bool animate: Motion.speed("popover") !== 0

  anchor.item: root.currentTarget
  anchor.edges: root.openingEdge
  anchor.gravity: root.openingEdge
  anchor.adjustment: PopupAdjustment.Slide
  color: "transparent"
  visible: false
  grabFocus: false

  implicitWidth: frame.implicitWidth + 16
  implicitHeight: frame.implicitHeight + 16

  function requestShow(target: Item, key: string): void {
    if (!target || key === "") {
      return;
    }
    hideTimer.stop();
    if (root.visible && !root.closing) {
      if (root.currentTarget !== target || root.currentKey !== key) {
        root.currentTarget = target;
        root.currentKey = key;
        if (root.animate) {
          switchFade.restart();
        }
      }
      return;
    }
    root.pendingTarget = target;
    root.pendingKey = key;
    if (root.visible && root.closing) {
      showNow();
      return;
    }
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
    exitAnim.stop();
    if (root.pendingTarget) {
      root.currentTarget = root.pendingTarget;
      root.currentKey = root.pendingKey;
      root.pendingTarget = null;
      root.pendingKey = "";
    }
    if (!root.currentTarget) {
      return;
    }
    root.closing = false;
    root.visible = true;
    if (!root.animate) {
      box.opacity = 1;
      box.offset = 0;
      return;
    }
    box.opacity = 0;
    box.offset = root.startOffset;
    enterAnim.restart();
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
    enterAnim.stop();
    exitAnim.restart();
  }

  function hideNow(): void {
    showTimer.stop();
    hideTimer.stop();
    enterAnim.stop();
    exitAnim.stop();
    switchFade.stop();
    root.closing = false;
    root.pendingTarget = null;
    root.pendingKey = "";
    root.currentTarget = null;
    root.currentKey = "";
    box.opacity = 0;
    box.offset = root.startOffset;
    root.visible = false;
  }

  Timer {
    id: showTimer

    interval: 350
    repeat: false
    onTriggered: root.showNow()
  }

  Timer {
    id: hideTimer

    interval: 120
    repeat: false
    onTriggered: root.beginHide()
  }

  ParallelAnimation {
    id: enterAnim

    NumberAnimation {
      target: box
      property: "opacity"
      to: 1
      duration: Motion.duration(Motion.fadeMs, "popover")
      easing.type: Easing.OutCubic
    }

    NumberAnimation {
      target: box
      property: "offset"
      to: 0
      duration: Motion.duration(Motion.fadeMs, "popover")
      easing.type: Easing.OutCubic
    }
  }

  ParallelAnimation {
    id: exitAnim

    NumberAnimation {
      target: box
      property: "opacity"
      to: 0
      duration: Motion.duration(Motion.blendMs, "popover")
      easing.type: Easing.InCubic
    }

    NumberAnimation {
      target: box
      property: "offset"
      to: root.startOffset
      duration: Motion.duration(Motion.blendMs, "popover")
      easing.type: Easing.InCubic
    }

    onStopped: {
      if (root.closing) {
        root.hideNow();
      }
    }
  }

  SequentialAnimation {
    id: switchFade

    NumberAnimation {
      target: contentCol
      property: "opacity"
      to: 0.35
      duration: Math.max(40, Math.round(Motion.duration(Motion.blendMs, "popover") * 0.4))
      easing.type: Easing.OutQuad
    }

    NumberAnimation {
      target: contentCol
      property: "opacity"
      to: 1
      duration: Math.max(60, Math.round(Motion.duration(Motion.blendMs, "popover") * 0.6))
      easing.type: Easing.OutCubic
    }
  }

  Item {
    id: box

    width: root.implicitWidth
    height: root.implicitHeight
    opacity: 0
    property real offset: root.startOffset

    transform: Translate {
      x: root.sideways ? box.offset : 0
      y: root.sideways ? 0 : box.offset
    }

    MultiEffect {
      anchors.fill: frame
      source: frame
      autoPaddingEnabled: true
      shadowEnabled: true
      shadowColor: "black"
      shadowOpacity: 0.35
      shadowBlur: 0.7
      shadowVerticalOffset: 6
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

      Behavior on implicitWidth {
        enabled: root.animate && root.visible
        NumberAnimation {
          duration: Motion.duration(Motion.blendMs, "popover")
          easing.type: Easing.OutCubic
        }
      }

      Behavior on implicitHeight {
        enabled: root.animate && root.visible
        NumberAnimation {
          duration: Motion.duration(Motion.blendMs, "popover")
          easing.type: Easing.OutCubic
        }
      }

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

        Text {
          visible: root.hintText !== ""
          Layout.alignment: Qt.AlignRight
          Layout.topMargin: 2
          color: Theme.mutedForeground
          font.family: "JetBrains Mono"
          font.pixelSize: 11
          text: root.hintText
          textFormat: Text.PlainText
        }
      }
    }
  }
}
