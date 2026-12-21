import QtQuick
import Quickshell
import "lib/calendar.js" as CalendarLogic

// Read-only month calendar for the desktop. Paper draws the month title
// in the card body, two-letter weekday initials and a 6-week grid; today
// is a filled primary circle and days of other months are muted. The card
// stays click-through: no hover, no focus, no navigation. Month
// navigation lives in the Clock panel calendar.
WidgetCard {
  id: root

  title: qsTr("Calendar")
  iconName: "layout-grid"
  width: 320
  height: 311

  SystemClock {
    id: clock

    precision: SystemClock.Minutes
  }

  readonly property date today: clock.date
  readonly property var locale: Qt.locale()
  readonly property var weeks: CalendarLogic.buildMonth(
    root.today.getFullYear(), root.today.getMonth(), root.locale.firstDayOfWeek)
  readonly property string monthTitle: root.locale.standaloneMonthName(
      root.today.getMonth(), Locale.LongFormat)
    + " " + CalendarLogic.calendarDate(
      root.today.getFullYear(), root.today.getMonth(), 1).toLocaleDateString(root.locale, "yyyy")

  Accessible.name: root.monthTitle

  Column {
    width: parent.width
    spacing: 8

    Text {
      width: parent.width
      color: Theme.foreground
      font.family: "Inter"
      font.pixelSize: 14
      font.weight: Font.Medium
      text: root.monthTitle
      elide: Text.ElideRight
      Accessible.role: Accessible.Heading
      Accessible.name: text
    }

    Grid {
      anchors.horizontalCenter: parent.horizontalCenter
      columns: 7
      columnSpacing: 12
      rowSpacing: 2

      Repeater {
        model: 7

        Text {
          required property int index

          readonly property int weekday: (root.locale.firstDayOfWeek + index) % 7
          width: 28
          height: 16
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          font.weight: Font.Medium
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          text: CalendarLogic.twoLetterDayName(root.locale, weekday)
        }
      }

      Repeater {
        model: 42

        Rectangle {
          required property int index

          readonly property var cell: root.weeks[Math.floor(index / 7)][index % 7]
          readonly property bool current: CalendarLogic.isSameDay(cell, root.today)
          width: 28
          height: 28
          radius: 14
          color: current ? Theme.primary : "transparent"

          Text {
            anchors.centerIn: parent
            color: parent.current ? Theme.onPrimary
              : parent.cell.inMonth ? Theme.foreground : Theme.faintForeground
            font.family: "JetBrains Mono"
            font.pixelSize: 12
            text: root.locale.toString(parent.cell.day)
            Accessible.role: Accessible.StaticText
            Accessible.name: {
              const cell = parent.cell;
              const label = CalendarLogic.calendarDate(cell.year, cell.month, cell.day)
                .toLocaleDateString(root.locale, Locale.LongFormat);
              return parent.current ? qsTr("Today, %1").arg(label) : label;
            }
          }
        }
      }
    }
  }
}
