import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Wayland
import "lib/calendar.js" as CalendarLogic

// Bottom bar for one screen. It reserves its height through the layer-shell
// exclusive zone (F1).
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
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
  mask: Region { item: clockButton }

  Component.onCompleted: {
    console.log("noir-shell: bar on " + modelData.name + " height=" + bar.implicitHeight + " zone=" + bar.exclusiveZone);
    console.log("noir-shell: clock " + clockButton.text);
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  Controls.AbstractButton {
    id: clockButton
    anchors.right: parent.right
    anchors.rightMargin: 8
    anchors.verticalCenter: parent.verticalCenter
    height: parent.height
    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    leftPadding: 4
    rightPadding: 4
    hoverEnabled: true
    font.family: "Inter"
    font.pixelSize: 13
    text: CalendarLogic.formatClock(clock.date, Qt.locale())
    Accessible.description: calendar.visible
      ? qsTr("%1. Use Left and Right to change month, Home for this month, and Escape to close.").arg(calendar.monthLabel)
      : qsTr("Open the monthly calendar")
    onClicked: calendar.visible = !calendar.visible

    contentItem: Text {
      color: Theme.foreground
      font: clockButton.font
      text: clockButton.text
      verticalAlignment: Text.AlignVCenter
    }

    background: Rectangle {
      radius: 6
      color: clockButton.down ? Theme.border
        : clockButton.hovered || calendar.visible ? Theme.surface : "transparent"
      border.width: clockButton.visualFocus ? 1 : 0
      border.color: Theme.primary
    }
  }

  Calendar {
    id: calendar
    trigger: clockButton
    today: clock.date
  }
}
