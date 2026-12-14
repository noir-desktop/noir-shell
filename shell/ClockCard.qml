import QtQuick
import Quickshell
import "lib/calendar.js" as CalendarLogic
import "lib/profile.js" as ProfileLogic

// Clock card for the Overview popover: the hour and minute stacked in a
// large mono face, the AM/PM label for 12-hour locales and the date under
// them. It follows the system clock and updates every minute.
Rectangle {
  id: root

  width: 120
  height: layout.implicitHeight + 28
  radius: 12
  color: Theme.elevated
  border.width: 1
  border.color: clockHover.hovered ? Theme.mutedForeground : Theme.border
  Accessible.role: Accessible.Grouping

  HoverHandler {
    id: clockHover

    cursorShape: Qt.PointingHandCursor
  }

  Behavior on border.color {
    enabled: Motion.speed("popover") !== 0
    ColorAnimation {
      duration: Motion.duration(Motion.fadeMs, "popover")
    }
  }

  SystemClock {
    id: clock

    precision: SystemClock.Minutes
  }

  readonly property var parts: ProfileLogic.splitTime(clock.date, Qt.locale())
  readonly property string dateText: CalendarLogic.formatBarDate(clock.date, Qt.locale())

  Column {
    id: layout

    anchors.centerIn: parent
    width: parent.width - 24
    spacing: 0

    Text {
      width: parent.width
      color: Theme.foreground
      font.family: "JetBrains Mono"
      font.pixelSize: 40
      horizontalAlignment: Text.AlignHCenter
      text: root.parts.hour
      Accessible.role: Accessible.StaticText
      Accessible.name: root.parts.hour
    }

    Text {
      width: parent.width
      color: Theme.foreground
      font.family: "JetBrains Mono"
      font.pixelSize: 40
      horizontalAlignment: Text.AlignHCenter
      text: root.parts.minute
      Accessible.role: Accessible.StaticText
      Accessible.name: root.parts.minute
    }

    Text {
      visible: root.parts.suffix !== ""
      width: parent.width
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      horizontalAlignment: Text.AlignHCenter
      text: root.parts.suffix
    }

    Text {
      width: parent.width
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      horizontalAlignment: Text.AlignHCenter
      text: root.dateText
      Accessible.role: Accessible.StaticText
      Accessible.name: root.dateText
    }
  }
}
