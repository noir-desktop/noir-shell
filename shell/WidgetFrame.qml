import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import "lib/frame.js" as FrameLogic
import "lib/widgets.js" as WidgetsLogic
import "ui" as Ui

// One interactive desktop widget card shared by the built-in cards and by
// plugin widget cards. The card follows the pointer in edit mode, drops
// across outputs, closes via its corner button, and moves with the
// keyboard through WidgetEditor; it saves every move to the config
// itself. The window that hosts it only positions it and masks it.
Item {
  id: root

  required property string cardId
  required property string screenName
  required property real screenX
  required property real screenY
  required property real insetLeft
  required property real insetTop
  required property real areaW
  required property real areaH
  required property real savedX
  required property real savedY
  required property real normalOffsetX
  required property real normalOffsetY
  required property real cardW
  required property real cardH
  required property bool editMode
  property bool surfaceConfigured: true
  required property Component content
  required property real fadeMs
  required property real risePx

  property var dragPos: null

  visible: opacity > 0.01
  opacity: 1

  Behavior on opacity {
    NumberAnimation {
      duration: root.fadeMs
      easing.type: Easing.OutCubic
    }
  }

  transform: Translate {
    y: (1 - root.opacity) * root.risePx
  }

  readonly property real baseX: root.savedX - WidgetsLogic.effectiveOffset(root.editMode, root.surfaceConfigured, root.normalOffsetX)
  readonly property real baseY: root.savedY - WidgetsLogic.effectiveOffset(root.editMode, root.surfaceConfigured, root.normalOffsetY)
  readonly property bool editVisuals: root.editMode && root.surfaceConfigured
  readonly property var pendingPos: (WidgetEditor.pendingKey !== null && WidgetEditor.pendingKey.id === root.cardId && WidgetEditor.pendingKey.monitor === root.screenName)
    ? { x: WidgetEditor.pendingKey.x, y: WidgetEditor.pendingKey.y }
    : null
  readonly property bool isFocused: WidgetEditor.focusedCard !== null && WidgetEditor.focusedCard.id === root.cardId && WidgetEditor.focusedCard.screen === root.screenName
  readonly property bool isDragging: dragArea.pressed
  readonly property bool ghostedOut: WidgetEditor.dragGhost !== null && WidgetEditor.dragGhost.cardId === root.cardId && WidgetEditor.dragGhost.sourceScreen === root.screenName
  readonly property color selectionColor: Theme.palette?.variant === "light" ? Ui.Tokens.light.surface.selection : Ui.Tokens.dark.surface.selection
  readonly property real liveX: root.dragPos !== null ? root.dragPos.x
    : (root.pendingPos !== null ? root.pendingPos.x : root.baseX)
  readonly property real liveY: root.dragPos !== null ? root.dragPos.y
    : (root.pendingPos !== null ? root.pendingPos.y : root.baseY)
  // A saved size larger than the usable area shrinks to fit at render
  // time; the position is never moved and the config is never rewritten.
  // While a handle drags or keys are pending the draft size wins over the
  // saved one, so the mask, the clamps and the popover use live values.
  property var dragSize: null
  readonly property var pendingSize: (WidgetEditor.pendingKey !== null && WidgetEditor.pendingKey.id === root.cardId && WidgetEditor.pendingKey.monitor === root.screenName
      && typeof WidgetEditor.pendingKey.width === "number" && typeof WidgetEditor.pendingKey.height === "number")
    ? { width: WidgetEditor.pendingKey.width, height: WidgetEditor.pendingKey.height }
    : null
  readonly property var fittedSize: root.dragSize !== null ? root.dragSize
    : (root.pendingSize !== null ? root.pendingSize : WidgetsLogic.clampSize(
      root.cardId, root.cardW, root.cardH, root.savedX, root.savedY, root.areaW, root.areaH))
  readonly property var liveRect: ({ x: root.liveX, y: root.liveY, width: root.fittedSize.width, height: root.fittedSize.height })
  // The instantiated card content (a CalendarWidget for the calendar
  // card): surfaces read live display state off it for the input mask.
  property alias contentItem: contentLoader.item

  x: root.liveRect.x
  y: root.liveRect.y
  width: root.fittedSize.width
  height: root.fittedSize.height
  z: root.isDragging ? 2 : (root.isFocused ? 1 : 0)

  onSavedXChanged: root.dragPos = null
  onSavedYChanged: root.dragPos = null
  onWidthChanged: root.reportSize()
  onHeightChanged: root.reportSize()

  Accessible.role: Accessible.Grouping
  Accessible.name: root.cardId + " widget, on " + root.screenName + ", position " + root.savedX + ", " + root.savedY

  function reportSize(): void {
    WidgetEditor.cardSizes[root.cardId] = { width: root.width, height: root.height };
  }

  // Resize state: the edge being dragged, the press anchor in card
  // coordinates and the size at press. The top-left corner never moves.
  property string resizeEdge: ""
  property real resizeAnchorX: 0
  property real resizeAnchorY: 0
  property real resizeStartW: 0
  property real resizeStartH: 0

  function beginResize(handle: var, edge: string, mx: real, my: real): void {
    WidgetEditor.flushKeys();
    WidgetEditor.dragging = true;
    WidgetEditor.focusedCard = { screen: root.screenName, id: root.cardId };
    root.resizeEdge = edge;
    const p = handle.mapToItem(root, mx, my);
    root.resizeAnchorX = p.x;
    root.resizeAnchorY = p.y;
    root.resizeStartW = root.width;
    root.resizeStartH = root.height;
  }

  function updateResize(handle: var, edge: string, mx: real, my: real): void {
    if (root.resizeEdge === "") {
      return;
    }
    const p = handle.mapToItem(root, mx, my);
    root.dragSize = WidgetsLogic.resizeCard(
      { id: root.cardId, x: root.savedX, y: root.savedY, width: root.resizeStartW, height: root.resizeStartH },
      edge, p.x - root.resizeAnchorX, p.y - root.resizeAnchorY,
      { width: root.areaW, height: root.areaH });
  }

  function finishResize(): void {
    if (root.resizeEdge === "") {
      return;
    }
    root.resizeEdge = "";
    const size = root.dragSize;
    root.dragSize = null;
    WidgetEditor.dragging = false;
    if (size === null) {
      return;
    }
    Config.setKeys([
      { path: ["widgets", "layout", root.cardId, "width"], value: size.width },
      { path: ["widgets", "layout", root.cardId, "height"], value: size.height }
    ]);
  }

  // The grab can be revoked without a release (edit mode ends mid-drag):
  // drop the draft without writing.
  function cancelResize(): void {
    if (root.resizeEdge === "") {
      return;
    }
    root.resizeEdge = "";
    root.dragSize = null;
    WidgetEditor.dragging = false;
  }

  // Usable area of any output: global geometry plus usable size, so
  // drops and key moves clamp against the target output.
  function areaFor(outputName: string): var {
    return FrameLogic.usableAreaFor(Quickshell.screens, outputName, {
      style: Config.frameStyle,
      layout: Config.barLayout,
      singleEdge: FrameLogic.EDGES.indexOf(Quickshell.env("NOIR_SHELL_BAR_EDGE")) !== -1
        ? Quickshell.env("NOIR_SHELL_BAR_EDGE")
        : "bottom",
      barHeight: Config.barHeight,
      barHeightExplicit: Config.barHeightExplicit,
      frameBorder: Config.frameBorder,
      frameRadius: Config.frameRadius
    });
  }

  Component.onCompleted: root.reportSize()

  // Visuals hide instantly when the card is rendered as a cross-monitor
  // drag ghost on another output, while root stays visible for the grab.
  Item {
    anchors.fill: parent
    visible: !root.ghostedOut

    // Stronger drop shadow while dragging a card (Paper: 0 20px 44px rgb(0 0 0 / 60%)).
    Rectangle {
      id: dragShadowSource

      anchors.fill: parent
      visible: false
      radius: Ui.Tokens.radiusCard
      color: Theme.elevated
    }

    MultiEffect {
      anchors.fill: parent
      source: dragShadowSource
      visible: root.editVisuals && root.isDragging
      autoPaddingEnabled: true
      shadowEnabled: true
      shadowColor: "black"
      shadowOpacity: 0.6
      shadowBlur: 1.0
      shadowVerticalOffset: 20
    }

    Loader {
      id: contentLoader

      anchors.fill: parent
      sourceComponent: root.content
    }

    // Edit outline: dotted gray at rest, dashed amber while dragging,
    // solid amber on keyboard focus. Concentric 19 px radius (16 + 3).
    Shape {
      id: outlineShape

      anchors.fill: parent
      anchors.margins: -3
      visible: root.editVisuals && (!root.isFocused || root.isDragging)
      z: 1

      ShapePath {
        readonly property real r: 18
        readonly property real w: outlineShape.width
        readonly property real h: outlineShape.height

        strokeColor: root.isDragging ? Theme.primary : Theme.outline
        strokeWidth: 2
        strokeStyle: ShapePath.DashLine
        dashPattern: root.isDragging ? [5, 4] : [1, 3]
        fillColor: "transparent"
        startX: 1 + r
        startY: 1

        PathLine { x: outlineShape.width - 1 - 18; y: 1 }
        PathArc { x: outlineShape.width - 1; y: 1 + 18; radiusX: 18; radiusY: 18 }
        PathLine { x: outlineShape.width - 1; y: outlineShape.height - 1 - 18 }
        PathArc { x: outlineShape.width - 1 - 18; y: outlineShape.height - 1; radiusX: 18; radiusY: 18 }
        PathLine { x: 1 + 18; y: outlineShape.height - 1 }
        PathArc { x: 1; y: outlineShape.height - 1 - 18; radiusX: 18; radiusY: 18 }
        PathLine { x: 1; y: 1 + 18 }
        PathArc { x: 1 + 18; y: 1; radiusX: 18; radiusY: 18 }
      }
    }

    Rectangle {
      anchors.fill: parent
      anchors.margins: -3
      visible: root.editVisuals && root.isFocused && !root.isDragging
      z: 1
      radius: 19
      color: "transparent"
      border.width: 2
      border.color: Theme.primary
    }

    // Six-dot grip tab straddling the top-left border; turns amber while dragging.
    Rectangle {
      visible: root.editVisuals
      x: 16
      y: -11
      width: 32
      height: 16
      radius: 8
      z: 2
      color: root.isDragging ? Theme.primary : Theme.elevated

      Grid {
        anchors.centerIn: parent
        columns: 3
        rows: 2
        rowSpacing: 3
        columnSpacing: 3

        Repeater {
          model: 6

          Rectangle {
            width: 4
            height: 4
            radius: 2
            color: root.isDragging ? Theme.onPrimary : Theme.mutedForeground
          }
        }
      }
    }
  }

  MouseArea {
    id: dragArea

    anchors.fill: parent
    visible: root.editMode
    enabled: root.editMode
    hoverEnabled: true
    z: 2
    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

    property real grabDX: 0
    property real grabDY: 0

    // A drag flushes pending key moves first so the saved layout
    // never goes back to a position the user already left.
    onPressed: mouse => {
      WidgetEditor.flushKeys();
      WidgetEditor.dragging = true;
      WidgetEditor.focusedCard = { screen: root.screenName, id: root.cardId };
      grabDX = mouse.x;
      grabDY = mouse.y;
    }
    onPositionChanged: mouse => {
      if (!pressed) {
        return;
      }
      parent.dragPos = WidgetsLogic.dragCard(
        { x: 0, y: 0, width: root.width, height: root.height },
        grabDX, grabDY,
        parent.x + mouse.x, parent.y + mouse.y,
        root.areaW, root.areaH);
      const gx = root.screenX + root.insetLeft + parent.x + mouse.x;
      const gy = root.screenY + root.insetTop + parent.y + mouse.y;
      const target = WidgetsLogic.screenAt(gx, gy, Quickshell.screens);
      const targetName = (target !== null && target.name !== root.screenName) ? target.name : "";
      WidgetEditor.dropTargetName = targetName;
      if (targetName !== "") {
        const area = root.areaFor(targetName);
        if (area !== null) {
          const pos = WidgetsLogic.dropPlacement(
            gx, gy, grabDX, grabDY,
            { x: area.x, y: area.y, width: area.width, height: area.height },
            area.insets, root.width, root.height);
          WidgetEditor.dragGhost = {
            cardId: root.cardId,
            sourceScreen: root.screenName,
            targetScreen: targetName,
            x: pos.x,
            y: pos.y,
            width: root.width,
            height: root.height
          };
          return;
        }
      }
      WidgetEditor.dragGhost = null;
    }
    onReleased: mouse => {
      WidgetEditor.dragging = false;
      WidgetEditor.dropTargetName = "";
      WidgetEditor.dragGhost = null;
      if (parent.dragPos === null) {
        return;
      }
      const gx = root.screenX + root.insetLeft + parent.x + mouse.x;
      const gy = root.screenY + root.insetTop + parent.y + mouse.y;
      const target = WidgetsLogic.screenAt(gx, gy, Quickshell.screens);
      const targetName = target !== null ? target.name : root.screenName;
      const area = root.areaFor(targetName);
      if (area === null) {
        parent.dragPos = null;
        return;
      }
      const pos = WidgetsLogic.dropPlacement(
        gx, gy, grabDX, grabDY,
        { x: area.x, y: area.y, width: area.width, height: area.height },
        area.insets, root.width, root.height);
      const changed = targetName !== root.screenName || pos.x !== root.savedX || pos.y !== root.savedY;
      if (!changed) {
        parent.dragPos = null;
        return;
      }
      parent.dragPos = targetName === root.screenName ? pos : null;
      Config.setKeys([
        { path: ["widgets", "layout", root.cardId, "monitor"], value: targetName },
        { path: ["widgets", "layout", root.cardId, "x"], value: pos.x },
        { path: ["widgets", "layout", root.cardId, "y"], value: pos.y }
      ]);
      if (targetName !== root.screenName) {
        WidgetEditor.focusedCard = { screen: targetName, id: root.cardId };
      }
    }
  }

  // Resize handles inside the card edge: the right band, the bottom
  // band and the bottom-right corner. They sit above the move surface
  // and show the matching resize cursor on hover.
  MouseArea {
    id: rightHandle

    x: root.width - 10
    y: 0
    width: 10
    height: root.height
    visible: root.editVisuals && !root.ghostedOut
    enabled: root.editVisuals && !root.ghostedOut
    hoverEnabled: true
    z: 4
    cursorShape: Qt.SizeHorCursor

    onPressed: mouse => root.beginResize(rightHandle, "right", mouse.x, mouse.y)
    onPositionChanged: mouse => {
      if (pressed) {
        root.updateResize(rightHandle, "right", mouse.x, mouse.y);
      }
    }
    onReleased: root.finishResize()
    onCanceled: root.cancelResize()
  }

  MouseArea {
    id: bottomHandle

    x: 0
    y: root.height - 10
    width: root.width
    height: 10
    visible: root.editVisuals && !root.ghostedOut
    enabled: root.editVisuals && !root.ghostedOut
    hoverEnabled: true
    z: 4
    cursorShape: Qt.SizeVerCursor

    onPressed: mouse => root.beginResize(bottomHandle, "bottom", mouse.x, mouse.y)
    onPositionChanged: mouse => {
      if (pressed) {
        root.updateResize(bottomHandle, "bottom", mouse.x, mouse.y);
      }
    }
    onReleased: root.finishResize()
    onCanceled: root.cancelResize()
  }

  MouseArea {
    id: cornerHandle

    x: root.width - 16
    y: root.height - 16
    width: 16
    height: 16
    visible: root.editVisuals && !root.ghostedOut
    enabled: root.editVisuals && !root.ghostedOut
    hoverEnabled: true
    z: 5
    cursorShape: Qt.SizeFDiagCursor

    onPressed: mouse => root.beginResize(cornerHandle, "corner", mouse.x, mouse.y)
    onPositionChanged: mouse => {
      if (pressed) {
        root.updateResize(cornerHandle, "corner", mouse.x, mouse.y);
      }
    }
    onReleased: root.finishResize()
    onCanceled: root.cancelResize()
  }

  // Close button straddling the top-right corner; removes the widget
  // from the desktop (it comes back from Settings -> Widgets).
  Controls.AbstractButton {
    id: closeButton

    visible: root.editVisuals && !root.ghostedOut
    enabled: root.editVisuals && !root.ghostedOut
    x: root.width - 14
    y: -14
    width: 22
    height: 22
    z: 3
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Remove %1 widget").arg(root.cardId)

    HoverHandler {
      cursorShape: Qt.PointingHandCursor
    }

    background: Rectangle {
      radius: 11
      color: closeButton.hovered ? root.selectionColor : Theme.elevated
      border.width: closeButton.visualFocus ? 2 : 1
      border.color: closeButton.visualFocus ? Theme.primary : (closeButton.hovered ? Theme.outline : Theme.border)
    }

    contentItem: Item {
      Ui.Icon {
        anchors.centerIn: parent
        width: 12
        height: 12
        name: "x"
        tint: Theme.foreground
      }
    }

    onClicked: WidgetEditor.removeCard(root.cardId)
  }
}
