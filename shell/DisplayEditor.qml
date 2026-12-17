import QtQuick
import Quickshell
import Quickshell.Wayland
import "lib/displays.js" as DisplaysLogic
import "ui" as Ui

// Floating display-arrangement editor. A centered card covers about 80% of
// the host output's usable area and shows one proportional rectangle per
// active display at its drafted position.
PanelWindow {
  id: root

  readonly property var targetScreen: Displays.editorScreen()
  readonly property var liveHostOutput: targetScreen
    ? Displays.liveOutputForScreen(targetScreen.name)
    : null
  readonly property var cardRect: DisplaysLogic.hostCardRect(targetScreen, liveHostOutput)
  readonly property var bounds: DisplaysLogic.layoutBounds(Displays.draft)
  readonly property real canvasScale: DisplaysLogic.fitScale(bounds, canvas.width, canvas.height)
  readonly property real originX: bounds ? (canvas.width - bounds.width * canvasScale) / 2 : 0
  readonly property real originY: bounds ? (canvas.height - bounds.height * canvasScale) / 2 : 0
  readonly property bool animate: Motion.speed("panel") !== 0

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

  readonly property string statusMessage: {
    if (Displays.wlrRandrChecked && !Displays.wlrRandrAvailable) {
      return qsTr("wlr-randr is not installed. Install wlr-randr to apply live display positions.");
    }
    if (Displays.draft.length === 1) {
      return qsTr("Only one active display (%1). Rearranging requires a second display.").arg(Displays.draft[0].name);
    }
    if (Displays.draft.length === 0) {
      return "";
    }
    if (!Displays.validation.ok) {
      return Displays.validation.reason === "overlap"
        ? qsTr("Displays overlap. Move them apart so edges touch without overlapping.")
        : qsTr("Displays are disconnected. Touch their edges together.");
    }
    if (Displays.draftNotice !== "") {
      return Displays.draftNotice;
    }
    return qsTr("Drag displays or use arrow keys (Shift moves by 1 px). Live changes last for this session.");
  }

  onVisibleChanged: {
    if (visible) {
      if (animate) {
        card.opacity = 0;
        card.scale = 0.97;
        enterAnim.restart();
      } else {
        card.opacity = 1;
        card.scale = 1;
      }
      Qt.callLater(refocusSelected);
    } else {
      cancelDrag();
    }
  }

  Connections {
    target: Displays

    function onFocusRequestNonceChanged(): void {
      if (root.visible) {
        Qt.callLater(root.refocusSelected);
      }
    }

    function onDraftChanged(): void {
      if (root.dragName !== "") {
        root.cancelDrag();
      }
    }
  }

  ParallelAnimation {
    id: enterAnim

    NumberAnimation {
      target: card
      property: "opacity"
      to: 1
      duration: Motion.duration(Motion.fadeMs, "panel")
      easing.type: Easing.OutCubic
    }

    NumberAnimation {
      target: card
      property: "scale"
      to: 1
      duration: Motion.duration(Motion.fadeMs, "panel")
      easing.type: Easing.OutCubic
    }
  }

  function cancelDrag(): void {
    dragName = "";
    dragDX = 0;
    dragDY = 0;
  }

  function close(): void {
    if (Displays.busy) {
      return;
    }
    cancelDrag();
    Displays.closeEditor();
  }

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
      cancelDrag();
      return;
    }
    const targetName = dragName;
    const nextX = dragStartLX + dragDX / dragScale;
    const nextY = dragStartLY + dragDY / dragScale;
    const scale = dragScale;
    cancelDrag();
    Displays.dropDraftPos(targetName, nextX, nextY, scale);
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
    return (event.modifiers & Qt.ShiftModifier) ? 1 : 10;
  }

  Rectangle {
    anchors.fill: parent
    color: Qt.alpha(Theme.background, 0.6)

    MouseArea {
      anchors.fill: parent
      enabled: !Displays.confirming && !Displays.busy
      onClicked: root.close()
    }
  }

  Rectangle {
    id: card

    x: root.cardRect.x
    y: root.cardRect.y
    width: root.cardRect.width
    height: root.cardRect.height
    radius: 12
    color: Theme.neutral
    border.color: Theme.border
    border.width: 1

    Accessible.role: Accessible.Dialog
    Accessible.name: qsTr("Rearrange displays")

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
          width: parent.width - closeButton.implicitWidth - 8
          height: parent.height
          verticalAlignment: Text.AlignVCenter
          text: qsTr("Rearrange displays")
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 16
          font.bold: true
          textFormat: Text.PlainText
        }

        Ui.PanelPill {
          id: closeButton

          implicitWidth: 30
          implicitHeight: 30
          iconName: "x"
          iconTint: Theme.mutedForeground
          enabled: !Displays.busy
          Accessible.name: qsTr("Close")
          onClicked: root.close()
        }
      }

      Item {
        id: canvas

        width: parent.width
        height: parent.height - 32 - footerRow.height - (errorText.visible ? errorText.height + 12 : 0) - 24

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
            readonly property string displayTitle: modelData.model && modelData.model !== ""
              ? modelData.model + " (" + modelData.name + ")"
              : modelData.name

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
            Accessible.name: displayTitle + " " + modelData.width + "x" + modelData.height
              + (isSelected ? qsTr(", selected") : "")
            Accessible.description: qsTr("Position %1, %2").arg(modelData.x).arg(modelData.y)

            onActiveFocusChanged: {
              if (activeFocus) {
                Displays.select(modelData.name);
              }
            }

            Column {
              anchors.centerIn: parent
              width: parent.width - 12
              spacing: 2

              Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                maximumLineCount: 1
                text: displayRect.displayTitle
                color: Theme.foreground
                font.family: "Inter"
                font.pixelSize: 12
                font.bold: true
                textFormat: Text.PlainText
              }

              Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                maximumLineCount: 1
                text: displayRect.modelData.width + "x" + displayRect.modelData.height
                  + " @ " + displayRect.modelData.x + "," + displayRect.modelData.y
                color: Theme.mutedForeground
                font.family: "Inter"
                font.pixelSize: 11
                textFormat: Text.PlainText
              }
            }

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
              acceptedButtons: Qt.LeftButton
              enabled: !Displays.confirming && !Displays.busy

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

        Column {
          anchors.centerIn: parent
          spacing: 10
          visible: Displays.draft.length === 0

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Displays.snapshotTimedOut
              ? qsTr("Timed out waiting for display information from Umbriel.")
              : (Displays.available ? qsTr("No active displays found") : qsTr("Loading displays…"))
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 14
            textFormat: Text.PlainText
          }

          Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: Displays.snapshotTimedOut
            width: 84
            height: 32
            radius: 8
            color: "transparent"
            border.color: Theme.border
            border.width: 1
            activeFocusOnTab: visible

            Accessible.role: Accessible.Button
            Accessible.name: qsTr("Retry")

            Text {
              anchors.centerIn: parent
              text: qsTr("Retry")
              color: Theme.foreground
              font.pixelSize: 13
            }

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: Displays.retrySnapshot()
            }

            Keys.onReturnPressed: Displays.retrySnapshot()
            Keys.onSpacePressed: Displays.retrySnapshot()
          }
        }
      }

      Text {
        id: errorText

        visible: Displays.applyError !== ""
        width: parent.width
        wrapMode: Text.Wrap
        text: Displays.applyError
        color: Theme.destructive
        font.family: "Inter"
        font.pixelSize: 12
        textFormat: Text.PlainText
      }

      Row {
        id: footerRow

        width: parent.width
        spacing: 8

        Text {
          id: hintText

          width: parent.width - cancelButton.width - resetButton.width - applyButton.width - 24
          wrapMode: Text.Wrap
          anchors.verticalCenter: parent.verticalCenter
          text: root.statusMessage
          color: (Displays.validation.ok && (!Displays.wlrRandrChecked || Displays.wlrRandrAvailable))
            ? Theme.mutedForeground
            : Theme.destructive
          font.family: "Inter"
          font.pixelSize: 12
          textFormat: Text.PlainText
        }

        Rectangle {
          id: cancelButton

          width: 72
          height: 32
          radius: 8
          color: "transparent"
          border.color: Theme.border
          border.width: 1
          activeFocusOnTab: !Displays.confirming && !Displays.busy

          Accessible.role: Accessible.Button
          Accessible.name: qsTr("Cancel")

          Text {
            anchors.centerIn: parent
            text: qsTr("Cancel")
            color: Theme.foreground
            font.pixelSize: 13
          }

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: !Displays.confirming && !Displays.busy
            onClicked: root.close()
          }

          Keys.onReturnPressed: root.close()
          Keys.onSpacePressed: root.close()
        }

        Rectangle {
          id: resetButton

          width: 72
          height: 32
          radius: 8
          color: "transparent"
          border.color: Theme.border
          border.width: 1
          activeFocusOnTab: !Displays.confirming && !Displays.busy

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
            enabled: !Displays.confirming && !Displays.busy
            onClicked: Displays.resetDraft()
          }

          Keys.onReturnPressed: Displays.resetDraft()
          Keys.onSpacePressed: Displays.resetDraft()
        }

        Rectangle {
          id: applyButton

          width: 80
          height: 32
          radius: 8
          color: Theme.primary
          opacity: Displays.canApply ? 1 : 0.4
          activeFocusOnTab: Displays.canApply

          Accessible.role: Accessible.Button
          Accessible.name: qsTr("Apply")

          Text {
            anchors.centerIn: parent
            text: Displays.busy ? qsTr("Applying") : qsTr("Apply")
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
            Accessible.name: qsTr("Keep changes")

            Text {
              anchors.centerIn: parent
              text: qsTr("Keep changes")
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
    enabled: root.visible && !Displays.busy
    onActivated: root.close()
  }
}
