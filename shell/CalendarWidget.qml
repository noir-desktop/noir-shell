import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import "lib/calendar.js" as CalendarLogic
import "ui" as Ui

// Interactive month calendar for the desktop. Paper draws the month title
// in the card body, two-letter weekday initials and a 6-week grid; today
// is a filled primary circle and days of other months are muted. Only the
// month buttons take input so the rest of the card stays click-through:
// previous/next always, plus Today while off the current month.
WidgetCard {
  id: root

  title: qsTr("Calendar")
  iconName: "layout-grid"
  anchors.fill: parent

  SystemClock {
    id: clock

    precision: SystemClock.Minutes
  }

  property int monthOffset: 0
  readonly property date today: clock.date
  readonly property var locale: Qt.locale()
  readonly property var shownMonth: CalendarLogic.shiftMonth(
    root.today.getFullYear(), root.today.getMonth(), root.monthOffset)
  readonly property var weeks: CalendarLogic.buildMonth(
    root.shownMonth.year, root.shownMonth.month, root.locale.firstDayOfWeek)
  readonly property string monthTitle: root.locale.standaloneMonthName(
      root.shownMonth.month, Locale.LongFormat)
    + " " + CalendarLogic.calendarDate(
      root.shownMonth.year, root.shownMonth.month, 1).toLocaleDateString(root.locale, "yyyy")

  Accessible.name: root.monthTitle

  ColumnLayout {
    anchors.fill: parent
    spacing: 8

    Item {
      Layout.fillWidth: true
      Layout.preferredHeight: 28

      Text {
        anchors.left: parent.left
        anchors.right: navRow.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 14
        font.weight: Font.Medium
        text: root.monthTitle
        elide: Text.ElideRight
        Accessible.role: Accessible.Heading
        Accessible.name: text
      }

      Row {
        id: navRow

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Controls.AbstractButton {
          width: 56
          height: 28
          hoverEnabled: true
          visible: root.monthOffset !== 0
          Accessible.role: Accessible.Button
          Accessible.name: qsTr("Today")
          onClicked: root.monthOffset = 0

          HoverHandler {
            cursorShape: Qt.PointingHandCursor
          }

          contentItem: Text {
            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: Theme.onPrimary
            font.family: "Inter"
            font.pixelSize: 13
            font.weight: Font.DemiBold
            text: qsTr("Today")
          }

          background: Rectangle {
            radius: 6
            color: parent.down ? Qt.darker(Theme.primary, 1.1) : parent.hovered ? Qt.lighter(Theme.primary, 1.08) : Theme.primary
          }
        }

        Controls.AbstractButton {
          width: 28
          height: 28
          hoverEnabled: true
          Accessible.role: Accessible.Button
          Accessible.name: qsTr("Previous month")
          onClicked: root.monthOffset -= 1

          HoverHandler {
            cursorShape: Qt.PointingHandCursor
          }

          contentItem: Item {
            Ui.Icon {
              anchors.centerIn: parent
              width: 16
              height: 16
              name: "chevron-left"
              tint: Theme.foreground
            }
          }

          background: Rectangle {
            radius: 6
            color: parent.down ? Theme.border : parent.hovered ? Theme.surface : "transparent"
          }
        }

        Controls.AbstractButton {
          width: 28
          height: 28
          hoverEnabled: true
          Accessible.role: Accessible.Button
          Accessible.name: qsTr("Next month")
          onClicked: root.monthOffset += 1

          HoverHandler {
            cursorShape: Qt.PointingHandCursor
          }

          contentItem: Item {
            Ui.Icon {
              anchors.centerIn: parent
              width: 16
              height: 16
              name: "chevron-right"
              tint: Theme.foreground
            }
          }

          background: Rectangle {
            radius: 6
            color: parent.down ? Theme.border : parent.hovered ? Theme.surface : "transparent"
          }
        }
      }
    }

    Item {
      id: gridBox

      readonly property real colGap: Math.max(4, (width - 7 * 28) / 6)
      readonly property real rowGap: Math.max(2, (height - 16 - 6 * 28) / 6)

      Layout.fillWidth: true
      Layout.fillHeight: true

      Grid {
        anchors.fill: parent
        columns: 7
        columnSpacing: gridBox.colGap
        rowSpacing: gridBox.rowGap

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
            id: dayCell

            required property int index

            readonly property var cell: root.weeks[Math.floor(index / 7)][index % 7]
            readonly property bool current: CalendarLogic.isSameDay(cell, root.today)
            width: 28
            height: 28
            radius: 14
            color: dayCell.current ? Theme.primary : "transparent"

            Text {
              anchors.centerIn: parent
              color: dayCell.current ? Theme.onPrimary
                : dayCell.cell.inMonth ? Theme.foreground : Theme.faintForeground
              font.family: "JetBrains Mono"
              font.pixelSize: 12
              text: root.locale.toString(dayCell.cell.day)
              Accessible.role: Accessible.StaticText
              Accessible.name: {
                const cell = dayCell.cell;
                const label = CalendarLogic.calendarDate(cell.year, cell.month, cell.day)
                  .toLocaleDateString(root.locale, Locale.LongFormat);
                return dayCell.current ? qsTr("Today, %1").arg(label) : label;
              }
            }
          }
        }
      }
    }
  }
}
