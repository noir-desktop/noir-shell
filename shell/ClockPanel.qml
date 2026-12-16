import QtQuick

// Clock panel on the shared panel frame: the clock card next to the
// calendar card. It opens from the clock bar item or a right bar click.
Panel {
  id: root

  required property date today

  property alias monthLabel: calendar.monthLabel

  panelId: "clock"
  title: ""
  contentWidth: 432
  contentPadding: 12
  durationEntry: true
  entryMs: Motion.popoverEnterMs
  motionSurface: "popover"

  function playCascade(): void {
    const speed = Motion.speed("popover");
    clockEnter.stop();
    calendarEnter.stop();
    if (speed === 0) {
      clockWrap.opacity = 1;
      clockWrap.y = 0;
      calendarWrap.opacity = 1;
      calendarWrap.y = 0;
      return;
    }
    for (const wrap of [clockWrap, calendarWrap]) {
      wrap.opacity = 0;
      wrap.y = 8;
    }
    clockEnter.restart();
    calendarEnter.restart();
  }

  onOpenChanged: {
    if (open) {
      calendar.reset();
      playCascade();
      Qt.callLater(calendar.focusGrid);
    }
  }

  Row {
    spacing: 12

    Item {
      id: clockWrap

      width: 120
      height: clockCard.height

      ClockCard {
        id: clockCard
      }

      SequentialAnimation {
        id: clockEnter

        PauseAnimation {
          duration: Motion.stagger(0, Motion.cascadeStepMs, "popover")
        }

        ParallelAnimation {
          NumberAnimation {
            target: clockWrap
            property: "opacity"
            to: 1
            duration: Motion.duration(Motion.popoverEnterMs, "popover")
            easing.type: Easing.OutCubic
          }

          NumberAnimation {
            target: clockWrap
            property: "y"
            to: 0
            duration: Motion.duration(Motion.popoverEnterMs, "popover")
            easing.type: Easing.OutCubic
          }
        }
      }
    }

    Item {
      id: calendarWrap

      width: 300
      height: calendar.height

      CalendarCard {
        id: calendar

        today: root.today
      }

      SequentialAnimation {
        id: calendarEnter

        PauseAnimation {
          duration: Motion.stagger(1, Motion.cascadeStepMs, "popover")
        }

        ParallelAnimation {
          NumberAnimation {
            target: calendarWrap
            property: "opacity"
            to: 1
            duration: Motion.duration(Motion.popoverEnterMs, "popover")
            easing.type: Easing.OutCubic
          }

          NumberAnimation {
            target: calendarWrap
            property: "y"
            to: 0
            duration: Motion.duration(Motion.popoverEnterMs, "popover")
            easing.type: Easing.OutCubic
          }
        }
      }
    }
  }
}
