import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "lib/frame.js" as FrameLogic

// Hosts the unified fullscreen layer surface (bars, frame bands, concave corners,
// and attached panels) for one output, plus 1px invisible exclusion strips.
Scope {
  id: root

  required property var screenObj
  readonly property var screen: screenObj
  property string singleEdge: "bottom"
  property string layoutMode: "single"
  property var barEdges: [singleEdge]
  property var outputCoordinator: null

  property var activePanel: null
  readonly property bool hasOpenPanel: activePanel !== null
  readonly property alias attachedOverlayHost: overlayHost

  property Item topBar: null
  property Item bottomBar: null
  property Item leftBar: null
  property Item rightBar: null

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
    layout: Config.barLayout,
    singleEdge: singleEdge,
    barHeight: Config.barHeight,
    barHeightExplicit: Config.barHeightExplicit,
    frameBorder: Config.frameBorder,
    frameRadius: Config.frameRadius
  })

  component ConcaveCorner: Shape {
    id: cornerShape

    required property string corner
    property int radius: 0
    property color fillColor: "transparent"

    width: radius
    height: radius

    ShapePath {
      strokeWidth: -1
      fillColor: cornerShape.fillColor
      startX: (cornerShape.corner === "tr" || cornerShape.corner === "br") ? cornerShape.width : 0
      startY: (cornerShape.corner === "br" || cornerShape.corner === "bl") ? cornerShape.height : 0
      PathLine {
        x: (cornerShape.corner === "tl" || cornerShape.corner === "tr") ? cornerShape.width : 0
        y: (cornerShape.corner === "tr" || cornerShape.corner === "br") ? cornerShape.height : 0
      }
      PathArc {
        x: (cornerShape.corner === "tl" || cornerShape.corner === "tr") ? 0 : cornerShape.width
        y: (cornerShape.corner === "tl" || cornerShape.corner === "bl") ? cornerShape.height : 0
        radiusX: cornerShape.width
        radiusY: cornerShape.height
        direction: PathArc.Counterclockwise
      }
      PathLine {
        x: (cornerShape.corner === "tr" || cornerShape.corner === "br") ? cornerShape.width : 0
        y: (cornerShape.corner === "br" || cornerShape.corner === "bl") ? cornerShape.height : 0
      }
    }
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
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: Config.barBlur ? "noir-shell-bar" : "noir-shell-bar-noblur"

    mask: Region {
      Region {
        item: backdrop
        enabled: root.hasOpenPanel
      }
      Region {
        item: root.topBar
        enabled: root.topBar !== null
      }
      Region {
        item: root.bottomBar
        enabled: root.bottomBar !== null
      }
      Region {
        item: root.leftBar
        enabled: root.leftBar !== null
      }
      Region {
        item: root.rightBar
        enabled: root.rightBar !== null
      }
    }

    Connections {
      target: Config
      function onBarBlurChanged(): void {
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

      ConcaveCorner {
        corner: "tl"
        x: 0
        y: 0
        radius: root.surfaceRects.radius
        fillColor: Qt.alpha(Theme.background, Config.barOpacity)
      }
      ConcaveCorner {
        corner: "tr"
        x: cornersContainer.width - root.surfaceRects.radius
        y: 0
        radius: root.surfaceRects.radius
        fillColor: Qt.alpha(Theme.background, Config.barOpacity)
      }
      ConcaveCorner {
        corner: "br"
        x: cornersContainer.width - root.surfaceRects.radius
        y: cornersContainer.height - root.surfaceRects.radius
        radius: root.surfaceRects.radius
        fillColor: Qt.alpha(Theme.background, Config.barOpacity)
      }
      ConcaveCorner {
        corner: "bl"
        x: 0
        y: cornersContainer.height - root.surfaceRects.radius
        radius: root.surfaceRects.radius
        fillColor: Qt.alpha(Theme.background, Config.barOpacity)
      }
    }

    Item {
      id: barsContainer
      anchors.fill: parent

      Repeater {
        model: root.surfaceRects.barRects

        Bar {
          required property var modelData

          shellSurface: root
          screenObj: root.screen
          edgeOverride: modelData.edge
          outputCoordinator: root.outputCoordinator
          x: modelData.x
          y: modelData.y
          width: modelData.width
          height: modelData.height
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
