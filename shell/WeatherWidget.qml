import QtQuick
import QtQuick.Layouts
import "lib/weather.js" as WeatherLogic
import "lib/widgetlimits.js" as WidgetLimits
import "lib/widgets.js" as WidgetsLogic
import "ui" as Ui

// Desktop Weather card at the Paper position: temperature, condition,
// location and high/low values. Registers weather demand only while it
// is visible and releases it when hidden.
WidgetCard {
  id: root

  title: qsTr("Weather")
  iconName: "cloud-sun"
  anchors.fill: parent

  readonly property var display: Config.widgetSettings.weather
  readonly property var units: WeatherLogic.unitLabels(root.display.units === "auto" ? Weather.dataUnits : root.display.units)
  readonly property var current: Weather.data !== null && Weather.data !== undefined ? Weather.data.current : null
  readonly property var hours: Weather.data !== null && Weather.data !== undefined && Array.isArray(Weather.data.hours) ? Weather.data.hours : []
  readonly property bool hasData: root.current !== null && root.current !== undefined
  readonly property bool failedWithoutData: !root.hasData && (Weather.state === "error" || Weather.refreshFailed)

  function highTemp(): var {
    var high = root.hasData ? root.current.temperature : null;
    for (var i = 0; i < root.hours.length; i++) {
      if (root.hours[i] && typeof root.hours[i].temperature === "number" && isFinite(root.hours[i].temperature)) {
        if (high === null || root.hours[i].temperature > high) {
          high = root.hours[i].temperature;
        }
      }
    }
    return high;
  }

  function lowTemp(): var {
    var low = root.hasData ? root.current.temperature : null;
    for (var j = 0; j < root.hours.length; j++) {
      if (root.hours[j] && typeof root.hours[j].temperature === "number" && isFinite(root.hours[j].temperature)) {
        if (low === null || root.hours[j].temperature < low) {
          low = root.hours[j].temperature;
        }
      }
    }
    return low;
  }

  function tempLabel(value: var): string {
    if (typeof value !== "number" || !isFinite(value)) {
      return "--";
    }
    return WeatherLogic.formatDegrees(WeatherLogic.convertTemperature(value, Weather.dataUnits, root.display.units)) + " " + root.units.temperature;
  }

  function demand(on: bool): void {
    Weather.setPanelOpen(on);
  }

  onVisibleChanged: {
    demand(visible);
  }

  Component.onCompleted: {
    if (visible) {
      demand(true);
    }
  }

  Component.onDestruction: {
    demand(false);
  }

  Column {
    width: parent.width
    height: parent.height
    spacing: 12
    visible: Weather.state === "ready" && root.hasData

    RowLayout {
      width: parent.width
      height: Math.max(0, parent.height - (rangeRow.visible ? rangeRow.implicitHeight + parent.spacing : 0))
      spacing: 12

      Text {
        Layout.alignment: Qt.AlignVCenter
        Layout.maximumWidth: details.visible ? Math.max(0, parent.width * 0.62) : parent.width
        Layout.maximumHeight: parent.height
        color: Theme.foreground
        font.family: "JetBrains Mono"
        font.pixelSize: WidgetLimits.responsiveFontSize(
          root.display.fontSize, Layout.maximumWidth * root.contentScale, parent.height * root.contentScale,
          (WidgetsLogic.DEFAULT_LAYOUT.weather.width - 32) * (details.visible ? 0.62 : 1),
          WidgetsLogic.DEFAULT_LAYOUT.weather.height - 32
            - (rangeRow.visible ? rangeRow.implicitHeight + 12 : 0))
        fontSizeMode: Text.Fit
        minimumPixelSize: 12
        font.weight: Font.Medium
        text: root.hasData ? root.tempLabel(root.current.temperature) : "--"
        Accessible.role: Accessible.StaticText
        Accessible.name: root.hasData ? root.tempLabel(root.current.temperature) : ""
      }

      Column {
        id: details

        visible: root.display.showCondition || root.display.showLocation
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        spacing: 2

        Text {
          visible: root.display.showCondition
          width: parent.width
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 12
          font.weight: Font.Medium
          text: root.hasData ? WeatherLogic.conditionText(root.current.code) : ""
          elide: Text.ElideRight
          Accessible.role: Accessible.StaticText
          Accessible.name: root.hasData ? WeatherLogic.conditionText(root.current.code) : ""
        }

        Text {
          visible: root.display.showLocation
          width: parent.width
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: root.hasData ? WeatherLogic.locationLabel(Config.weatherLocation) : ""
          elide: Text.ElideRight
          Accessible.role: Accessible.StaticText
          Accessible.name: root.hasData ? WeatherLogic.locationLabel(Config.weatherLocation) : ""
        }
      }
    }

    Row {
      id: rangeRow

      visible: root.display.showRange
      width: parent.width
      spacing: 16

      Text {
        color: Theme.mutedForeground
        font.family: "JetBrains Mono"
        font.pixelSize: 12
        text: root.hasData ? qsTr("High %1").arg(root.tempLabel(root.highTemp())) : ""
        Accessible.role: Accessible.StaticText
        Accessible.name: text
      }

      Text {
        color: Theme.mutedForeground
        font.family: "JetBrains Mono"
        font.pixelSize: 12
        text: root.hasData ? qsTr("Low %1").arg(root.tempLabel(root.lowTemp())) : ""
        Accessible.role: Accessible.StaticText
        Accessible.name: text
      }
    }
  }

  Text {
    width: parent.width
    color: Theme.mutedForeground
    font.family: "Inter"
    font.pixelSize: 12
    wrapMode: Text.WordWrap
    visible: Weather.state === "unconfigured"
    text: qsTr("Set a weather location")
    Accessible.role: Accessible.StaticText
    Accessible.name: qsTr("Set a weather location")
  }

  Text {
    width: parent.width
    color: Theme.mutedForeground
    font.family: "Inter"
    font.pixelSize: 12
    wrapMode: Text.WordWrap
    visible: root.failedWithoutData
    text: qsTr("Weather unavailable")
    Accessible.role: Accessible.StaticText
    Accessible.name: qsTr("Weather unavailable")
  }
}
