// Spike: minimal Noir bar on the bottom edge of every screen.
// Checks layer-shell placement, exclusive zone and an anchored popup (F1, F2).
// Colors are the Noir tokens from docs/DESIGN.md. Not product code.
import QtQuick
import Quickshell

ShellRoot {
  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: bar

      required property var modelData
      readonly property int barHeight: 26

      screen: modelData
      anchors {
        left: true
        right: true
        bottom: true
      }
      implicitHeight: barHeight
      exclusiveZone: barHeight
      color: "#0B0B0C"

      Component.onCompleted: console.log("noir-hello: bar on " + modelData.name + " " + modelData.width + "x" + modelData.height)

      SystemClock {
        id: clock
        precision: SystemClock.Seconds
      }

      Text {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        color: "#A1A1AA"
        font.pixelSize: 12
        text: "noir-shell spike on " + bar.modelData.name
      }

      Text {
        anchors.centerIn: parent
        color: "#F4F4F5"
        font.pixelSize: 13
        text: Qt.formatDateTime(clock.date, "ddd dd MMM  HH:mm:ss")
      }

      MouseArea {
        anchors.fill: parent
        onClicked: popup.visible = !popup.visible
      }

      PopupWindow {
        id: popup

        anchor.window: bar
        anchor.rect.x: Math.round(bar.width / 2 - implicitWidth / 2)
        anchor.rect.y: -implicitHeight
        implicitWidth: 240
        implicitHeight: 96
        color: "#121214"
        visible: false
        grabFocus: true

        Rectangle {
          anchors.fill: parent
          color: "transparent"
          border.color: "#222226"
          border.width: 1
        }

        Text {
          anchors.centerIn: parent
          color: "#F4F4F5"
          font.pixelSize: 13
          text: "Popup anchored to the bar\nClick outside to close"
          horizontalAlignment: Text.AlignHCenter
        }
      }
    }
  }
}
