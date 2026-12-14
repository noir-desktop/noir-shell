import QtQuick
import QtQuick.Controls as Controls

// Shared horizontal slider. The track is Theme.border, the filled part and
// handle are Theme.primary, and programmatic value changes animate with the
// panel motion speed while dragging stays immediate.
Controls.Slider {
  id: root

  property string accessibleName: ""
  property real keyStep: 0.05

  from: 0
  to: 1
  stepSize: keyStep
  implicitWidth: 180
  implicitHeight: 24
  hoverEnabled: true

  Accessible.role: Accessible.Slider
  Accessible.name: accessibleName
  Accessible.description: Math.round(value * 100) + "%"

  MouseArea {
    anchors.fill: parent
    z: 10
    enabled: root.enabled
    acceptedButtons: Qt.NoButton
    cursorShape: Qt.PointingHandCursor
  }

  background: Item {
    x: root.leftPadding
    y: root.topPadding + (root.availableHeight - height) / 2
    width: root.availableWidth
    height: 6

    Rectangle {
      id: track

      anchors.fill: parent
      radius: height / 2
      color: Theme.border
      opacity: root.enabled ? 1 : 0.4

      Rectangle {
        width: root.visualPosition * parent.width
        height: parent.height
        radius: parent.radius
        color: Theme.primary

        Behavior on width {
          enabled: !root.pressed && Motion.speed("panel") !== 0
          NumberAnimation {
            duration: Motion.duration(Motion.blendMs, "panel")
          }
        }
      }
    }
  }

  handle: Item {
    id: handleBox

    x: root.leftPadding + root.visualPosition * (root.availableWidth - width)
    y: root.topPadding + (root.availableHeight - height) / 2
    width: 14
    height: 14

    Behavior on x {
      enabled: !root.pressed && Motion.speed("panel") !== 0
      NumberAnimation {
        duration: Motion.duration(Motion.blendMs, "panel")
      }
    }

    Rectangle {
      anchors.centerIn: parent
      width: 20
      height: 20
      radius: 10
      color: "transparent"
      border.width: root.visualFocus ? 2 : 0
      border.color: Theme.primary
    }

    Rectangle {
      anchors.fill: parent
      radius: width / 2
      color: Theme.primary
      opacity: root.enabled ? 1 : 0.4
    }
  }
}
