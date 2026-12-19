import QtQuick
import Quickshell
import "lib/calendar.js" as CalendarLogic

// Desktop Clock card at the Paper position: title, decorative moon icon,
// the time in a large mono face and the long date below it.
WidgetCard {
  id: root

  title: qsTr("Clock")
  iconName: "moon"
  width: 320
  height: 172

  SystemClock {
    id: clock

    precision: SystemClock.Minutes
  }

  readonly property string timeText: CalendarLogic.formatBarTime(clock.date, Qt.locale(), 0)
  readonly property string dateText: {
    const locale = Qt.locale();
    const day = locale.standaloneDayName(clock.date.getDay(), Locale.LongFormat);
    const month = locale.standaloneMonthName(clock.date.getMonth(), Locale.LongFormat);
    return day + ", " + month + " " + clock.date.getDate();
  }

  Column {
    width: parent.width
    topPadding: 14
    spacing: 10

    Text {
      width: parent.width
      color: Theme.foreground
      font.family: "JetBrains Mono"
      font.pixelSize: 44
      font.weight: Font.Medium
      text: root.timeText
      Accessible.role: Accessible.StaticText
      Accessible.name: root.timeText
    }

    Text {
      width: parent.width
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      text: root.dateText
      elide: Text.ElideRight
      Accessible.role: Accessible.StaticText
      Accessible.name: root.dateText
    }
  }
}
