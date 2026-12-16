import QtQuick
import "ui" as Ui

// Clock panel on the shared panel frame: the clock card stacked over the
// calendar card. It opens from the clock bar item or a right bar click.
Panel {
  id: root

  required property date today

  property alias monthLabel: calendar.monthLabel

  panelId: "clock"
  title: ""
  contentWidth: 300
  contentPadding: 12
  durationEntry: true
  entryMs: Motion.popoverEnterMs
  motionSurface: "popover"

  onOpenChanged: {
    if (open) {
      calendar.reset();
      Qt.callLater(calendar.focusGrid);
    }
  }

  Column {
    spacing: 12

    Ui.Reveal {
      width: 300
      height: clockCard.height
      shown: root.open
      surface: "popover"
      delayIndex: 0

      ClockCard {
        id: clockCard
      }
    }

    Ui.Reveal {
      width: 300
      height: calendar.height
      shown: root.open
      surface: "popover"
      delayIndex: 1

      CalendarCard {
        id: calendar

        today: root.today
      }
    }
  }
}
