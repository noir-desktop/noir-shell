import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "ui" as Ui
import "lib/blur.js" as BlurLogic
import "lib/frame.js" as FrameLogic
import "lib/placement.js" as Placement
import "lib/panelmotion.js" as PanelMotion

// One shared anchored panel. It opens toward the screen interior with an
// eased/overshoot entry and a shorter eased exit with no overshoot.
// Escape closes it; other keys reach handleKey, which the content overrides.
QtObject {
  id: root

  required property Item trigger
  property var barWindow: null
  property var shellSurface: barWindow ? barWindow.shellSurface : null
  property Item fallbackTrigger: null
  property Item returnFocusTarget: null
  property string barEdge: "bottom"
  property string panelId: ""
  property bool open: false
  property string title: ""
  property int contentWidth: 280
  property int contentPadding: 16
  property int titleHeight: 32
  property int titlePixelSize: 18
  property int titleSpacing: 12
  readonly property real effectiveAlpha: Config.barOpacity < 1 ? Config.barOpacity : (root.attached ? 1 : (Config.barBlur ? 0.72 : 1))
  property color frameColor: Qt.alpha(Theme.neutral, effectiveAlpha)
  property int horizontalInset: 4
  property int gapFromBar: -1
  property Component trailing
  property bool durationEntry: false
  property int entryMs: 160
  property string motionSurface: "panel"
  readonly property bool useSurfaceOverlay: root.attached && root.shellSurface !== null
  readonly property bool visible: root.useSurfaceOverlay ? attachedCanvas.visible : popup.visible
  readonly property Item blurPlate: root.attached ? panelShape : frame
  readonly property int blurTopLeftRadius: root.attached ? panelShape.topLeftRadius : 16
  readonly property int blurTopRightRadius: root.attached ? panelShape.topRightRadius : 16
  readonly property int blurBottomLeftRadius: root.attached ? panelShape.bottomLeftRadius : 16
  readonly property int blurBottomRightRadius: root.attached ? panelShape.bottomRightRadius : 16
  default property alias content: contentSlot.data
  readonly property bool attached: Config.frameStyle === "edge"
  readonly property string direction: Placement.panelEdge(barEdge)
  readonly property bool sideways: direction === "left" || direction === "right"
  readonly property real startOffset: direction === "bottom" || direction === "right"
    ? -Motion.riseDistance : Motion.riseDistance
  readonly property var hostWindow: root.barWindow
  readonly property var hostScreen: hostWindow ? hostWindow.screen : null
  readonly property var frameGeom: FrameLogic.computeInsets({
    screenWidth: hostScreen ? hostScreen.width : 1920,
    screenHeight: hostScreen ? hostScreen.height : 1080,
    style: Config.frameStyle,
    layout: Config.barLayout,
    singleEdge: root.barEdge,
    barHeight: Config.barHeight,
    barHeightExplicit: Config.barHeightExplicit,
    frameBorder: Config.frameBorder,
    frameRadius: Config.frameRadius
  })
  readonly property var attachedPad: FrameLogic.attachedPanelPadding(root.barEdge)
  readonly property int padLeft: root.attached ? root.attachedPad.left : root.contentPadding
  readonly property int padRight: root.attached ? root.attachedPad.right : root.contentPadding
  readonly property int padTop: root.attached ? root.attachedPad.top : root.contentPadding
  readonly property int padBottom: root.attached ? root.attachedPad.bottom : root.contentPadding
  readonly property int maxPanelHeight: Math.min(640, Math.max(320, Math.round(frameGeom.freeHeight * 0.75)))
  readonly property int maxContentHeight: Math.max(0, root.maxPanelHeight - root.padTop - root.padBottom)
  readonly property int desiredFrameWidth: root.contentWidth + root.padLeft + root.padRight
  readonly property int desiredFrameHeight: Math.min(root.maxPanelHeight, layout.implicitHeight + root.padTop + root.padBottom)
  property real triggerCenterInFree: (root.sideways ? frameGeom.freeHeight : frameGeom.freeWidth) / 2

  function updateTriggerCenter(): void {
    if (!root.trigger || !root.hostWindow) {
      root.triggerCenterInFree = (root.sideways ? frameGeom.freeHeight : frameGeom.freeWidth) / 2;
      return;
    }
    const pt = root.trigger.mapToItem(null, root.trigger.width / 2, root.trigger.height / 2);
    if (root.sideways) {
      root.triggerCenterInFree = pt.y - frameGeom.insets.top;
    } else {
      root.triggerCenterInFree = pt.x - frameGeom.insets.left;
    }
  }

  onTriggerChanged: if (open) updateTriggerCenter()
  onBarEdgeChanged: if (open) updateTriggerCenter()
  onFrameGeomChanged: if (open) updateTriggerCenter()
  Component.onCompleted: updateTriggerCenter()
  readonly property var attachedGeom: FrameLogic.computeAttachedPanelGeometry({
    barEdge: root.barEdge,
    freeWidth: frameGeom.freeWidth,
    freeHeight: frameGeom.freeHeight,
    radius: frameGeom.radius,
    panelWidth: root.desiredFrameWidth,
    panelHeight: root.desiredFrameHeight,
    triggerCenter: root.triggerCenterInFree,
    scale: root.hostScreen ? root.hostScreen.devicePixelRatio : 1
  })
  readonly property var attachedScreenRect: FrameLogic.attachedPanelScreenRect({
    barEdge: root.barEdge,
    frameGeom: root.frameGeom,
    attachedGeom: root.attachedGeom
  })
  readonly property int screenWidthWatch: hostScreen ? hostScreen.width : 0
  readonly property int screenHeightWatch: hostScreen ? hostScreen.height : 0

  onScreenWidthWatchChanged: closeNow()
  onScreenHeightWatchChanged: closeNow()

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
    contentBox.reveal = 0;
  }

  function animateShow(): void {
    FrameProbe.reportGraphics(contentBox.GraphicsInfo.api);
    if (panelId !== "") {
      FrameProbe.begin("panel:" + panelId + ":open");
    }
    const busy = entry.running || exit.running || entryGui.running || exitGui.running;
    stopAll();
    const speed = Motion.speed(root.motionSurface);
    const useSpring = root.attached && !root.durationEntry && speed > 0;
    const m = useSpring ? "gui" : PanelMotion.mode(speed, Motion.useAnimators, busy);
    if (m === "instant") {
      contentBox.x = 0;
      contentBox.y = 0;
      contentBox.opacity = 1;
      contentBox.reveal = 1;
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
    const useSpring = root.attached && !root.durationEntry && speed > 0;
    const m = useSpring ? "gui" : PanelMotion.mode(speed, Motion.useAnimators, busy);
    if (m === "instant") {
      finishHide();
    } else if (m === "animators") {
      exit.restart();
    } else {
      exitGui.restart();
    }
  }

  function closeNow(): void {
    const surfaceVis = root.useSurfaceOverlay ? attachedCanvas.visible : popup.visible;
    if (!open && !surfaceVis) {
      return;
    }
    stopAll();
    priv.closing = false;
    resetHidden();
    popup.visible = false;
    if (root.useSurfaceOverlay) {
      attachedCanvas.visible = false;
    }
    if (root.shellSurface && root.shellSurface.activePanel === root) {
      root.shellSurface.activePanel = null;
    }
    open = false;
    if (surfaceVis) {
      logClosed();
    }
  }

  function finishHide(): void {
    resetHidden();
    priv.closing = false;
    popup.visible = false;
    if (root.useSurfaceOverlay) {
      attachedCanvas.visible = false;
    }
    if (root.shellSurface && root.shellSurface.activePanel === root) {
      root.shellSurface.activePanel = null;
    }
    logClosed();
    const target = root.returnFocusTarget && root.returnFocusTarget.visible ? root.returnFocusTarget
      : (root.trigger && root.trigger.visible ? root.trigger : root.fallbackTrigger);
    root.returnFocusTarget = null;
    if (target) {
      target.forceActiveFocus(Qt.PopupFocusReason);
    }
  }

  onUseSurfaceOverlayChanged: {
    if (!root.useSurfaceOverlay) {
      attachedCanvas.visible = true;
    } else if (!root.open && !priv.closing) {
      attachedCanvas.visible = false;
    }
  }

  onOpenChanged: {
    if (open) {
      updateTriggerCenter();
      priv.closing = false;
      if (root.useSurfaceOverlay) {
        popup.visible = false;
        attachedCanvas.visible = true;
        root.shellSurface.activePanel = root;
      } else {
        attachedCanvas.visible = true;
        popup.visible = true;
      }
      animateShow();
    } else if (root.useSurfaceOverlay ? attachedCanvas.visible : popup.visible) {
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

      NumberAnimation {
        target: root.attached ? contentBox : null
        property: "reveal"
        to: 1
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

      NumberAnimation {
        target: root.attached ? contentBox : null
        property: "reveal"
        to: 0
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

      NumberAnimation {
        target: root.attached ? contentBox : null
        property: "reveal"
        to: 1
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

      NumberAnimation {
        target: root.attached ? contentBox : null
        property: "reveal"
        to: 0
        duration: priv.exitDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.curveIn
      }
    },

    Connections {
      target: Config
      function onFrameStyleChanged(): void { root.closeNow(); }
      function onBarLayoutChanged(): void { root.closeNow(); }
      function onFrameRadiusChanged(): void { root.closeNow(); }
      function onFrameBorderChanged(): void { root.closeNow(); }
    },

    PopupWindow {
      id: popup

    anchor.window: !root.useSurfaceOverlay && root.attached && root.hostWindow ? root.hostWindow : null
    anchor.item: !root.useSurfaceOverlay && root.attached && root.hostWindow ? null : root.trigger
    anchor.rect: {
      if (!root.attached || !root.hostWindow) {
        return root.trigger
          ? Qt.rect(0, 0, Math.max(1, root.trigger.width), Math.max(1, root.trigger.height))
          : Qt.rect(0, 0, 1, 1);
      }
      const g = root.attachedGeom;
      const ins = root.frameGeom.insets;
      const overlap = root.effectiveAlpha < 1 ? 0 : 1;
      if (root.barEdge === "top") {
        return Qt.rect(ins.left + g.clampedStart - g.leadingFillet, 0, g.popupWidth, Math.max(1, root.hostWindow.height - overlap));
      }
      if (root.barEdge === "bottom") {
        return Qt.rect(ins.left + g.clampedStart - g.leadingFillet, overlap, g.popupWidth, 1);
      }
      if (root.barEdge === "left") {
        const yOff = root.frameGeom.layout === "four" ? 0 : ins.top;
        return Qt.rect(0, yOff + g.clampedStart - g.leadingFillet, Math.max(1, root.hostWindow.width - overlap), g.popupHeight);
      }
      const yOff = root.frameGeom.layout === "four" ? 0 : ins.top;
      return Qt.rect(overlap, yOff + g.clampedStart - g.leadingFillet, 1, g.popupHeight);
    }
    anchor.edges: openingEdge
    anchor.gravity: openingEdge
    anchor.adjustment: root.attached ? PopupAdjustment.None : PopupAdjustment.Slide
    color: "transparent"
    visible: false
    grabFocus: true
    mask: root.attached ? attachedMask : null
    BackgroundEffect.blurRegion: !root.useSurfaceOverlay && BlurLogic.usesRegion(Config.barBlur, Config.barBlurBackend)
      ? popupBlurRegion
      : null

    BlurRegion {
      id: popupBlurRegion

      plate: frame
      cornerRadius: 16
    }

    Region {
      id: attachedMask
      Region {
        item: frame
      }
    }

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

    implicitWidth: root.attached ? root.attachedGeom.popupWidth : (frame.implicitWidth + (root.sideways ? 28 + triggerInset : 2 * root.horizontalInset))
    implicitHeight: root.attached ? root.attachedGeom.popupHeight : (frame.implicitHeight + (root.sideways ? 8
      : root.gapFromBar >= 0 ? 24 + triggerInset + root.gapFromBar : 28 + triggerInset))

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
      id: popupCanvas

      width: popup.implicitWidth
      height: popup.implicitHeight

      Item {
        id: attachedCanvas

        parent: root.useSurfaceOverlay ? root.shellSurface.attachedOverlayHost : popupCanvas
        visible: !root.useSurfaceOverlay
        x: root.useSurfaceOverlay ? root.attachedScreenRect.x : 0
        y: root.useSurfaceOverlay ? root.attachedScreenRect.y : 0
        width: root.useSurfaceOverlay ? root.attachedScreenRect.width : popup.implicitWidth
        height: root.useSurfaceOverlay ? root.attachedScreenRect.height : popup.implicitHeight

      // Attached concave fillets drawn outside `frame` via SDF rings (no Shape tessellation)
      Item {
        id: filletShape

        visible: root.attached && (root.sideways ? frame.width : frame.height) > 0
        anchors.fill: parent

        readonly property var g: root.attachedGeom
        readonly property real animatedDepth: root.sideways ? frame.width : frame.height
        readonly property color fill: Qt.alpha(Theme.background, root.effectiveAlpha)

        // Leading bar-junction fillet
        ConcaveFlare {
          readonly property real f: Math.min(filletShape.g.leadingFillet, filletShape.animatedDepth)
          radius: f
          fillColor: filletShape.fill
          arcCenter: (filletShape.g.barEdge === "top" || filletShape.g.barEdge === "left")
            ? (filletShape.g.barEdge === "top" ? "bl" : "tr")
            : "tl"
          x: filletShape.g.barEdge === "top" || filletShape.g.barEdge === "bottom"
            ? frame.x - f
            : (filletShape.g.barEdge === "left" ? 0 : frame.x + frame.width - f)
          y: filletShape.g.barEdge === "top"
            ? 0
            : (filletShape.g.barEdge === "bottom" ? attachedCanvas.height - f : frame.y - f)
        }

        // Trailing bar-junction fillet
        ConcaveFlare {
          readonly property real f: Math.min(filletShape.g.trailingFillet, filletShape.animatedDepth)
          radius: f
          fillColor: filletShape.fill
          arcCenter: filletShape.g.barEdge === "bottom"
            ? "tr"
            : (filletShape.g.barEdge === "right" ? "bl" : "br")
          x: filletShape.g.barEdge === "top" || filletShape.g.barEdge === "bottom"
            ? frame.x + frame.width
            : (filletShape.g.barEdge === "left" ? 0 : frame.x + frame.width - f)
          y: filletShape.g.barEdge === "top"
            ? 0
            : (filletShape.g.barEdge === "bottom" ? attachedCanvas.height - f : frame.y + frame.height)
        }

        // Band-merge fillet on leading side when panel touches leading band
        ConcaveFlare {
          readonly property real f: Math.min(filletShape.g.freeEdgeLeadingExtension, filletShape.animatedDepth)
          radius: f
          fillColor: filletShape.fill
          arcCenter: filletShape.g.barEdge === "bottom"
            ? "tr"
            : (filletShape.g.barEdge === "right" ? "bl" : "br")
          x: filletShape.g.barEdge === "right"
            ? frame.x - f
            : (filletShape.g.barEdge === "left" ? frame.x + frame.width : 0)
          y: filletShape.g.barEdge === "top"
            ? frame.y + frame.height
            : (filletShape.g.barEdge === "bottom" ? frame.y - f : frame.y)
        }

        // Band-merge fillet on trailing side when panel touches trailing band
        ConcaveFlare {
          readonly property real f: Math.min(filletShape.g.freeEdgeTrailingExtension, filletShape.animatedDepth)
          radius: f
          fillColor: filletShape.fill
          arcCenter: filletShape.g.barEdge === "top"
            ? "bl"
            : (filletShape.g.barEdge === "left" ? "tr" : "tl")
          x: filletShape.g.barEdge === "right"
            ? frame.x - f
            : (filletShape.g.barEdge === "left" ? frame.x + frame.width : attachedCanvas.width - f)
          y: filletShape.g.barEdge === "bottom"
            ? frame.y - f
            : (filletShape.g.barEdge === "top" ? frame.y + frame.height : frame.y + frame.height - f)
        }
      }

      Rectangle {
        id: frame

        readonly property real revealProgress: root.attached ? Math.max(0, Math.min(1, contentBox.reveal)) : 1

        x: root.attached
          ? (root.barEdge === "right" ? root.attachedGeom.panelX + root.attachedGeom.panelWidth - frame.width : root.attachedGeom.panelX)
          : (contentBox.x + (root.sideways ? (root.direction === "left" ? 24 : 4) : root.horizontalInset))
        y: root.attached
          ? (root.barEdge === "bottom" ? root.attachedGeom.panelY + root.attachedGeom.panelHeight - frame.height : root.attachedGeom.panelY)
          : (contentBox.y + (root.direction === "top" ? 24
            : !root.sideways && root.gapFromBar >= 0 ? popup.triggerInset + root.gapFromBar : 4))
        width: root.attached
          ? (root.sideways ? Math.round(root.attachedGeom.panelWidth * revealProgress) : root.attachedGeom.panelWidth)
          : root.desiredFrameWidth
        height: root.attached
          ? (root.sideways ? root.attachedGeom.panelHeight : Math.round(root.attachedGeom.panelHeight * revealProgress))
          : root.desiredFrameHeight
        implicitWidth: root.desiredFrameWidth
        implicitHeight: root.desiredFrameHeight
        radius: root.attached ? 0 : 16
        color: root.attached ? "transparent" : root.frameColor
        opacity: root.attached ? 1 : contentBox.opacity
        border.width: root.attached ? 0 : 1
        border.color: Theme.border
        clip: root.attached

        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.AllButtons
          enabled: root.useSurfaceOverlay
        }

        // Attached background with native SDF per-corner radii
        Rectangle {
          id: panelShape

          visible: root.attached
          anchors.fill: parent
          color: Qt.alpha(Theme.background, root.effectiveAlpha)

          readonly property var g: root.attachedGeom
          readonly property int r: Math.min(root.frameGeom.radius, Math.floor(Math.min(panelShape.width, panelShape.height) / 2))

          topLeftRadius: (!g.touchesFreeEdge && ((g.barEdge === "bottom" && !g.touchesLeadingBand) || (g.barEdge === "right" && !g.touchesLeadingBand))) ? r : 0
          topRightRadius: (!g.touchesFreeEdge && ((g.barEdge === "bottom" && !g.touchesTrailingBand) || (g.barEdge === "left" && !g.touchesLeadingBand))) ? r : 0
          bottomRightRadius: (!g.touchesFreeEdge && ((g.barEdge === "top" && !g.touchesTrailingBand) || (g.barEdge === "left" && !g.touchesTrailingBand))) ? r : 0
          bottomLeftRadius: (!g.touchesFreeEdge && ((g.barEdge === "top" && !g.touchesLeadingBand) || (g.barEdge === "right" && !g.touchesTrailingBand))) ? r : 0
        }

        Item {
          id: contentBox

          property real reveal: 0

          width: parent.width
          height: parent.height
          x: root.sideways ? root.startOffset : 0
          y: root.sideways ? 0 : root.startOffset
          opacity: 0
        }

        Keys.onPressed: event => {
          if (event.key === Qt.Key_Escape) {
            root.open = false;
            event.accepted = true;
          } else {
            root.handleKey(event);
          }
        }

        Flickable {
          x: root.attached ? (root.barEdge === "left" ? frame.width - root.attachedGeom.panelWidth : 0) : 0
          y: root.attached ? (root.barEdge === "top" ? frame.height - root.attachedGeom.panelHeight : 0) : 0
          width: root.attached ? root.attachedGeom.panelWidth : parent.width
          height: root.attached ? root.attachedGeom.panelHeight : parent.height
          contentWidth: layout.implicitWidth + root.padLeft + root.padRight
          contentHeight: layout.implicitHeight + root.padTop + root.padBottom
          clip: true
          interactive: contentWidth > width || contentHeight > height
          boundsBehavior: Flickable.StopAtBounds
          opacity: root.attached ? contentBox.opacity : 1

          Controls.ScrollBar.vertical: Controls.ScrollBar {
            policy: parent.contentHeight > parent.height ? Controls.ScrollBar.AsNeeded : Controls.ScrollBar.AlwaysOff
            width: 8
            padding: 2
            background: Item {}
            contentItem: Rectangle {
              implicitWidth: 3
              radius: 1.5
              color: Qt.alpha(Theme.mutedForeground, 0.45)
            }
          }

          Column {
            id: layout

            x: root.padLeft
            y: root.padTop
            width: root.contentWidth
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
    }
  }
  ]
}
