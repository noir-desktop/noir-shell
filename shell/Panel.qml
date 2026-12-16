import QtQuick
import QtQuick.Effects
import Quickshell
import "lib/placement.js" as Placement
import "lib/panelmotion.js" as PanelMotion

// One shared anchored panel. It opens toward the screen interior with an
// eased/overshoot entry and a shorter eased exit with no overshoot.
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

  function stopAll(): void {
    entry.stop();
    exit.stop();
    entryGui.stop();
    exitGui.stop();
  }

  function resetHidden(): void {
    contentBox.x = root.sideways ? root.startOffset : 0;
    contentBox.y = root.sideways ? 0 : root.startOffset;
    contentBox.opacity = 0;
  }

  function animateShow(): void {
    FrameProbe.reportGraphics(contentBox.GraphicsInfo.api);
    if (panelId !== "") {
      FrameProbe.begin("panel:" + panelId + ":open");
    }
    const busy = entry.running || exit.running || entryGui.running || exitGui.running;
    stopAll();
    const speed = Motion.speed(root.motionSurface);
    const m = PanelMotion.mode(speed, Motion.useAnimators, busy);
    if (m === "instant") {
      contentBox.x = 0;
      contentBox.y = 0;
      contentBox.opacity = 1;
    } else if (m === "animators") {
      entry.restart();
    } else {
      entryGui.restart();
    }
    frame.forceActiveFocus(Qt.PopupFocusReason);
    logOpen();
  }

  function animateHide(): void {
    if (panelId !== "") {
      FrameProbe.begin("panel:" + panelId + ":close");
    }
    const busy = entry.running || exit.running || entryGui.running || exitGui.running;
    stopAll();
    priv.closing = true;
    const speed = Motion.speed(root.motionSurface);
    const m = PanelMotion.mode(speed, Motion.useAnimators, busy);
    if (m === "instant") {
      finishHide();
    } else if (m === "animators") {
      exit.restart();
    } else {
      exitGui.restart();
    }
  }

  function closeNow(): void {
    if (!open && !popup.visible) {
      return;
    }
    stopAll();
    const wasVisible = popup.visible;
    priv.closing = false;
    resetHidden();
    popup.visible = false;
    open = false;
    if (wasVisible) {
      logClosed();
    }
  }

  function finishHide(): void {
    resetHidden();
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
      readonly property int enterDuration: Motion.duration(root.durationEntry ? root.entryMs : Motion.enterMs, root.motionSurface)
      readonly property int exitDuration: Motion.duration(Motion.exitMs, root.motionSurface)
    },

    ParallelAnimation {
      id: entry

      OpacityAnimator {
        target: contentBox
        to: 1
        duration: priv.enterDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.curveOut
      }

      XAnimator {
        target: root.sideways ? contentBox : null
        to: 0
        duration: priv.enterDuration
        easing.bezierCurve: root.durationEntry ? Motion.curveOut : []
        easing.overshoot: root.durationEntry ? 1.70158 : Motion.overshoot
        easing.type: root.durationEntry ? Easing.BezierSpline : Easing.OutBack
      }

      YAnimator {
        target: root.sideways ? null : contentBox
        to: 0
        duration: priv.enterDuration
        easing.bezierCurve: root.durationEntry ? Motion.curveOut : []
        easing.overshoot: root.durationEntry ? 1.70158 : Motion.overshoot
        easing.type: root.durationEntry ? Easing.BezierSpline : Easing.OutBack
      }
    },

    ParallelAnimation {
      id: exit

      onFinished: {
        if (priv.closing && !root.open) {
          root.finishHide();
        }
      }

      OpacityAnimator {
        target: contentBox
        to: 0
        duration: priv.exitDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.curveIn
      }

      XAnimator {
        target: root.sideways ? contentBox : null
        to: root.startOffset
        duration: priv.exitDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.curveIn
      }

      YAnimator {
        target: root.sideways ? null : contentBox
        to: root.startOffset
        duration: priv.exitDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.curveIn
      }
    },

    ParallelAnimation {
      id: entryGui

      NumberAnimation {
        target: contentBox
        property: "opacity"
        to: 1
        duration: priv.enterDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.curveOut
      }

      SpringAnimation {
        target: !root.durationEntry && root.sideways ? contentBox : null
        property: "x"
        to: 0
        spring: Motion.springStiffness
        damping: Motion.springDamping
        mass: Motion.springMass
      }

      SpringAnimation {
        target: !root.durationEntry && !root.sideways ? contentBox : null
        property: "y"
        to: 0
        spring: Motion.springStiffness
        damping: Motion.springDamping
        mass: Motion.springMass
      }

      NumberAnimation {
        target: root.durationEntry && root.sideways ? contentBox : null
        property: "x"
        to: 0
        duration: priv.enterDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.curveOut
      }

      NumberAnimation {
        target: root.durationEntry && !root.sideways ? contentBox : null
        property: "y"
        to: 0
        duration: priv.enterDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.curveOut
      }
    },

    ParallelAnimation {
      id: exitGui

      onFinished: {
        if (priv.closing && !root.open) {
          root.finishHide();
        }
      }

      NumberAnimation {
        target: contentBox
        property: "opacity"
        to: 0
        duration: priv.exitDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.curveIn
      }

      NumberAnimation {
        target: root.sideways ? contentBox : null
        property: "x"
        to: root.startOffset
        duration: priv.exitDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.curveIn
      }

      NumberAnimation {
        target: root.sideways ? null : contentBox
        property: "y"
        to: root.startOffset
        duration: priv.exitDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.curveIn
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
        stopAll();
        resetHidden();
        root.open = false;
        root.logClosed();
      }
    }

    Item {
      id: contentBox

      width: popup.implicitWidth
      height: popup.implicitHeight
      x: root.sideways ? root.startOffset : 0
      y: root.sideways ? 0 : root.startOffset
      opacity: 0

      RectangularShadow {
        x: frame.x
        y: frame.y
        width: frame.width
        height: frame.height
        radius: frame.radius
        blur: 26
        offset: Qt.vector2d(0, 8)
        color: Qt.rgba(0, 0, 0, 0.4)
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
