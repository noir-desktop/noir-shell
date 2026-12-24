import QtQuick
import QtQuick.Controls as Controls
import "ui" as Ui

// One draggable item chip for the board. The Ui.Button carries the icon
// and label, the focus ring and the keyboard handling; a DragHandler drives
// the drag while a ghost chip drawn by the board follows the pointer.
Item {
  id: root

  property string itemId: ""
  property string edge: ""
  property string group: ""
  property int index: 0
  property bool iconOnly: true
  property bool dimmed: false
  property bool inTray: false
  property string iconName: ""
  property string label: ""
  property bool dragging: dragHandler.active
  property bool cancelled: false

  signal dragStarted
  signal dragMoved(real dx, real dy)
  signal dragEnded
  signal stepRequested(string direction)
  signal deleteRequested
  signal activateRequested

  // The drag handler moves the real button. Wherever the drop lands, the
  // button goes back to its slot; the layout decides where the chip lives.
  onDragEnded: Qt.callLater(root.snapBack)

  function snapBack(): void {
    button.x = 0;
    button.y = 0;
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  opacity: root.dragging ? 0 : (root.dimmed ? 0.45 : 1)

  // The icon alone mirrors the real bar; the name shows on hover.
  HoverHandler {
    id: hover
  }

  Controls.ToolTip.text: root.label
  Controls.ToolTip.delay: 400
  Controls.ToolTip.visible: hover.hovered && !root.dragging && root.label !== ""

  Ui.Button {
    id: button

    objectName: "chipbtn-" + root.itemId
    variant: "default"
    iconName: root.iconName
    label: root.iconOnly ? "" : root.label
    Accessible.name: root.label

    Keys.onPressed: event => {
      const alt = (event.modifiers & Qt.AltModifier) !== 0;
      if (alt && event.key === Qt.Key_Left) {
        root.stepRequested("left");
        event.accepted = true;
      } else if (alt && event.key === Qt.Key_Right) {
        root.stepRequested("right");
        event.accepted = true;
      } else if (alt && event.key === Qt.Key_Up) {
        root.stepRequested("up");
        event.accepted = true;
      } else if (alt && event.key === Qt.Key_Down) {
        root.stepRequested("down");
        event.accepted = true;
      } else if (event.key === Qt.Key_Delete) {
        root.deleteRequested();
        event.accepted = true;
      } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && root.inTray) {
        root.activateRequested();
        event.accepted = true;
      } else if (event.key === Qt.Key_Escape && root.dragging) {
        root.cancelled = true;
        event.accepted = true;
      }
    }

    DragHandler {
      id: dragHandler

      acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.TouchScreen
      onActiveChanged: {
        if (active) {
          root.cancelled = false;
          root.dragStarted();
        } else {
          root.dragEnded();
        }
      }
      onActiveTranslationChanged: root.dragMoved(activeTranslation.x, activeTranslation.y)
    }

    Drag.active: dragHandler.active
    Drag.source: root
    Drag.keys: ["bar-board-item"]
    Drag.mimeData: { "text/plain": root.itemId }
  }
}
