pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Shapes
import Quickshell
import "lib/calendar.js" as CalendarLogic

PopupWindow {
  id: calendar

  required property Item trigger
  required property date today
  readonly property var locale: Qt.locale()
  readonly property var currentMonth: ({ year: today.getFullYear(), month: today.getMonth() })
  property var shownMonth: currentMonth
  readonly property var weeks: CalendarLogic.buildMonth(shownMonth.year, shownMonth.month, locale.firstDayOfWeek)
  readonly property int availableHeight: (trigger.Screen.height || 720) - trigger.height
  readonly property int panelPadding: availableHeight < 256 ? 8 : 16
  readonly property alias monthLabel: title.text
  readonly property string monthId: shownMonth.year + "-" + String(shownMonth.month + 1).padStart(2, "0")

  anchor.item: trigger
  anchor.edges: Edges.Top | Edges.Right
  anchor.gravity: Edges.Top | Edges.Left
  anchor.adjustment: PopupAdjustment.Slide
  implicitWidth: Math.min(308, trigger.Screen.width || 308)
  implicitHeight: panelContent.implicitHeight + 2 * panelPadding
  color: "transparent"
  visible: false
  grabFocus: true

  onVisibleChanged: {
    if (visible) {
      shownMonth = currentMonth;
      panel.forceActiveFocus(Qt.PopupFocusReason);
      console.log("noir-shell: calendar open " + monthId);
      trigger.Accessible.announce(monthLabel, Accessible.Polite);
    } else {
      trigger.forceActiveFocus(Qt.PopupFocusReason);
    }
  }

  function showMonth(month: var): void {
    if (month.year === shownMonth.year && month.month === shownMonth.month) {
      return;
    }
    shownMonth = month;
    console.log("noir-shell: calendar month " + monthId);
    trigger.Accessible.announce(monthLabel, Accessible.Polite);
  }

  function stepMonth(offset: int): void {
    showMonth(CalendarLogic.shiftMonth(shownMonth.year, shownMonth.month, offset));
  }

  component MonthButton: Controls.AbstractButton {
    id: button
    required property int offset
    width: 32
    height: 32
    hoverEnabled: true
    Accessible.name: offset < 0 ? qsTr("Previous month") : qsTr("Next month")
    onClicked: calendar.stepMonth(offset)

    background: Rectangle {
      radius: 6
      color: button.down ? Theme.border : button.hovered ? Theme.background : "transparent"
      border.width: button.visualFocus ? 1 : 0
      border.color: Theme.primary
    }

    contentItem: Item {
      Shape {
        anchors.centerIn: parent
        width: 14
        height: 14
        rotation: button.offset > 0 ? 180 : 0

        ShapePath {
          strokeColor: Theme.foreground
          strokeWidth: 1.5
          capStyle: ShapePath.RoundCap
          joinStyle: ShapePath.RoundJoin
          fillColor: "transparent"
          startX: 9
          startY: 3
          PathLine { x: 5; y: 7 }
          PathLine { x: 9; y: 11 }
        }
      }
    }
  }

  Rectangle {
    id: panel
    anchors.fill: parent
    radius: 8
    color: Theme.surface
    border.color: Theme.border
    border.width: 1
    Keys.onPressed: event => {
      switch (event.key) {
      case Qt.Key_Escape:
        calendar.visible = false;
        break;
      case Qt.Key_Left:
      case Qt.Key_PageUp:
        calendar.stepMonth(-1);
        break;
      case Qt.Key_Right:
      case Qt.Key_PageDown:
        calendar.stepMonth(1);
        break;
      case Qt.Key_Home:
        calendar.showMonth(calendar.currentMonth);
        break;
      default:
        return;
      }
      event.accepted = true;
    }

    Column {
      id: panelContent
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.margins: calendar.panelPadding
      spacing: 8

      Item {
        width: parent.width
        height: 32

        MonthButton {
          id: previous
          offset: -1
          anchors.left: parent.left
        }

        Text {
          id: title
          anchors.left: previous.right
          anchors.right: next.left
          anchors.margins: 8
          anchors.verticalCenter: parent.verticalCenter
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 16
          font.weight: Font.DemiBold
          horizontalAlignment: Text.AlignHCenter
          elide: Text.ElideRight
          text: calendar.locale.standaloneMonthName(calendar.shownMonth.month, Locale.LongFormat)
            + " " + CalendarLogic.calendarDate(calendar.shownMonth.year, calendar.shownMonth.month, 1)
              .toLocaleDateString(calendar.locale, "yyyy")
          Accessible.role: Accessible.Heading
          Accessible.name: text
        }

        MonthButton {
          id: next
          offset: 1
          anchors.right: parent.right
        }
      }

      Grid {
        id: grid
        width: parent.width
        columns: 7
        spacing: 4
        readonly property real cellWidth: (width - (columns - 1) * spacing) / columns
        readonly property int weekdayHeight: 24
        readonly property int dayHeight: {
          const headerHeight = 2 * panelContent.anchors.margins + previous.height
            + panelContent.spacing + weekdayHeight + calendar.weeks.length * spacing;
          return Math.max(16, Math.min(28, Math.floor((calendar.availableHeight - headerHeight) / calendar.weeks.length)));
        }

        Repeater {
          model: grid.columns

          Text {
            required property int index
            readonly property int weekday: (calendar.locale.firstDayOfWeek + index) % grid.columns
            width: grid.cellWidth
            height: grid.weekdayHeight
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            text: calendar.locale.standaloneDayName(weekday, Locale.ShortFormat)
            Accessible.name: calendar.locale.standaloneDayName(weekday, Locale.LongFormat)
          }
        }

        Repeater {
          model: calendar.weeks.length * grid.columns

          Rectangle {
            id: day
            required property int index
            readonly property var cell: calendar.weeks[Math.floor(index / grid.columns)][index % grid.columns]
            readonly property bool current: CalendarLogic.isSameDay(cell, calendar.today)
            width: grid.cellWidth
            height: grid.dayHeight
            radius: 4
            color: "transparent"
            border.width: current ? 1 : 0
            border.color: Theme.primary

            Text {
              anchors.centerIn: parent
              color: day.cell.inMonth ? (day.current ? Theme.primary : Theme.foreground) : Theme.mutedForeground
              font.family: "Inter"
              font.pixelSize: 13
              font.weight: day.current ? Font.DemiBold : Font.Normal
              text: calendar.locale.toString(day.cell.day)
              Accessible.role: Accessible.StaticText
              Accessible.name: {
                const cell = day.cell;
                const label = CalendarLogic.calendarDate(cell.year, cell.month, cell.day)
                  .toLocaleDateString(calendar.locale, Locale.LongFormat);
                return day.current ? qsTr("Today, %1").arg(label) : label;
              }
            }
          }
        }
      }
    }
  }
}
