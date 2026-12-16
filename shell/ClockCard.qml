import QtQuick
import QtQuick.Layouts
import Quickshell
import "lib/calendar.js" as CalendarLogic
import "ui" as Ui

// Clock card for the Clock panel: current time and local date on the left,
// ISO week and day-of-year pills on the right.
Rectangle {
  id: root

  width: 300
  height: layout.implicitHeight + 32
  radius: Ui.Tokens.radiusCard
  color: Theme.elevated
  border.width: 1
  border.color: clockHover.hovered ? Theme.mutedForeground : Theme.border
  Accessible.role: Accessible.Grouping

  HoverHandler {
    id: clockHover

    cursorShape: Qt.PointingHandCursor
  }

  Behavior on border.color {
    Ui.EaseColor {
      kind: "hover"
      surface: "popover"
    }
  }

  SystemClock {
    id: clock

    precision: SystemClock.Minutes
  }

  readonly property string timeText: CalendarLogic.formatBarTime(clock.date, Qt.locale(), 0)
  readonly property string weekdayText: Qt.locale().standaloneDayName(clock.date.getDay(), Locale.LongFormat)
  readonly property string dateText: CalendarLogic.formatBarDate(clock.date, Qt.locale(), 0)
  readonly property string weekText: qsTr("Week %1").arg(CalendarLogic.isoWeek(clock.date))
  readonly property string dayText: qsTr("Day %1").arg(CalendarLogic.dayOfYear(clock.date))

  RowLayout {
    id: layout

    anchors.centerIn: parent
    width: parent.width - 32
    spacing: 12

    Column {
      Layout.fillWidth: true
      spacing: 2

      Text {
        color: Theme.foreground
        font.family: "JetBrains Mono"
        font.pixelSize: 36
        font.weight: Font.Medium
        text: root.timeText
        Accessible.role: Accessible.StaticText
        Accessible.name: root.timeText
      }

      Text {
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: root.weekdayText + " · " + root.dateText
        Accessible.role: Accessible.StaticText
        Accessible.name: root.weekdayText + ", " + root.dateText
      }
    }

    Column {
      Layout.alignment: Qt.AlignVCenter
      spacing: 6

      Repeater {
        model: [root.weekText, root.dayText]

        Rectangle {
          required property string modelData

          implicitWidth: pillLabel.implicitWidth + 20
          implicitHeight: 22
          anchors.right: parent ? parent.right : undefined
          radius: Ui.Tokens.radiusPill
          color: Theme.surface
          border.width: 1
          border.color: Theme.border

          Text {
            id: pillLabel

            anchors.centerIn: parent
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 11
            font.weight: Font.Medium
            text: modelData
            Accessible.role: Accessible.StaticText
            Accessible.name: modelData
          }
        }
      }
    }
  }
}
