import QtQuick
import Quickshell
import Quickshell.Wayland
import "lib/barvisibility.js" as BarVisibility
import "lib/blur.js" as BlurLogic
import "lib/frame.js" as FrameLogic
import "lib/outputs.js" as OutputLogic
import "ui" as Ui

// Hosts the unified fullscreen layer surface (bars, frame bands, concave corners,
// and attached panels) for one output, plus 1px invisible exclusion strips.
Scope {
  id: root

  required property var screenObj
  readonly property var screen: screenObj
  property var outputCoordinator: null
  // Frame-only outputs (no bar) still draw the edge bands and rounded
  // corners so windows sit inside the same frame everywhere.
  property bool frameOnly: false

  property var activePanel: null
  readonly property bool hasOpenPanel: activePanel !== null
  readonly property alias attachedOverlayHost: overlayHost

  property Item topBar: null
  property Item bottomBar: null
  property Item leftBar: null
  property Item rightBar: null

  readonly property string outputName: screen && OutputLogic.isValidOutputName(screen.name)
    ? screen.name
    : ""

  Timer {
    id: barCheckTimer

    interval: 1000
    repeat: false
    running: false

    onTriggered: {
      if (root.frameOnly || root.outputName === "") {
        return;
      }
      const backed = surfaceWindow.backingWindowVisible === true;
      console.log("noir-shell: bar window " + root.outputName +
        " backed=" + (backed ? "true" : "false"));

      const forcedFailure = Quickshell.env("NOIR_SHELL_FAIL_OUTPUT") === root.outputName;
      if (!backed || forcedFailure) {
        Outputs.reportFailure(root.outputName, "not visible");
      } else {
        Outputs.reportHealthy(root.outputName);
        console.log("noir-shell: bar on " + root.outputName);
      }
    }
  }

  Component.onCompleted: {
    if (!root.frameOnly) {
      barCheckTimer.restart();
    }
  }

  function setBarItem(edge: string, item: Item): void {
    if (edge === "top") topBar = item;
    else if (edge === "bottom") bottomBar = item;
    else if (edge === "left") leftBar = item;
    else if (edge === "right") rightBar = item;
  }

  function clearBarItem(edge: string, item: Item): void {
    if (edge === "top" && topBar === item) topBar = null;
    else if (edge === "bottom" && bottomBar === item) bottomBar = null;
    else if (edge === "left" && leftBar === item) leftBar = null;
    else if (edge === "right" && rightBar === item) rightBar = null;
  }

  readonly property var surfaceRects: FrameLogic.computeSurfaceRects({
    screenWidth: screen ? screen.width : 0,
    screenHeight: screen ? screen.height : 0,
    style: Config.frameStyle,
    edgeModes: Config.barEdges,
    barHeight: Config.barHeight,
    barHeightExplicit: Config.barHeightExplicit,
    frameBorder: Config.frameBorder,
    frameRadius: Config.frameRadius,
    frameOnly: root.frameOnly
  })

  // A frame corner fillet fades under the revealed auto-hide bar of either
  // edge that forms the corner (the bar draws its own joins there).
  function edgeReveal(bar: var): real {
    return bar ? BarVisibility.reveal(bar.effMode, bar.slide) : 0;
  }

  function cornerOpacity(edgeA: var, edgeB: var): real {
    return BarVisibility.cornerOpacity(root.edgeReveal(edgeA), root.edgeReveal(edgeB));
  }

  function cornerOverlapsActivePanel(cx: real, cy: real, r: real): bool {
    if (!root.hasOpenPanel || !root.activePanel || !root.activePanel.attachedScreenRect) {
      return false;
    }
    const p = root.activePanel.attachedScreenRect;
    const gx = root.surfaceRects.insets.left + cx;
    const gy = root.surfaceRects.insets.top + cy;
    return gx < p.x + p.width && gx + r > p.x && gy < p.y + p.height && gy + r > p.y;
  }

  readonly property var panelBlur: root.panelBlurRect()

  // Window rectangle and corner radii of the open panel's plate, or zeros.
  function panelBlurRect(): var {
    const none = { x: 0, y: 0, width: 0, height: 0, tl: 0, tr: 0, bl: 0, br: 0 };
    const panel = root.hasOpenPanel ? root.activePanel : null;
    const plate = panel ? panel.blurPlate : null;
    if (!plate || !plate.visible || plate.width <= 0 || plate.height <= 0 || plate.opacity <= 0.05) {
      return none;
    }
    // Reading the plate and every ancestor makes the binding follow moves and resizes.
    let node = plate;
    while (node) {
      void (node.x + node.y + node.width + node.height + node.scale);
      node = node.parent;
    }
    const origin = plate.mapToItem(null, 0, 0);
    const w = Math.round(plate.width);
    const h = Math.round(plate.height);
    return {
      x: Math.round(origin.x),
      y: Math.round(origin.y),
      width: w,
      height: h,
      tl: BlurLogic.clampRadius(panel.blurTopLeftRadius, w, h),
      tr: BlurLogic.clampRadius(panel.blurTopRightRadius, w, h),
      bl: BlurLogic.clampRadius(panel.blurBottomLeftRadius, w, h),
      br: BlurLogic.clampRadius(panel.blurBottomRightRadius, w, h)
    };
  }

  PanelWindow {
    id: surfaceWindow

    screen: root.screen
    anchors {
      top: true
      bottom: true
      left: true
      right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    // While a fullscreen window is on an output that has an auto-hide bar
    // (or a visible one that turns auto-hide on fullscreen) the surface uses Overlay so the reveal strip still works.
    WlrLayershell.layer: BarVisibility.surfaceLayer(
      BarVisibility.hasAutoHide(Config.barEdges, Config.barHideOnFullscreen),
      FullscreenWatch.isFullscreen(root.outputName)
    ) === "overlay" ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: BlurLogic.namespaceFor("noir-shell-bar", Config.barBlur, Config.barBlurBackend)
    BackgroundEffect.blurRegion: BlurLogic.usesRegion(Config.barBlur, Config.barBlurBackend)
      ? surfaceBlurRegion
      : null

    Region {
      id: surfaceBlurRegion

      BlurRegion {
        plate: root.topBar
        active: root.topBar ? !root.topBar.settledHidden : true
        cornerRadius: 0
      }
      BlurRegion {
        plate: root.bottomBar
        active: root.bottomBar ? !root.bottomBar.settledHidden : true
        cornerRadius: 0
      }
      BlurRegion {
        plate: root.leftBar
        active: root.leftBar ? !root.leftBar.settledHidden : true
        cornerRadius: 0
      }
      BlurRegion {
        plate: root.rightBar
        active: root.rightBar ? !root.rightBar.settledHidden : true
        cornerRadius: 0
      }
      // Explicit window coordinates, not an item region: the panel plate is
      // reparented into the overlay host and animates its reveal, and an
      // item region kept an earlier, larger rectangle (a second layer
      // around the panel).
      Region {
        x: root.panelBlur.x
        y: root.panelBlur.y
        width: root.panelBlur.width
        height: root.panelBlur.height
        topLeftRadius: root.panelBlur.tl
        topRightRadius: root.panelBlur.tr
        bottomLeftRadius: root.panelBlur.bl
        bottomRightRadius: root.panelBlur.br
      }
    }

    mask: Region {
      Region {
        item: root.hasOpenPanel ? backdrop : null
      }
      Region {
        item: root.topBar ? root.topBar.maskItem : null
      }
      Region {
        item: root.bottomBar ? root.bottomBar.maskItem : null
      }
      Region {
        item: root.leftBar ? root.leftBar.maskItem : null
      }
      Region {
        item: root.rightBar ? root.rightBar.maskItem : null
      }
    }

    // The compositor stops sending pointer input to a layer surface that sat under a
    // fullscreen window and does not resume it when that window goes. Mapping the
    // surface again, as the blur switch does, gives it back (restarting the shell did).
    property bool underFullscreen: false

    Connections {
      target: FullscreenWatch
      function onFullscreenNamesChanged(): void {
        const now = FullscreenWatch.isFullscreen(root.outputName);
        const was = surfaceWindow.underFullscreen;
        surfaceWindow.underFullscreen = now;
        if (was && !now) {
          remapTimer.restart();
        }
      }
    }

    Timer {
      id: remapTimer

      interval: 250
      repeat: false
      onTriggered: {
        // The window only changed workspace: the surface never sat under it, and
        // mapping it again would make the bars blink.
        if (FullscreenWatch.hasFullscreenWindow(root.outputName)) {
          console.log("noir-shell: bar surface kept on " + root.outputName);
          return;
        }
        console.log("noir-shell: bar surface remapped on " + root.outputName);
        surfaceWindow.visible = false;
        Qt.callLater(() => {
          surfaceWindow.visible = true;
        });
      }
    }

    Connections {
      target: Config
      function onBarBlurChanged(): void {
        if (BlurLogic.backendOf(Config.barBlurBackend) !== "rule") {
          return;
        }
        if (root.activePanel) {
          root.activePanel.open = false;
        }
        surfaceWindow.visible = false;
        Qt.callLater(() => {
          surfaceWindow.visible = true;
        });
      }
      function onBarBlurBackendChanged(): void {
        if (!Config.barBlur) {
          return;
        }
        if (root.activePanel) {
          root.activePanel.open = false;
        }
        surfaceWindow.visible = false;
        Qt.callLater(() => {
          surfaceWindow.visible = true;
        });
      }
    }

    // Placed below barsContainer and overlayHost so clicks outside close the active panel
    MouseArea {
      id: backdrop
      anchors.fill: parent
      visible: root.hasOpenPanel
      enabled: root.hasOpenPanel
      acceptedButtons: Qt.AllButtons
      onClicked: {
        if (root.activePanel) {
          root.activePanel.open = false;
        }
      }
    }

    // Edge frame bands
    Repeater {
      model: Config.frameStyle === "edge" ? root.surfaceRects.bandRects : []

      Rectangle {
        required property var modelData

        x: modelData.x
        y: modelData.y
        width: modelData.width
        height: modelData.height
        color: Qt.alpha(Theme.background, Config.barOpacity)
      }
    }

    // Edge frame concave corners
    Item {
      id: cornersContainer
      visible: Config.frameStyle === "edge" && root.surfaceRects.radius > 0
      x: root.surfaceRects.insets.left
      y: root.surfaceRects.insets.top
      width: root.surfaceRects.freeWidth
      height: root.surfaceRects.freeHeight

      ConcaveFlare {
        arcCenter: "br"
        x: 0
        y: 0
        radius: root.surfaceRects.radius
        opacity: root.cornerOpacity(root.topBar, root.leftBar)
        fillColor: Qt.alpha(Theme.background, Config.barOpacity)
        visible: radius > 0 && !root.cornerOverlapsActivePanel(x, y, radius)
      }
      ConcaveFlare {
        arcCenter: "bl"
        x: cornersContainer.width - root.surfaceRects.radius
        y: 0
        radius: root.surfaceRects.radius
        opacity: root.cornerOpacity(root.topBar, root.rightBar)
        fillColor: Qt.alpha(Theme.background, Config.barOpacity)
        visible: radius > 0 && !root.cornerOverlapsActivePanel(x, y, radius)
      }
      ConcaveFlare {
        arcCenter: "tl"
        x: cornersContainer.width - root.surfaceRects.radius
        y: cornersContainer.height - root.surfaceRects.radius
        radius: root.surfaceRects.radius
        opacity: root.cornerOpacity(root.bottomBar, root.rightBar)
        fillColor: Qt.alpha(Theme.background, Config.barOpacity)
        visible: radius > 0 && !root.cornerOverlapsActivePanel(x, y, radius)
      }
      ConcaveFlare {
        arcCenter: "tr"
        x: 0
        y: cornersContainer.height - root.surfaceRects.radius
        radius: root.surfaceRects.radius
        opacity: root.cornerOpacity(root.bottomBar, root.leftBar)
        fillColor: Qt.alpha(Theme.background, Config.barOpacity)
        visible: radius > 0 && !root.cornerOverlapsActivePanel(x, y, radius)
      }
    }

    Item {
      id: barsContainer
      anchors.fill: parent

      Repeater {
        model: root.frameOnly ? [] : root.surfaceRects.barRects

        Bar {
          required property var modelData

          shellSurface: root
          screenObj: root.screen
          edgeOverride: modelData.edge
          outputCoordinator: root.outputCoordinator
          baseX: modelData.x
          baseY: modelData.y
          width: modelData.width
          height: modelData.height
          // Horizontal bars paint above the vertical ones where a revealed
          // bar overlaps a corner.
          z: modelData.vertical ? 0 : 1
          Component.onCompleted: root.setBarItem(modelData.edge, this)
          Component.onDestruction: root.clearBarItem(modelData.edge, this)
        }
      }
    }

    Item {
      id: overlayHost
      anchors.fill: parent
    }
  }

  Variants {
    model: root.surfaceRects.exclusionStrips

    PanelWindow {
      required property var modelData

      screen: root.screen
      anchors {
        top: modelData.vertical || modelData.edge === "top"
        bottom: modelData.vertical || modelData.edge === "bottom"
        left: !modelData.vertical || modelData.edge === "left"
        right: !modelData.vertical || modelData.edge === "right"
      }
      implicitWidth: modelData.vertical ? 1 : 0
      implicitHeight: modelData.vertical ? 0 : 1
      exclusiveZone: modelData.exclusiveZone
      color: "transparent"
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.namespace: "noir-shell-exclusion"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}
    }
  }
}
