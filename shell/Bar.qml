import QtQuick
import Quickshell
import "lib/calendar.js" as CalendarLogic

// Bottom bar for one screen. It reserves its height through the layer-shell
// exclusive zone (F1). The popup is a placeholder for the F2 control panels.
PanelWindow {
  id: bar

  required property var modelData

  screen: modelData
  anchors {
    left: true
    right: true
    bottom: true
  }
  implicitHeight: Config.barHeight
  exclusiveZone: Config.barHeight
  color: Theme.background

  Component.onCompleted: {
    console.log("noir-shell: bar on " + modelData.name + " height=" + bar.implicitHeight + " zone=" + bar.exclusiveZone);
    console.log("noir-shell: clock " + clockLabel.text);
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  Text {
    id: clockLabel
    anchors.right: parent.right
    anchors.rightMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    color: Theme.foreground
    font.pixelSize: 13
    text: CalendarLogic.formatClock(clock.date, Qt.locale())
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
    color: Theme.surface
    visible: false
    grabFocus: true

    Rectangle {
      anchors.fill: parent
      color: "transparent"
      border.color: Theme.border
      border.width: 1
    }

    Text {
      anchors.centerIn: parent
      color: Theme.foreground
      font.pixelSize: 13
      text: "Popup anchored to the bar\nClick outside to close"
      horizontalAlignment: Text.AlignHCenter
    }
  }
}
