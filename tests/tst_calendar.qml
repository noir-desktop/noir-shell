import QtQuick
import QtTest
import "../shell/lib/calendar.js" as CalendarLogic

TestCase {
  name: "CalendarMonth"

  function test_monday_first() {
    const month = CalendarLogic.buildMonth(2026, 11, 1);
    compare(month.length, 6);
    for (const week of month) {
      compare(week.length, 7);
    }
    compare(month[0][0], { year: 2026, month: 10, day: 30, inMonth: false });
    compare(month[0][1], { year: 2026, month: 11, day: 1, inMonth: true });
    compare(month[4][3], { year: 2026, month: 11, day: 31, inMonth: true });
    compare(month[4][4], { year: 2027, month: 0, day: 1, inMonth: false });
  }

  function test_sunday_first() {
    const month = CalendarLogic.buildMonth(2026, 11, 0);
    compare(month[0][0], { year: 2026, month: 10, day: 29, inMonth: false });
  }

  function daysInMonth(grid) {
    return grid.reduce((total, week) => total + week.filter(cell => cell.inMonth).length, 0);
  }

  function test_february() {
    const february = CalendarLogic.buildMonth(2026, 1, 0);
    compare(february[0][0], { year: 2026, month: 1, day: 1, inMonth: true });
    compare(daysInMonth(february), 28);
    compare(daysInMonth(CalendarLogic.buildMonth(2028, 1, 0)), 29);
  }

  function test_shift_year() {
    compare(CalendarLogic.shiftMonth(2026, 11, 1), { year: 2027, month: 0 });
    compare(CalendarLogic.shiftMonth(2027, 0, -1), { year: 2026, month: 11 });
  }

  function test_same_day() {
    const cell = CalendarLogic.buildMonth(2026, 11, 1)[0][1];
    verify(CalendarLogic.isSameDay(cell, new Date(2026, 11, 1, 23)));
    verify(!CalendarLogic.isSameDay(cell, new Date(2026, 11, 2)));
    verify(!CalendarLogic.isSameDay(cell, new Date(2027, 11, 1)));
  }

  function test_clock_locales() {
    const date = new Date(2026, 11, 12, 17, 8, 31);
    verify(CalendarLogic.formatClock(date, Qt.locale("en_US")).includes("5:08"));
    verify(CalendarLogic.formatClock(date, Qt.locale("pt_BR")).includes("17:08"));
    verify(!CalendarLogic.formatClock(date, Qt.locale("pt_BR")).includes(":31"));
  }
}
