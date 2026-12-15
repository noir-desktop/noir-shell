import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Wayland._Screencopy
import "lib/screenshot.js" as Shot

// Frozen-screen region selector, one instance per output. The ScreencopyView
// holds a single frozen frame (live: false) so open noir-shell popups stay
// visible while dragging. A >= 4x4 px release grabs the frame to a temp PNG
// and opens the editor; anything smaller or Esc cancels.
PanelWindow {
  id: root

  required property var modelData

  property real startX: 0
  property real startY: 0
  property real curX: 0
  property real curY: 0
  property bool dragging: false

  readonly property var dragRect: Shot.normalizeRect(startX, startY, curX, curY)
  readonly property bool validRect: dragRect.width >= 4 && dragRect.height >= 4

  screen: modelData
  visible: Screenshot.overlayOpen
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
      Qt.callLater(() => view.captureFrame());
    }
  }

  function reset(): void {
    dragging = false;
    startX = 0;
    startY = 0;
    curX = 0;
    curY = 0;
  }

  function cancel(): void {
    reset();
    Screenshot.cancelOverlay();
  }

  function grabSelection(): void {
    if (!view.hasContent) {
      console.warn("noir-shell: screenshot failed (no frozen frame)");
      cancel();
      return;
    }
    const rect = dragRect;
    const path = Screenshot.tmpPath();
    const viewW = view.width;
    const viewH = view.height;
    view.grabToImage(function(result) {
      if (!Screenshot.overlayOpen) {
        return;
      }
      if (!result || !result.saveToFile(path)) {
        console.warn("noir-shell: screenshot failed (grab)");
        cancel();
        return;
      }
      reset();
      Screenshot.openEditor(path, rect, viewW, viewH);
    });
  }

  ScreencopyView {
    id: view

    anchors.fill: parent
    live: false
    paintCursor: false
    captureSource: modelData
  }

  Rectangle {
    anchors.fill: parent
    color: Qt.alpha(Theme.background, 0.45)
  }

  Rectangle {
    visible: root.dragging
    x: root.dragRect.x
    y: root.dragRect.y
    width: root.dragRect.width
    height: root.dragRect.height
    color: "transparent"
    border.color: Theme.primary
    border.width: 2
  }

  Rectangle {
    visible: root.dragging
    x: Math.max(0, root.dragRect.x)
    y: Math.max(0, root.dragRect.y - 30)
    width: badgeText.implicitWidth + 16
    height: 24
    radius: 6
    color: Theme.primary

    Text {
      id: badgeText

      anchors.centerIn: parent
      text: root.dragRect.width + "x" + root.dragRect.height
      color: Theme.background
      font.pixelSize: 12
      font.bold: true
    }
  }

  Rectangle {
    visible: !root.dragging
    anchors.centerIn: parent
    width: hintText.implicitWidth + 32
    height: 36
    radius: 8
    color: Qt.alpha(Theme.background, 0.85)
    border.color: Theme.border
    border.width: 1

    Text {
      id: hintText

      anchors.centerIn: parent
      text: "Drag to select a region  •  Esc to cancel"
      color: Theme.foreground
      font.pixelSize: 13
    }
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.CrossCursor
    acceptedButtons: Qt.LeftButton

    onPressed: (mouse) => {
      root.startX = mouse.x;
      root.startY = mouse.y;
      root.curX = mouse.x;
      root.curY = mouse.y;
      root.dragging = true;
    }
    onPositionChanged: (mouse) => {
      if (root.dragging) {
        root.curX = mouse.x;
        root.curY = mouse.y;
      }
    }
    onReleased: {
      if (!root.dragging) {
        return;
      }
      root.dragging = false;
      if (root.validRect) {
        root.grabSelection();
      } else {
        root.cancel();
      }
    }
  }

  Shortcut {
    sequence: "Escape"
    enabled: root.visible
    onActivated: root.cancel()
  }
}
