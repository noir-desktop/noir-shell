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

  function close(): void {
    Displays.closeEditor();
  }

  Rectangle {
    anchors.fill: parent
    color: Qt.alpha(Theme.background, 0.6)

    MouseArea {
      anchors.fill: parent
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

        Text {
          width: parent.width - closeButton.width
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
          model: Displays.draft

          Rectangle {
            id: displayRect

            required property var modelData

            readonly property var rect: DisplaysLogic.entryRect(
              modelData, root.bounds, root.canvasScale, root.originX, root.originY)

            x: rect.x
            y: rect.y
            width: rect.width
            height: rect.height
            radius: 6
            color: Displays.selectedName === modelData.name
              ? Qt.alpha(Theme.primary, 0.25) : Theme.elevated
            border.color: Displays.selectedName === modelData.name
              ? Theme.primary : Theme.border
            border.width: Displays.selectedName === modelData.name ? 2 : 1

            Accessible.role: Accessible.StaticText
            Accessible.name: modelData.name + " " + modelData.width + "x" + modelData.height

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
        id: hintText

        width: parent.width
        wrapMode: Text.Wrap
        text: qsTr("Inspect the current layout before rearranging it.")
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        textFormat: Text.PlainText
      }
    }
  }

  Shortcut {
    sequence: "Escape"
    enabled: root.visible
    onActivated: root.close()
  }
}
