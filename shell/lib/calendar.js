.pragma library
.import QtQml 2.15 as Qml

function calendarDate(year, month, day) {
  // Set the full year explicitly so years 0 through 99 are not mapped to the 1900s.
  const date = new Date(2000, 0, 1, 12);
  date.setFullYear(year, month, day);
  return date;
}

function buildMonth(year, month, firstDayOfWeek) {
  const first = calendarDate(year, month, 1);
  const leadingDays = (first.getDay() - firstDayOfWeek + 7) % 7;
  return Array.from({ length: 6 }, (_, row) =>
    Array.from({ length: 7 }, (_, column) => {
      const date = calendarDate(year, month, 1 - leadingDays + row * 7 + column);
      return {
        year: date.getFullYear(),
        month: date.getMonth(),
        day: date.getDate(),
        inMonth: date.getMonth() === month
      };
    })
  );
}

function shiftMonth(year, month, offset) {
  const date = calendarDate(year, month + offset, 1);
  return { year: date.getFullYear(), month: date.getMonth() };
}

function isSameDay(cell, date) {
  return cell.year === date.getFullYear()
    && cell.month === date.getMonth()
    && cell.day === date.getDate();
}

function formatClock(date, locale) {
  Date.timeZoneUpdated();
  const day = date.toLocaleDateString(locale, "ddd dd MMM");
  const time = date.toLocaleTimeString(locale, locale.timeFormat(Qml.Locale.ShortFormat));
  return day + "  " + time;
}
