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

  function test_bar_time_en_us() {
    const date = new Date(2026, 11, 12, 15, 42);
    const text = CalendarLogic.formatBarTime(date, Qt.locale("en_US")).replace(/[\u202F\u00A0]/g, " ");
    compare(text, "3:42 PM");
  }

  function test_bar_time_pt_br() {
    const date = new Date(2026, 11, 12, 15, 42);
    const text = CalendarLogic.formatBarTime(date, Qt.locale("pt_BR")).replace(/[\u202F\u00A0]/g, " ");
    compare(text, "15:42");
  }

  function test_widget_time_formats() {
    const date = new Date(2026, 11, 12, 15, 42, 7);
    compare(CalendarLogic.formatWidgetTime(date, Qt.locale("en_US"), "24h", true), "15:42:07");
    compare(CalendarLogic.formatWidgetTime(date, Qt.locale("pt_BR"), "12h", false), "3:42 PM");
    compare(CalendarLogic.formatWidgetTime(date, Qt.locale("en_US"), "12h", true), "3:42:07 PM");
    compare(CalendarLogic.formatWidgetTime(date, Qt.locale("pt_BR"), "auto", true), "15:42:07");
    compare(CalendarLogic.formatWidgetTime(new Date(2026, 11, 12, 0, 5), Qt.locale("en_US"), "12h", false), "12:05 AM");
  }

  function test_bar_date_en_us() {
    const date = new Date(2026, 11, 12, 15, 42);
    compare(CalendarLogic.formatBarDate(date, Qt.locale("en_US")), "Sat, Dec 12");
    compare(CalendarLogic.formatBarTime(date, Qt.locale("en_US"), 1), "15:42");
    compare(CalendarLogic.formatBarDate(date, Qt.locale("en_US"), 1), "12/12/2026");
    compare(CalendarLogic.formatBarDate(date, Qt.locale("en_US"), 2), "2026-12-12");
  }

  function test_two_letter_day_name() {
    compare(CalendarLogic.twoLetterDayName(Qt.locale("en_US"), 0), "Su");
    compare(CalendarLogic.twoLetterDayName(Qt.locale("en_US"), 1), "Mo");
  }

  function test_two_letter_day_name_collision() {
    const locale = Qt.locale("pt_BR");
    const names = [];
    for (let i = 0; i < 7; i++) {
      names.push(CalendarLogic.twoLetterDayName(locale, i));
    }
    for (const name of names) {
      compare(name.length, 3);
    }
  }

  function test_iso_week_and_day_of_year() {
    const dec12 = new Date(2026, 11, 12, 12);
    compare(CalendarLogic.isoWeek(dec12), 50);
    compare(CalendarLogic.dayOfYear(dec12), 346);

    const jan1 = new Date(2026, 0, 1, 12);
    compare(CalendarLogic.isoWeek(jan1), 1);
    compare(CalendarLogic.dayOfYear(jan1), 1);
  }

  function test_custom_clock_format_tokens() {
    const dt = new Date(2026, 11, 22, 16, 7, 5);
    compare(CalendarLogic.formatCustomClock(dt, "HH:mm DD/MM/YYYY"), "16:07 22/12/2026");
    compare(CalendarLogic.formatCustomClock(dt, "hh:mm:ss"), "04:07:05");
    compare(CalendarLogic.formatCustomClock(dt, "DD/MM/YY"), "22/12/26");
    compare(CalendarLogic.formatCustomClock(dt, ""), "");
    verify(CalendarLogic.patternHasSeconds("HH:mm:ss"));
    verify(!CalendarLogic.patternHasSeconds("HH:mm DD/MM/YYYY"));
  }
}
