import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "lib/frame.js" as FrameLogic

// Renders the Paper frame ring (non-bar border bands and four rounded inner
// corner cutouts) for one output. Every surface is click-through.
Scope {
  id: root

  required property var modelData
  readonly property var screen: modelData
  readonly property string singleEdge: FrameLogic.EDGES.indexOf(Quickshell.env("NOIR_SHELL_BAR_EDGE")) !== -1
    ? Quickshell.env("NOIR_SHELL_BAR_EDGE")
    : "bottom"
  readonly property var frameGeometry: FrameLogic.computeInsets({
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

  Variants {
    model: root.frameGeometry.bandEdges

    PanelWindow {
      id: bandWin

      required property string modelData
      readonly property bool vertical: FrameLogic.isVertical(modelData)

      screen: root.screen
      anchors {
        top: vertical || modelData === "top"
        bottom: vertical || modelData === "bottom"
        left: !vertical || modelData === "left"
        right: !vertical || modelData === "right"
      }
      implicitWidth: vertical ? Config.frameBorder : 0
      implicitHeight: vertical ? 0 : Config.frameBorder
      exclusiveZone: Config.frameBorder
      color: Qt.alpha(Theme.background, Config.barOpacity)
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.namespace: Config.barBlur ? "noir-shell-frame-band" : "noir-shell-frame-band-noblur"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}

      Connections {
        target: Config
        function onBarBlurChanged(): void {
          bandWin.visible = false;
          Qt.callLater(() => {
            bandWin.visible = true;
          });
        }
      }
    }
  }

  PanelWindow {
    id: cornersWindow

    visible: root.frameGeometry.style === "edge" && root.frameGeometry.radius > 0
    screen: root.screen
    anchors {
      top: true
      bottom: true
      left: true
      right: true
    }
    margins {
      top: root.frameGeometry.insets.top
      bottom: root.frameGeometry.insets.bottom
      left: root.frameGeometry.insets.left
      right: root.frameGeometry.insets.right
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: Config.barBlur ? "noir-shell-frame-corners" : "noir-shell-frame-corners-noblur"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    readonly property int cornerRadius: root.frameGeometry.radius

    Connections {
      target: Config
      function onBarBlurChanged(): void {
        cornersWindow.visible = false;
        Qt.callLater(() => {
          cornersWindow.visible = Qt.binding(() => root.frameGeometry.style === "edge" && root.frameGeometry.radius > 0);
        });
      }
    }

    // Top-left concave fillet
    Shape {
      id: tlCorner
      x: 0
      y: 0
      width: cornersWindow.cornerRadius
      height: cornersWindow.cornerRadius
      ShapePath {
        strokeWidth: -1
        fillColor: Qt.alpha(Theme.background, Config.barOpacity)
        startX: 0
        startY: 0
        PathLine { x: tlCorner.width; y: 0 }
        PathArc {
          x: 0
          y: tlCorner.height
          radiusX: tlCorner.width
          radiusY: tlCorner.height
          direction: PathArc.Counterclockwise
        }
        PathLine { x: 0; y: 0 }
      }
    }

    // Top-right concave fillet
    Shape {
      id: trCorner
      x: cornersWindow.width - cornersWindow.cornerRadius
      y: 0
      width: cornersWindow.cornerRadius
      height: cornersWindow.cornerRadius
      ShapePath {
        strokeWidth: -1
        fillColor: Qt.alpha(Theme.background, Config.barOpacity)
        startX: trCorner.width
        startY: 0
        PathLine { x: trCorner.width; y: trCorner.height }
        PathArc {
          x: 0
          y: 0
          radiusX: trCorner.width
          radiusY: trCorner.height
          direction: PathArc.Counterclockwise
        }
        PathLine { x: trCorner.width; y: 0 }
      }
    }

    // Bottom-right concave fillet
    Shape {
      id: brCorner
      x: cornersWindow.width - cornersWindow.cornerRadius
      y: cornersWindow.height - cornersWindow.cornerRadius
      width: cornersWindow.cornerRadius
      height: cornersWindow.cornerRadius
      ShapePath {
        strokeWidth: -1
        fillColor: Qt.alpha(Theme.background, Config.barOpacity)
        startX: brCorner.width
        startY: brCorner.height
        PathLine { x: 0; y: brCorner.height }
        PathArc {
          x: brCorner.width
          y: 0
          radiusX: brCorner.width
          radiusY: brCorner.height
          direction: PathArc.Counterclockwise
        }
        PathLine { x: brCorner.width; y: brCorner.height }
      }
    }

    // Bottom-left concave fillet
    Shape {
      id: blCorner
      x: 0
      y: cornersWindow.height - cornersWindow.cornerRadius
      width: cornersWindow.cornerRadius
      height: cornersWindow.cornerRadius
      ShapePath {
        strokeWidth: -1
        fillColor: Qt.alpha(Theme.background, Config.barOpacity)
        startX: 0
        startY: blCorner.height
        PathLine { x: 0; y: 0 }
        PathArc {
          x: blCorner.width
          y: blCorner.height
          radiusX: blCorner.width
          radiusY: blCorner.height
          direction: PathArc.Counterclockwise
        }
        PathLine { x: 0; y: blCorner.height }
      }
    }
  }
}
