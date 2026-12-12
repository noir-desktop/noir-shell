import QtQuick
import Quickshell
import "lib/calendar.js" as CalendarLogic

PopupWindow {
  id: calendar

  required property Item trigger
  required property date today
  readonly property var locale: Qt.locale()
  property var shownMonth: CalendarLogic.shiftMonth(today.getFullYear(), today.getMonth(), 0)
  readonly property var weeks: CalendarLogic.buildMonth(shownMonth.year, shownMonth.month, locale.firstDayOfWeek)
  readonly property string monthId: shownMonth.year + "-" + String(shownMonth.month + 1).padStart(2, "0")

  anchor.item: trigger
  anchor.edges: Edges.Top | Edges.Right
  anchor.gravity: Edges.Top | Edges.Left
  anchor.adjustment: PopupAdjustment.Slide
  implicitWidth: Math.min(308, screen?.width ?? 308)
  implicitHeight: panelContent.implicitHeight + 32
  color: "transparent"
  visible: false
  grabFocus: true

  onVisibleChanged: {
    if (visible) {
      shownMonth = CalendarLogic.shiftMonth(today.getFullYear(), today.getMonth(), 0);
      panel.forceActiveFocus(Qt.PopupFocusReason);
      console.log("noir-shell: calendar open " + monthId);
    }
  }

  Rectangle {
    id: panel
    anchors.fill: parent
    radius: 8
    color: Theme.surface
    border.color: Theme.border
    border.width: 1
    Keys.onEscapePressed: calendar.visible = false

    Column {
      id: panelContent
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.margins: 16
      spacing: 8

      Text {
        width: parent.width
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
      }

      Grid {
        id: grid
        width: parent.width
        columns: 7
        spacing: 4
        readonly property real cellWidth: (width - (columns - 1) * spacing) / columns

        Repeater {
          model: grid.columns

          Text {
            required property int index
            readonly property int weekday: (calendar.locale.firstDayOfWeek + index) % grid.columns
            width: grid.cellWidth
            height: 24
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
            height: 28
            radius: 4
            color: "transparent"
            border.width: current ? 1 : 0
            border.color: Theme.primary

            Text {
              anchors.centerIn: parent
              color: day.current ? Theme.primary : day.cell.inMonth ? Theme.foreground : Theme.mutedForeground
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
