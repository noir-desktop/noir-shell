pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import "lib/calendar.js" as CalendarLogic
import "ui" as Ui

// Month calendar card for the Overview popover. Paper draws a 12 px radius
// surface card with chevron buttons at both ends of the title row, a
// centered month title, two-letter weekday initials and a 6-week grid of
// 28 px day circles. Today is a filled primary circle; days are not focus
// stops. The grid is one tab stop with a primary outline when focused.
FocusScope {
  id: root

  required property date today
  property var locale: Qt.locale()
  readonly property var currentMonth: ({ year: today.getFullYear(), month: today.getMonth() })
  property var shownMonth: currentMonth
  readonly property var weeks: CalendarLogic.buildMonth(shownMonth.year, shownMonth.month, locale.firstDayOfWeek)
  readonly property alias monthLabel: title.text
  readonly property string monthId: shownMonth.year + "-" + String(shownMonth.month + 1).padStart(2, "0")

  property var _queuedMonth: null

  width: 300
  height: layout.implicitHeight + 24
  Accessible.role: Accessible.Grouping
  Accessible.name: monthLabel

  function showMonth(month: var): void {
    if (month.year === shownMonth.year && month.month === shownMonth.month) {
      return;
    }
    shownMonth = month;
    console.log("noir-shell: calendar month " + monthId);
    root.Accessible.announce(monthLabel, Accessible.Polite);
  }

  function stepMonth(offset: int): void {
    const next = CalendarLogic.shiftMonth(shownMonth.year, shownMonth.month, offset);
    if (next.year === shownMonth.year && next.month === shownMonth.month) {
      return;
    }
    if (Motion.speed("popover") === 0) {
      showMonth(next);
      return;
    }
    root._queuedMonth = next;
    gridFade.to = 0;
    gridFade.duration = Math.max(1, Math.round(Motion.duration(Motion.fadeMs, "popover") / 2));
    gridFade.restart();
  }

  function reset(): void {
    _queuedMonth = null;
    shownMonth = currentMonth;
  }

  function focusGrid(): void {
    gridFocus.forceActiveFocus(Qt.PopupFocusReason);
  }

  Keys.onPressed: event => {
    switch (event.key) {
    case Qt.Key_Left:
    case Qt.Key_PageUp:
      root.stepMonth(-1);
      break;
    case Qt.Key_Right:
    case Qt.Key_PageDown:
      root.stepMonth(1);
      break;
    case Qt.Key_Home:
      root.showMonth(root.currentMonth);
      break;
    default:
      return;
    }
    event.accepted = true;
  }

  NumberAnimation {
    id: gridFade

    target: gridBox
    property: "opacity"
    duration: 60
    onStopped: {
      if (gridBox.opacity === 0 && root._queuedMonth !== null) {
        const next = root._queuedMonth;
        root._queuedMonth = null;
        root.showMonth(next);
        gridFade.to = 1;
        gridFade.restart();
      }
    }
  }

  component MonthButton: Controls.AbstractButton {
    id: button

    required property int offset
    required property string iconName
    width: 28
    height: 28
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: offset < 0 ? qsTr("Previous month") : qsTr("Next month")
    onClicked: root.stepMonth(offset)

    HoverHandler {
      cursorShape: Qt.PointingHandCursor
    }

    background: Rectangle {
      radius: 6
      color: button.down ? Theme.border : button.hovered ? Theme.background : "transparent"
      border.width: button.visualFocus ? 2 : 0
      border.color: Theme.primary

      Behavior on color {
        enabled: Motion.speed("popover") !== 0
        ColorAnimation {
          duration: Motion.duration(Motion.fadeMs, "popover")
        }
      }
    }

    contentItem: Ui.Icon {
      name: button.iconName
      tint: Theme.foreground
    }
  }

  Rectangle {
    id: frame

    anchors.fill: parent
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border
  }

  Column {
    id: layout

    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.topMargin: 12
    anchors.bottomMargin: 12
    anchors.leftMargin: 16
    anchors.rightMargin: 16
    spacing: 8

    Item {
      width: parent.width
      height: 28

      MonthButton {
        id: previous

        offset: -1
        iconName: "chevron-left"
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
      }

      Text {
        id: title

        anchors.left: previous.right
        anchors.right: next.left
        anchors.margins: 8
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 14
        font.weight: Font.DemiBold
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: root.locale.standaloneMonthName(root.shownMonth.month, Locale.LongFormat)
          + " " + CalendarLogic.calendarDate(root.shownMonth.year, root.shownMonth.month, 1)
            .toLocaleDateString(root.locale, "yyyy")
        Accessible.role: Accessible.Heading
        Accessible.name: text
      }

      MonthButton {
        id: next

        offset: 1
        iconName: "chevron-right"
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    Item {
      id: gridBox

      width: parent.width
      height: grid.implicitHeight

      Grid {
        id: grid

        anchors.centerIn: parent
        columns: 7
        columnSpacing: 12
        rowSpacing: 4

        Repeater {
          model: grid.columns

          Text {
            required property int index
            readonly property int weekday: (root.locale.firstDayOfWeek + index) % grid.columns
            width: 28
            height: 20
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 11
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: CalendarLogic.twoLetterDayName(root.locale, weekday)
            Accessible.name: root.locale.standaloneDayName(weekday, Locale.LongFormat)
          }
        }

        Repeater {
          model: root.weeks.length * grid.columns

          Rectangle {
            id: day

            required property int index
            readonly property var cell: root.weeks[Math.floor(index / grid.columns)][index % grid.columns]
            readonly property bool current: CalendarLogic.isSameDay(cell, root.today)
            width: 28
            height: 28
            radius: 14
            color: day.current ? Theme.primary : (dayHover.hovered ? Theme.border : "transparent")

            HoverHandler {
              id: dayHover

              cursorShape: Qt.PointingHandCursor
            }

            Behavior on color {
              enabled: Motion.speed("popover") !== 0
              ColorAnimation {
                duration: Motion.duration(Motion.fadeMs, "popover")
              }
            }

            Text {
              anchors.centerIn: parent
              color: day.current ? Theme.background : day.cell.inMonth ? Theme.foreground : Theme.mutedForeground
              font.family: "Inter"
              font.pixelSize: 13
              font.weight: day.current ? Font.DemiBold : Font.Normal
              text: root.locale.toString(day.cell.day)
              Accessible.role: Accessible.StaticText
              Accessible.name: {
                const cell = day.cell;
                const label = CalendarLogic.calendarDate(cell.year, cell.month, cell.day)
                  .toLocaleDateString(root.locale, Locale.LongFormat);
                return day.current ? qsTr("Today, %1").arg(label) : label;
              }
            }
          }
        }
      }

      Rectangle {
        anchors.fill: parent
        anchors.margins: -4
        radius: 12
        color: "transparent"
        border.width: gridFocus.visualFocus ? 1 : 0
        border.color: Theme.primary
        visible: gridFocus.visualFocus
      }

      Controls.Control {
        id: gridFocus

        anchors.fill: parent
        z: -1
        focusPolicy: Qt.TabFocus
      }
    }
  }
}
