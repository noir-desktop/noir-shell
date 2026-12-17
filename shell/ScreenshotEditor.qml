import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "lib/screenshot.js" as Shot

// Annotation editor for a captured region. Shows the cropped region on a
// centered card with a Terminal Noir toolbar (Rectangle, Arrow, Text, four
// color swatches, Undo, Save, Copy, Cancel). Export flattens at full captured
// pixel size: the preview box grows to the crop size for one grab, then the
// window closes.
PanelWindow {
  id: root

  property string tool: "rect"
  property string paintColor: ""
  property var annotations: []
  property bool dragging: false
  property real dragX1: 0
  property real dragY1: 0
  property real dragX2: 0
  property real dragY2: 0
  property bool editingText: false
  property real pendingX: 0
  property real pendingY: 0
  property bool exporting: false
  property bool exportSave: false
  readonly property real imgW: previewImage.status === Image.Ready ? previewImage.implicitWidth : 0
  readonly property real imgH: previewImage.status === Image.Ready ? previewImage.implicitHeight : 0

  // Crop rectangle in view pixels scaled to saved-image pixels.
  readonly property real grabScale: Screenshot.editorViewW > 0 && imgW > 0 ? imgW / Screenshot.editorViewW : 1
  readonly property real cropX: Screenshot.editorRect ? Screenshot.editorRect.x * grabScale : 0
  readonly property real cropY: Screenshot.editorRect ? Screenshot.editorRect.y * grabScale : 0
  readonly property real cropW: Screenshot.editorRect ? Math.max(1, Screenshot.editorRect.width * grabScale) : 1
  readonly property real cropH: Screenshot.editorRect ? Math.max(1, Screenshot.editorRect.height * grabScale) : 1

  readonly property real maxBoxW: (screen ? screen.width : 800) * 0.85
  readonly property real maxBoxH: (screen ? screen.height : 800) * 0.85 - 160
  readonly property real fitW: Math.min(cropW, maxBoxW)
  readonly property real fitH: fitW * cropH / cropW
  readonly property real boxW: exporting ? cropW : (fitH > maxBoxH ? maxBoxH * cropW / cropH : fitW)
  readonly property real boxH: exporting ? cropH : (fitH > maxBoxH ? maxBoxH : fitH)
  readonly property real previewScale: boxW / cropW

  visible: Screenshot.editorOpen
  color: "transparent"
  anchors {
    left: true
    right: true
    top: true
    bottom: true
  }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "noir-shell-screenshot"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

  onVisibleChanged: {
    if (visible) {
      reset();
    }
  }

  function reset(): void {
    tool = "rect";
    paintColor = Theme.primary.toString();
    annotations = [];
    dragging = false;
    editingText = false;
    exporting = false;
    exportSave = false;
  }

  function toCropX(px: real): real {
    return px / previewScale;
  }

  function toCropY(py: real): real {
    return py / previewScale;
  }

  function commitDrag(): void {
    const w = Math.abs(dragX2 - dragX1) / previewScale;
    const h = Math.abs(dragY2 - dragY1) / previewScale;
    if (Math.max(w, h) < 2) {
      return;
    }
    if (tool === "arrow") {
      annotations = annotations.concat([{
        kind: "arrow",
        x1: toCropX(dragX1),
        y1: toCropY(dragY1),
        x2: toCropX(dragX2),
        y2: toCropY(dragY2),
        color: paintColor
      }]);
      return;
    }
    annotations = annotations.concat([{
      kind: tool,
      x: toCropX(Math.min(dragX1, dragX2)),
      y: toCropY(Math.min(dragY1, dragY2)),
      width: w,
      height: h,
      color: paintColor
    }]);
  }

  function commitText(text: string): void {
    editingText = false;
    if (text !== "") {
      annotations = annotations.concat([{
        kind: "text", x: pendingX, y: pendingY, text: text, color: paintColor
      }]);
    }
    canvas.requestPaint();
  }

  function undo(): void {
    annotations = Shot.undoAnnotation(annotations);
    canvas.requestPaint();
  }

  function doExport(saveExplicit: bool): void {
    if (exporting || previewImage.status !== Image.Ready) {
      return;
    }
    if (editingText) {
      commitText(textInput.text);
    }
    dragging = false;
    exporting = true;
    exportSave = saveExplicit;
    canvas.requestPaint();
    repaintTimer.restart();
  }

  function grabExport(): void {
    const path = Screenshot.tmpPath();
    previewBox.grabToImage(function(result) {
      exporting = false;
      if (!result || !result.saveToFile(path)) {
        console.warn("noir-shell: screenshot failed (export)");
        Screenshot.cancelEditor();
        return;
      }
      Screenshot.deliverExport(path, exportSave);
    });
  }

  function cancel(): void {
    if (editingText) {
      editingText = false;
      return;
    }
    Screenshot.cancelEditor();
  }

  Timer {
    id: repaintTimer

    interval: 80
    onTriggered: {
      canvas.requestPaint();
      grabTimer.restart();
    }
  }

  Timer {
    id: grabTimer

    interval: 120
    onTriggered: root.grabExport()
  }

  Rectangle {
    anchors.fill: parent
    color: Qt.alpha(Theme.background, 0.6)
  }

  Rectangle {
    id: card

    anchors.centerIn: parent
    width: Math.max(previewBox.width, toolbar.implicitWidth) + 32
    height: previewBox.height + toolbar.height + 48
    radius: 12
    color: Theme.neutral
    border.color: Theme.border
    border.width: 1
  }

  Item {
    id: previewBox

    anchors.horizontalCenter: card.horizontalCenter
    anchors.top: card.top
    anchors.topMargin: 16
    width: root.boxW
    height: root.boxH

    Item {
      id: clipper

      anchors.fill: parent
      clip: true

      Image {
        id: previewImage

        x: -root.cropX * root.previewScale
        y: -root.cropY * root.previewScale
        width: root.imgW * root.previewScale
        height: root.imgH * root.previewScale
        source: Screenshot.editorPath !== "" ? "file://" + Screenshot.editorPath : ""
        cache: false
        smooth: true
        onStatusChanged: {
          if (status === Image.Ready) {
            canvas.requestPaint();
          }
        }
      }
    }

    Canvas {
      id: canvas

      anchors.fill: parent
      onPaint: paintAnnotations(getContext("2d"))

      function paintAnnotations(ctx) {
        const s = root.previewScale;
        ctx.clearRect(0, 0, width, height);
        ctx.lineWidth = 2.5 * s;
        ctx.lineCap = "round";
        for (let i = 0; i < root.annotations.length; i++) {
          drawOne(ctx, root.annotations[i], s);
        }
        if (root.dragging && root.tool === "arrow") {
          drawOne(ctx, {
            kind: "arrow",
            x1: root.toCropX(root.dragX1),
            y1: root.toCropY(root.dragY1),
            x2: root.toCropX(root.dragX2),
            y2: root.toCropY(root.dragY2),
            color: root.paintColor
          }, s);
        } else if (root.dragging && root.tool === "rect") {
          drawOne(ctx, {
            kind: "rect",
            x: root.toCropX(Math.min(root.dragX1, root.dragX2)),
            y: root.toCropY(Math.min(root.dragY1, root.dragY2)),
            width: Math.abs(root.dragX2 - root.dragX1) / s,
            height: Math.abs(root.dragY2 - root.dragY1) / s,
            color: root.paintColor
          }, s);
        }
      }

      function drawOne(ctx, ann, s) {
        ctx.strokeStyle = ann.color;
        ctx.fillStyle = ann.color;
        if (ann.kind === "text") {
          ctx.font = "bold " + (16 * s) + "px sans-serif";
          ctx.fillText(ann.text, ann.x * s, (ann.y + 16) * s);
          return;
        }
        if (ann.kind === "rect") {
          ctx.strokeRect(ann.x * s, ann.y * s, ann.width * s, ann.height * s);
          return;
        }
        const x = ann.x1 * s;
        const y = ann.y1 * s;
        const x2 = ann.x2 * s;
        const y2 = ann.y2 * s;
        ctx.beginPath();
        ctx.moveTo(x, y);
        ctx.lineTo(x2, y2);
        ctx.stroke();
        const angle = Math.atan2(y2 - y, x2 - x);
        const head = 12 * s;
        const spread = 0.42;
        ctx.beginPath();
        ctx.moveTo(x2, y2);
        ctx.lineTo(x2 - head * Math.cos(angle - spread), y2 - head * Math.sin(angle - spread));
        ctx.moveTo(x2, y2);
        ctx.lineTo(x2 - head * Math.cos(angle + spread), y2 - head * Math.sin(angle + spread));
        ctx.stroke();
      }
    }

    TextInput {
      id: textInput

      visible: root.editingText
      x: root.pendingX * root.previewScale
      y: root.pendingY * root.previewScale
      width: Math.max(120, root.boxW - x)
      color: root.paintColor
      font.pixelSize: Math.max(8, 16 * root.previewScale)
      font.bold: true
      focus: root.editingText
      onAccepted: root.commitText(text)

      Keys.onEscapePressed: root.cancel()
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: root.tool === "text" ? Qt.IBeamCursor : Qt.CrossCursor
      acceptedButtons: Qt.LeftButton

      onPressed: (mouse) => {
        if (root.editingText || root.exporting) {
          return;
        }
        if (root.tool === "text") {
          root.pendingX = root.toCropX(mouse.x);
          root.pendingY = root.toCropY(mouse.y);
          textInput.text = "";
          root.editingText = true;
          textInput.forceActiveFocus();
          return;
        }
        root.dragX1 = mouse.x;
        root.dragY1 = mouse.y;
        root.dragX2 = mouse.x;
        root.dragY2 = mouse.y;
        root.dragging = true;
      }
      onPositionChanged: (mouse) => {
        if (root.dragging) {
          root.dragX2 = mouse.x;
          root.dragY2 = mouse.y;
          canvas.requestPaint();
        }
      }
      onReleased: {
        if (!root.dragging) {
          return;
        }
        root.dragging = false;
        root.commitDrag();
        canvas.requestPaint();
      }
    }
  }

  Row {
    id: toolbar

    anchors.horizontalCenter: card.horizontalCenter
    anchors.bottom: card.bottom
    anchors.bottomMargin: 12
    spacing: 8

    EditorToolButton {
      label: "Rect"
      active: root.tool === "rect"
      onChose: { root.tool = "rect"; root.editingText = false; }
    }
    EditorToolButton {
      label: "Arrow"
      active: root.tool === "arrow"
      onChose: { root.tool = "arrow"; root.editingText = false; }
    }
    EditorToolButton {
      label: "Text"
      active: root.tool === "text"
      onChose: root.tool = "text"
    }
    EditorSwatch {
      swatchColor: Theme.primary.toString()
      active: root.paintColor === Theme.primary.toString()
      onChose: root.paintColor = Theme.primary.toString()
    }
    EditorSwatch {
      swatchColor: Theme.destructive.toString()
      active: root.paintColor === Theme.destructive.toString()
      onChose: root.paintColor = Theme.destructive.toString()
    }
    EditorSwatch {
      swatchColor: Theme.success.toString()
      active: root.paintColor === Theme.success.toString()
      onChose: root.paintColor = Theme.success.toString()
    }
    EditorSwatch {
      swatchColor: Theme.foreground.toString()
      active: root.paintColor === Theme.foreground.toString()
      onChose: root.paintColor = Theme.foreground.toString()
    }
    EditorToolButton {
      label: "Undo"
      onChose: root.undo()
    }
    EditorToolButton {
      label: "Save"
      onChose: root.doExport(true)
    }
    EditorToolButton {
      label: "Copy"
      primary: true
      onChose: root.doExport(false)
    }
    EditorToolButton {
      label: "Cancel"
      onChose: root.cancel()
    }
  }

  component EditorToolButton: Rectangle {
    id: button

    signal chose()

    property string label: ""
    property bool active: false
    property bool primary: false

    width: buttonLabel.implicitWidth + 20
    height: 32
    radius: 8
    color: primary ? Theme.primary : (active ? Theme.elevated : "transparent")
    border.color: activeFocus ? Theme.primary : (primary ? Theme.primary : Theme.border)
    border.width: 1
    activeFocusOnTab: true

    Accessible.name: label
    Accessible.role: Accessible.Button

    Text {
      id: buttonLabel

      anchors.centerIn: parent
      text: button.label
      color: button.primary ? Theme.background : (button.active ? Theme.primary : Theme.foreground)
      font.pixelSize: 13
      font.bold: button.primary || button.active
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: button.chose()
    }

    Keys.onReturnPressed: button.chose()
    Keys.onSpacePressed: button.chose()
  }

  component EditorSwatch: Rectangle {
    id: swatch

    signal chose()

    property string swatchColor: "transparent"
    property bool active: false

    width: 32
    height: 32
    radius: 16
    color: swatchColor
    border.color: active || activeFocus ? Theme.foreground : Theme.border
    border.width: active || activeFocus ? 2 : 1
    activeFocusOnTab: true

    Accessible.name: "Color " + swatchColor
    Accessible.role: Accessible.Button

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: swatch.chose()
    }

    Keys.onReturnPressed: swatch.chose()
    Keys.onSpacePressed: swatch.chose()
  }

  Shortcut {
    sequence: "Escape"
    enabled: root.visible && !root.editingText
    onActivated: root.cancel()
  }
  Shortcut {
    sequences: ["Enter", "Return", "Ctrl+C"]
    enabled: root.visible && !root.editingText
    onActivated: root.doExport(false)
  }
  Shortcut {
    sequence: "Ctrl+Z"
    enabled: root.visible && !root.editingText
    onActivated: root.undo()
  }
  Shortcut {
    sequence: "Ctrl+S"
    enabled: root.visible
    onActivated: root.doExport(true)
  }
}
