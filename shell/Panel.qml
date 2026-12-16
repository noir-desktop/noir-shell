import QtQuick
import QtQuick.Effects
import Quickshell
import "lib/placement.js" as Placement

// One shared anchored panel. It opens toward the screen interior with a
// spring entry (a slight overshoot) and closes at the same pace without one.
// Escape closes it; other keys reach handleKey, which the content overrides.
QtObject {
  id: root

  required property Item trigger
  property string barEdge: "bottom"
  property string panelId: ""
  property bool open: false
  property string title: ""
  property int contentWidth: 280
  property int contentPadding: 16
  property int titleHeight: 32
  property int titlePixelSize: 18
  property int titleSpacing: 12
  property color frameColor: Config.barBlur ? Qt.alpha(Theme.neutral, 0.72) : Theme.neutral
  property int horizontalInset: 4
  property int gapFromBar: -1
  property Component trailing
  property bool durationEntry: false
  property int entryMs: 160
  property string motionSurface: "panel"
  property alias visible: popup.visible
  default property alias content: contentSlot.data
  readonly property string direction: Placement.panelEdge(barEdge)
  readonly property bool sideways: direction === "left" || direction === "right"
  readonly property real startOffset: direction === "bottom" || direction === "right"
    ? -Motion.riseDistance : Motion.riseDistance

  function handleKey(event: var): void {
  }

  function logOpen(): void {
    if (panelId !== "") {
      console.log("noir-shell: panel " + panelId + " open");
    }
  }

  function logClosed(): void {
    if (panelId !== "") {
      console.log("noir-shell: panel " + panelId + " closed");
    }
  }

  function animateShow(): void {
    FrameProbe.reportGraphics(contentBox.GraphicsInfo.api);
    if (panelId !== "") {
      FrameProbe.begin("panel:" + panelId + ":open");
    }
    entryRise.stop();
    exitRise.stop();
    riseAnim.stop();
    fade.stop();
    const speed = Motion.speed(root.motionSurface);
    if (speed === 0) {
      contentBox.offset = 0;
      contentBox.opacity = 1;
    } else if (root.durationEntry) {
      riseAnim.to = 0;
      riseAnim.duration = Motion.duration(root.entryMs, root.motionSurface);
      riseAnim.restart();
      fade.to = 1;
      fade.duration = Motion.duration(root.entryMs, root.motionSurface);
      fade.restart();
    } else {
      entryRise.to = 0;
      entryRise.restart();
      fade.to = 1;
      fade.duration = Motion.duration(Motion.blendMs, root.motionSurface);
      fade.restart();
    }
    frame.forceActiveFocus(Qt.PopupFocusReason);
    logOpen();
  }

  function animateHide(): void {
    if (panelId !== "") {
      FrameProbe.begin("panel:" + panelId + ":close");
    }
    entryRise.stop();
    exitRise.stop();
    riseAnim.stop();
    fade.stop();
    priv.closing = true;
    const speed = Motion.speed(root.motionSurface);
    if (speed === 0) {
      finishHide();
    } else if (root.durationEntry) {
      riseAnim.to = root.startOffset;
      riseAnim.duration = Motion.duration(root.entryMs, root.motionSurface);
      riseAnim.restart();
      fade.to = 0;
      fade.duration = Motion.duration(root.entryMs, root.motionSurface);
      fade.restart();
    } else {
      exitRise.to = root.startOffset;
      exitRise.restart();
      fade.to = 0;
      fade.duration = Motion.duration(Motion.blendMs, root.motionSurface);
      fade.restart();
    }
  }

  function closeNow(): void {
    if (!open && !popup.visible) {
      return;
    }
    entryRise.stop();
    exitRise.stop();
    riseAnim.stop();
    fade.stop();
    const wasVisible = popup.visible;
    priv.closing = false;
    contentBox.offset = root.startOffset;
    contentBox.opacity = 0;
    popup.visible = false;
    open = false;
    if (wasVisible) {
      logClosed();
    }
  }

  function finishHide(): void {
    contentBox.offset = root.startOffset;
    contentBox.opacity = 0;
    priv.closing = false;
    popup.visible = false;
    logClosed();
    root.trigger.forceActiveFocus(Qt.PopupFocusReason);
  }

  onOpenChanged: {
    if (open) {
      priv.closing = false;
      popup.visible = true;
      animateShow();
    } else if (popup.visible) {
      animateHide();
    }
  }

  property list<QtObject> _internals: [
    QtObject {
      id: priv

      property bool closing: false
    },

    SpringAnimation {
      id: entryRise

      target: contentBox
      property: "offset"
      spring: Motion.stiffness
      damping: Motion.damping
      mass: Motion.mass
    },

    SpringAnimation {
      id: exitRise

      target: contentBox
      property: "offset"
      spring: Motion.stiffness
      damping: 1.0
      mass: Motion.mass
    },

    NumberAnimation {
      id: riseAnim

      target: contentBox
      property: "offset"
      duration: 160
      easing.type: Easing.OutCubic
    },

    NumberAnimation {
      id: fade

      target: contentBox
      property: "opacity"
      duration: Motion.blendMs
      alwaysRunToEnd: true
      onStopped: {
        if (priv.closing && !root.open) {
          root.finishHide();
        }
      }
    },

    PopupWindow {
      id: popup

    anchor.item: root.trigger
    anchor.edges: openingEdge
    anchor.gravity: openingEdge
    anchor.adjustment: PopupAdjustment.Slide
    color: "transparent"
    visible: false
    grabFocus: true

    readonly property int openingEdge: {
      switch (root.direction) {
      case "bottom": return Edges.Bottom;
      case "left": return Edges.Left;
      case "right": return Edges.Right;
      default: return Edges.Top;
      }
    }
    readonly property real triggerThickness: root.sideways ? root.trigger.width : root.trigger.height
    readonly property int triggerInset: Math.max(0, Math.round((Config.barHeight - triggerThickness) / 2))

    implicitWidth: frame.implicitWidth + (root.sideways ? 28 + triggerInset : 2 * root.horizontalInset)
    implicitHeight: frame.implicitHeight + (root.sideways ? 8
      : root.gapFromBar >= 0 ? 24 + triggerInset + root.gapFromBar : 28 + triggerInset)

    onVisibleChanged: {
      if (!visible && root.open) {
        // Hidden from the outside (a click outside with grabFocus): this one
        // path skips the exit animation, which is accepted.
        priv.closing = false;
        entryRise.stop();
        exitRise.stop();
        riseAnim.stop();
        fade.stop();
        contentBox.offset = root.startOffset;
        contentBox.opacity = 0;
        root.open = false;
        root.logClosed();
      }
    }

    Item {
      id: contentBox

      width: popup.implicitWidth
      height: popup.implicitHeight
      property real offset: root.startOffset

      opacity: 0
      transform: Translate {
        x: root.sideways ? contentBox.offset : 0
        y: root.sideways ? 0 : contentBox.offset
      }

      MultiEffect {
        anchors.fill: frame
        source: frame
        autoPaddingEnabled: true
        shadowEnabled: true
        shadowColor: "black"
        shadowOpacity: 0.4
        shadowBlur: 0.8
        shadowVerticalOffset: 8
      }

      Rectangle {
        id: frame

        x: root.sideways ? (root.direction === "left" ? 24 : 4) : root.horizontalInset
        y: root.direction === "top" ? 24
          : !root.sideways && root.gapFromBar >= 0 ? popup.triggerInset + root.gapFromBar : 4
        width: root.contentWidth + root.contentPadding * 2
        height: layout.implicitHeight + root.contentPadding * 2
        implicitWidth: root.contentWidth + root.contentPadding * 2
        implicitHeight: layout.implicitHeight + root.contentPadding * 2
        radius: 16
        color: root.frameColor
        border.width: 1
        border.color: Theme.border

        Keys.onPressed: event => {
          if (event.key === Qt.Key_Escape) {
            root.open = false;
            event.accepted = true;
          } else {
            root.handleKey(event);
          }
        }

        Column {
          id: layout

          anchors.top: parent.top
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.margins: root.contentPadding
          spacing: titleRow.visible ? root.titleSpacing : 0

          Item {
            id: titleRow

            visible: root.title !== ""
            width: parent.width
            height: visible ? root.titleHeight : 0

            Text {
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: root.titlePixelSize
              font.weight: Font.DemiBold
              text: root.title
              Accessible.role: Accessible.Heading
              Accessible.name: text
            }

            Loader {
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              sourceComponent: root.trailing
            }
          }

          Item {
            id: contentSlot

            width: root.contentWidth
            height: childrenRect.height
          }
        }
      }
    }
  }
  ]
}
