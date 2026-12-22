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

function formatBarTime(date, locale, mode) {
  Date.timeZoneUpdated();
  if (mode === 1 || mode === 2) {
    return Qt.formatTime(date, "HH:mm");
  }
  return date.toLocaleTimeString(locale, locale.timeFormat(Qml.Locale.ShortFormat));
}

function formatWidgetTime(date, locale, mode, seconds) {
  Date.timeZoneUpdated();
  const suffix = seconds ? ":ss" : "";
  if (mode === "12h") {
    return Qt.formatTime(date, "h:mm" + suffix + " AP");
  }
  if (mode === "24h") {
    return Qt.formatTime(date, "HH:mm" + suffix);
  }
  let format = locale.timeFormat(Qml.Locale.ShortFormat);
  if (seconds && format.indexOf("s") === -1) {
    format = format.replace(/m+/, "$&:ss");
  }
  return date.toLocaleTimeString(locale, format);
}

function pad2(n) {
  return n < 10 ? "0" + n : String(n);
}

function patternHasSeconds(pattern) {
  return typeof pattern === "string" && /(^|[^A-Za-z])s{1,2}([^A-Za-z]|$)/.test(pattern);
}

function defaultBarPattern(locale, format, showDate, showSeconds) {
  var is12h = format === "12h";
  if (format !== "12h" && format !== "24h" && locale && typeof locale.timeFormat === "function") {
    var tf = locale.timeFormat(Qml.Locale.ShortFormat);
    is12h = /ap|a/i.test(tf);
  }
  var timePart = is12h
    ? (showSeconds ? "hh:mm:ss AP" : "hh:mm AP")
    : (showSeconds ? "HH:mm:ss" : "HH:mm");
  return showDate ? timePart + " DD/MM/YYYY" : timePart;
}

function formatCustomClock(date, pattern) {
  if (typeof pattern !== "string" || pattern.trim() === "") {
    return "";
  }
  Date.timeZoneUpdated();
  var h24 = date.getHours();
  var h12 = h24 % 12;
  if (h12 === 0) h12 = 12;
  var m = date.getMinutes();
  var s = date.getSeconds();
  var day = date.getDate();
  var mon = date.getMonth() + 1;
  var year = date.getFullYear();
  var ap = h24 < 12 ? "AM" : "PM";
  var tokens = {
    YYYY: String(year),
    yyyy: String(year),
    YY: String(year).slice(-2),
    yy: String(year).slice(-2),
    MM: pad2(mon),
    M: String(mon),
    DD: pad2(day),
    dd: pad2(day),
    D: String(day),
    d: String(day),
    HH: pad2(h24),
    H: String(h24),
    hh: pad2(h12),
    h: String(h12),
    mm: pad2(m),
    m: String(m),
    ss: pad2(s),
    s: String(s),
    AP: ap,
    A: ap,
    ap: ap.toLowerCase(),
    a: ap.toLowerCase()
  };
  return pattern.replace(/YYYY|yyyy|YY|yy|MM|M|DD|dd|D|d|HH|H|hh|h|mm|m|ss|s|AP|ap|A|a/g, function (tok) {
    return tokens[tok];
  });
}

function formatBarDate(date, locale, mode) {
  Date.timeZoneUpdated();
  if (mode === 1) {
    return Qt.formatDate(date, "dd/MM/yyyy");
  }
  if (mode === 2) {
    return Qt.formatDate(date, "yyyy-MM-dd");
  }
  const weekday = date.toLocaleDateString(locale, "ddd");
  const month = date.toLocaleDateString(locale, "MMM");
  return weekday + ", " + month + " " + date.getDate();
}

function twoLetterDayName(locale, dayIndex) {
  const names = [];
  for (let i = 0; i < 7; i++) {
    names.push(locale.standaloneDayName(i, Qml.Locale.ShortFormat).slice(0, 2));
  }
  const seen = {};
  let colliding = false;
  for (const name of names) {
    if (seen[name]) {
      colliding = true;
      break;
    }
    seen[name] = true;
  }
  const full = locale.standaloneDayName(dayIndex, Qml.Locale.ShortFormat);
  return colliding ? full.slice(0, 3) : full.slice(0, 2);
}

function isoWeek(date) {
  const d = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()));
  const dayNum = d.getUTCDay() || 7;
  d.setUTCDate(d.getUTCDate() + 4 - dayNum);
  const yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1));
  return Math.ceil((((d - yearStart) / 86400000) + 1) / 7);
}

function dayOfYear(date) {
  const start = new Date(Date.UTC(date.getFullYear(), 0, 0));
  const current = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()));
  return Math.floor((current - start) / 86400000);
}
