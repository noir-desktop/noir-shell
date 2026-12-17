import QtQuick
import Quickshell
import Quickshell.Wayland
import "lib/displays.js" as DisplaysLogic

// Floating display-arrangement editor. A centered card covers about 80% of
// the output it was opened from and shows one proportional rectangle per
// display at its drafted position.
PanelWindow {
  id: root

  readonly property var targetScreen: Displays.editorScreen()
  readonly property var bounds: DisplaysLogic.layoutBounds(Displays.draft)
  readonly property real canvasScale: DisplaysLogic.fitScale(bounds, canvas.width, canvas.height)
  readonly property real originX: bounds ? (canvas.width - bounds.width * canvasScale) / 2 : 0
  readonly property real originY: bounds ? (canvas.height - bounds.height * canvasScale) / 2 : 0

  screen: targetScreen
  visible: Displays.editorOpen && targetScreen !== null
  color: "transparent"
  anchors {
    left: true
    right: true
    top: true
    bottom: true
  }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "noir-shell-displays"
  WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

  property string dragName: ""
  property real dragDX: 0
  property real dragDY: 0
  property real dragScale: 0
  property real dragStartLX: 0
  property real dragStartLY: 0
  property real dragGrabCX: 0
  property real dragGrabCY: 0

  readonly property string validationText: {
    if (Displays.draft.length === 0) {
      return "";
    }
    if (Displays.validation.ok) {
      return qsTr("Layout is valid. Applying comes next.");
    }
    if (Displays.validation.reason === "overlap") {
      return qsTr("Displays overlap. Move them apart; nearby edges snap together.");
    }
    return qsTr("Displays are disconnected. Touch their edges together.");
  }

  function close(): void {
    dragName = "";
    dragDX = 0;
    dragDY = 0;
    Displays.closeEditor();
  }

  // Dragging only shifts a canvas offset; the draft updates once on
  // release, so the Repeater never rebuilds mid-gesture.
  function beginDrag(name: string, layoutX: real, layoutY: real, grabCanvasX: real, grabCanvasY: real): void {
    dragName = name;
    dragDX = 0;
    dragDY = 0;
    dragScale = root.canvasScale;
    dragStartLX = layoutX;
    dragStartLY = layoutY;
    dragGrabCX = grabCanvasX;
    dragGrabCY = grabCanvasY;
  }

  function updateDrag(canvasX: real, canvasY: real): void {
    if (dragName === "") {
      return;
    }
    dragDX = canvasX - dragGrabCX;
    dragDY = canvasY - dragGrabCY;
  }

  function commitDrag(): void {
    if (dragName === "" || !(dragScale > 0)) {
      dragName = "";
      dragDX = 0;
      dragDY = 0;
      return;
    }
    Displays.setDraftPos(dragName,
      dragStartLX + dragDX / dragScale,
      dragStartLY + dragDY / dragScale);
    dragName = "";
    dragDX = 0;
    dragDY = 0;
    Qt.callLater(refocusSelected);
  }

  function refocusSelected(): void {
    if (Displays.selectedName === "") {
      return;
    }
    for (let i = 0; i < canvasRepeater.count; i++) {
      const item = canvasRepeater.itemAt(i);
      if (item && item.modelData && item.modelData.name === Displays.selectedName) {
        item.forceActiveFocus();
        return;
      }
    }
  }

  function moveStep(event): real {
    return (event.modifiers & Qt.ShiftModifier) ? 100 : 10;
  }

  Rectangle {
    anchors.fill: parent
    color: Qt.alpha(Theme.background, 0.6)

    MouseArea {
      anchors.fill: parent
      enabled: !Displays.confirming
      onClicked: root.close()
    }
  }

  Rectangle {
    id: card

    anchors.centerIn: parent
    width: (root.targetScreen ? root.targetScreen.width : 800) * 0.8
    height: (root.targetScreen ? root.targetScreen.height : 600) * 0.8
    radius: 12
    color: Theme.neutral
    border.color: Theme.border
    border.width: 1

    Accessible.role: Accessible.Dialog
    Accessible.name: qsTr("Arrange displays")

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }

    Column {
      anchors.fill: parent
      anchors.margins: 16
      spacing: 12

      Row {
        width: parent.width
        height: 32
        spacing: 8

        Text {
          width: parent.width - applyButton.width - resetButton.width - closeButton.width - 24
          height: parent.height
          verticalAlignment: Text.AlignVCenter
          text: qsTr("Arrange displays")
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 16
          font.bold: true
          textFormat: Text.PlainText
        }

        Rectangle {
          id: applyButton

          width: 72
          height: 32
          radius: 8
          color: Theme.primary
          opacity: Displays.canApply ? 1 : 0.4
          activeFocusOnTab: Displays.canApply

          Accessible.role: Accessible.Button
          Accessible.name: qsTr("Apply")

          Text {
            anchors.centerIn: parent
            text: Displays.applying ? qsTr("Applying") : qsTr("Apply")
            color: Theme.background
            font.pixelSize: 13
            font.bold: true
          }

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: Displays.canApply
            onClicked: Displays.applyLayout()
          }

          Keys.onReturnPressed: { if (Displays.canApply) { Displays.applyLayout(); } }
          Keys.onSpacePressed: { if (Displays.canApply) { Displays.applyLayout(); } }
        }

        Rectangle {
          id: resetButton

          width: 72
          height: 32
          radius: 8
          color: "transparent"
          border.color: Theme.border
          border.width: 1
          activeFocusOnTab: !Displays.confirming && !Displays.applying

          Accessible.role: Accessible.Button
          Accessible.name: qsTr("Reset")

          Text {
            anchors.centerIn: parent
            text: qsTr("Reset")
            color: Theme.foreground
            font.pixelSize: 13
          }

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: !Displays.confirming && !Displays.applying
            onClicked: Displays.resetDraft()
          }

          Keys.onReturnPressed: Displays.resetDraft()
          Keys.onSpacePressed: Displays.resetDraft()
        }

        Rectangle {
          id: closeButton

          width: 64
          height: 32
          radius: 8
          color: closeArea.containsMouse ? Theme.elevated : "transparent"
          border.color: Theme.border
          border.width: 1
          activeFocusOnTab: true

          Accessible.role: Accessible.Button
          Accessible.name: qsTr("Close")

          Text {
            anchors.centerIn: parent
            text: qsTr("Close")
            color: Theme.foreground
            font.pixelSize: 13
          }

          MouseArea {
            id: closeArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.close()
          }

          Keys.onReturnPressed: root.close()
          Keys.onSpacePressed: root.close()
        }
      }

      Item {
        id: canvas

        width: parent.width
        height: parent.height - 32 - hintText.height - 24

        Repeater {
          id: canvasRepeater

          model: Displays.draft

          Rectangle {
            id: displayRect

            required property var modelData

            readonly property var rect: DisplaysLogic.entryRect(
              modelData, root.bounds, root.canvasScale, root.originX, root.originY)
            readonly property bool isSelected: Displays.selectedName === modelData.name
            readonly property bool isDragged: root.dragName === modelData.name && root.dragName !== ""

            x: rect.x + (isDragged ? root.dragDX : 0)
            y: rect.y + (isDragged ? root.dragDY : 0)
            width: rect.width
            height: rect.height
            radius: 6
            color: isSelected ? Qt.alpha(Theme.primary, 0.25) : Theme.elevated
            border.color: activeFocus ? Theme.foreground : (isSelected ? Theme.primary : Theme.border)
            border.width: isSelected ? 2 : 1
            activeFocusOnTab: true

            Accessible.role: Accessible.Button
            Accessible.name: modelData.name + " " + modelData.width + "x" + modelData.height
              + (isSelected ? qsTr(", selected") : "")

            onActiveFocusChanged: {
              if (activeFocus) {
                Displays.select(modelData.name);
              }
            }

            Text {
              anchors.centerIn: parent
              width: parent.width - 8
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              elide: Text.ElideRight
              maximumLineCount: 2
              text: displayRect.modelData.name + "\n" + displayRect.modelData.width + "x" + displayRect.modelData.height
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 12
              textFormat: Text.PlainText
            }

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
              acceptedButtons: Qt.LeftButton
              enabled: !Displays.confirming && !Displays.applying

              onPressed: mouse => {
                Displays.select(displayRect.modelData.name);
                displayRect.forceActiveFocus();
                root.beginDrag(displayRect.modelData.name,
                  displayRect.modelData.x, displayRect.modelData.y,
                  displayRect.x + mouse.x, displayRect.y + mouse.y);
              }
              onPositionChanged: mouse => {
                if (pressed && root.dragName === displayRect.modelData.name) {
                  root.updateDrag(displayRect.x + mouse.x, displayRect.y + mouse.y);
                }
              }
              onReleased: {
                if (root.dragName === displayRect.modelData.name) {
                  root.commitDrag();
                }
              }
            }

            Keys.onPressed: event => {
              const step = root.moveStep(event);
              if (event.key === Qt.Key_Left) {
                Displays.moveSelected(-step, 0);
                event.accepted = true;
              } else if (event.key === Qt.Key_Right) {
                Displays.moveSelected(step, 0);
                event.accepted = true;
              } else if (event.key === Qt.Key_Up) {
                Displays.moveSelected(0, -step);
                event.accepted = true;
              } else if (event.key === Qt.Key_Down) {
                Displays.moveSelected(0, step);
                event.accepted = true;
              } else {
                return;
              }
              Qt.callLater(root.refocusSelected);
            }
          }
        }

        Text {
          anchors.centerIn: parent
          visible: Displays.draft.length === 0
          text: Displays.available
            ? qsTr("No displays found")
            : qsTr("Display information is unavailable")
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 14
          textFormat: Text.PlainText
        }
      }

      Text {
        visible: Displays.applyError !== ""
        width: parent.width
        wrapMode: Text.Wrap
        text: Displays.applyError
        color: Theme.destructive
        font.family: "Inter"
        font.pixelSize: 12
        textFormat: Text.PlainText
      }

      Text {
        id: hintText

        width: parent.width
        wrapMode: Text.Wrap
        text: root.validationText !== "" ? root.validationText
          : qsTr("Drag a display or focus it and use the arrow keys (Shift for bigger steps).")
        color: Displays.validation.ok ? Theme.mutedForeground : Theme.destructive
        font.family: "Inter"
        font.pixelSize: 12
        textFormat: Text.PlainText
      }
    }
  }

  Item {
    id: confirmOverlay

    anchors.fill: parent
    visible: Displays.confirming

    onVisibleChanged: {
      if (visible) {
        keepButton.forceActiveFocus();
      }
    }

    Accessible.role: Accessible.AlertMessage
    Accessible.name: qsTr("Keep this layout? Reverting in %1 seconds.").arg(Displays.confirmLeft)

    MouseArea {
      anchors.fill: parent
    }

    Rectangle {
      id: confirmDialog

      anchors.centerIn: parent
      width: 400
      height: 224
      radius: 12
      color: Theme.neutral
      border.color: Theme.border
      border.width: 1

      Column {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 12

        Text {
          width: parent.width
          text: qsTr("Keep this layout?")
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 16
          font.bold: true
          textFormat: Text.PlainText
        }

        Text {
          width: parent.width
          wrapMode: Text.Wrap
          text: qsTr("The previous layout returns when the timer ends.")
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 13
          textFormat: Text.PlainText
        }

        Text {
          width: parent.width
          horizontalAlignment: Text.AlignHCenter
          text: qsTr("%1s").arg(Displays.confirmLeft)
          color: Theme.primary
          font.family: "Inter"
          font.pixelSize: 32
          font.bold: true
          textFormat: Text.PlainText
        }

        Rectangle {
          width: parent.width
          height: 6
          radius: 3
          color: Theme.elevated

          Rectangle {
            width: parent.width * Displays.confirmLeft / DisplaysLogic.CONFIRM_SECONDS
            height: parent.height
            radius: 3
            color: Theme.primary
          }
        }

        Row {
          width: parent.width
          spacing: 8

          Rectangle {
            id: keepButton

            width: (parent.width - 8) / 2
            height: 36
            radius: 8
            color: Theme.primary
            activeFocusOnTab: true

            Accessible.role: Accessible.Button
            Accessible.name: qsTr("Keep")

            Text {
              anchors.centerIn: parent
              text: qsTr("Keep")
              color: Theme.background
              font.pixelSize: 13
              font.bold: true
            }

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: Displays.keepLayout()
            }

            Keys.onReturnPressed: Displays.keepLayout()
            Keys.onSpacePressed: Displays.keepLayout()
          }

          Rectangle {
            id: revertButton

            width: (parent.width - 8) / 2
            height: 36
            radius: 8
            color: "transparent"
            border.color: Theme.border
            border.width: 1
            activeFocusOnTab: true

            Accessible.role: Accessible.Button
            Accessible.name: qsTr("Revert")

            Text {
              anchors.centerIn: parent
              text: qsTr("Revert")
              color: Theme.foreground
              font.pixelSize: 13
            }

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: Displays.revertLayout()
            }

            Keys.onReturnPressed: Displays.revertLayout()
            Keys.onSpacePressed: Displays.revertLayout()
          }
        }
      }
    }
  }

  Shortcut {
    sequence: "Escape"
    enabled: root.visible
    onActivated: root.close()
  }
}
