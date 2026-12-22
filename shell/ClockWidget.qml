import QtQuick
import Quickshell
import "lib/calendar.js" as CalendarLogic
import "lib/widgetlimits.js" as WidgetLimits
import "lib/widgets.js" as WidgetsLogic

// Desktop Clock card at the Paper position: title, decorative moon icon,
// the time in a large mono face and the long date below it.
WidgetCard {
  id: root

  title: qsTr("Clock")
  iconName: "moon"
  anchors.fill: parent

  readonly property var display: Config.widgetSettings.clock

  SystemClock {
    id: clock

    precision: root.display.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
  }

  readonly property string timeText: CalendarLogic.formatWidgetTime(clock.date, Qt.locale(), root.display.format, root.display.showSeconds)
  readonly property string dateText: {
    const locale = Qt.locale();
    const day = locale.standaloneDayName(clock.date.getDay(), Locale.LongFormat);
    const month = locale.standaloneMonthName(clock.date.getMonth(), Locale.LongFormat);
    return day + ", " + month + " " + clock.date.getDate();
  }

  Column {
    width: parent.width
    height: parent.height
    spacing: 10

    Text {
      width: parent.width
      height: Math.max(0, parent.height - (dateLabel.visible ? dateLabel.implicitHeight + parent.spacing : 0))
      color: Theme.foreground
      font.family: "JetBrains Mono"
      font.pixelSize: WidgetLimits.responsiveFontSize(
        root.display.fontSize, width * root.contentScale, height * root.contentScale,
        WidgetsLogic.DEFAULT_LAYOUT.clock.width - 32,
        WidgetsLogic.DEFAULT_LAYOUT.clock.height - 32
          - (dateLabel.visible ? dateLabel.implicitHeight + parent.spacing : 0))
      fontSizeMode: Text.Fit
      minimumPixelSize: 12
      font.weight: Font.Medium
      text: root.timeText
      Accessible.role: Accessible.StaticText
      Accessible.name: root.timeText
    }

    Text {
      id: dateLabel

      visible: root.display.showDate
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
