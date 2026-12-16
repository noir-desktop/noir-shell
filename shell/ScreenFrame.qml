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
      required property string modelData
      readonly property bool vertical: FrameLogic.isVertical(modelData)

      screen: root.screen
      anchors {
        top: !vertical || modelData === "top"
        bottom: !vertical || modelData === "bottom"
        left: vertical || modelData === "left"
        right: vertical || modelData === "right"
      }
      margins {
        top: vertical ? root.frameGeometry.insets.top : 0
        bottom: vertical ? root.frameGeometry.insets.bottom : 0
      }
      implicitWidth: vertical ? Config.frameBorder : 0
      implicitHeight: vertical ? 0 : Config.frameBorder
      exclusiveZone: Config.frameBorder
      color: Theme.background
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.namespace: "noir-shell-frame-band"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}
    }
  }

  PanelWindow {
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
    WlrLayershell.namespace: "noir-shell-frame-corners"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    readonly property int cornerRadius: root.frameGeometry.radius

    // Top-left concave fillet
    Shape {
      id: tlCorner
      x: 0
      y: 0
      width: parent.cornerRadius
      height: parent.cornerRadius
      ShapePath {
        strokeWidth: -1
        fillColor: Theme.background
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
      x: parent.width - parent.cornerRadius
      y: 0
      width: parent.cornerRadius
      height: parent.cornerRadius
      ShapePath {
        strokeWidth: -1
        fillColor: Theme.background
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
      x: parent.width - parent.cornerRadius
      y: parent.height - parent.cornerRadius
      width: parent.cornerRadius
      height: parent.cornerRadius
      ShapePath {
        strokeWidth: -1
        fillColor: Theme.background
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
      y: parent.height - parent.cornerRadius
      width: parent.cornerRadius
      height: parent.cornerRadius
      ShapePath {
        strokeWidth: -1
        fillColor: Theme.background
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
