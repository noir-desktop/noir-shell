import QtQuick
import QtQuick.Layouts
import "lib/weather.js" as WeatherLogic
import "ui" as Ui

// Desktop Weather card at the Paper position: temperature, condition,
// location and high/low values. Registers weather demand only while it
// is visible and releases it when hidden.
WidgetCard {
  id: root

  title: qsTr("Weather")
  iconName: "cloud-sun"
  width: 320
  height: 150

  readonly property var units: WeatherLogic.unitLabels(Config.weatherUnits)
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
    return WeatherLogic.formatDegrees(value) + " " + root.units.temperature;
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
    topPadding: 4
    spacing: 12
    visible: Weather.state === "ready" && root.hasData

    RowLayout {
      width: parent.width
      spacing: 12

      Text {
        Layout.alignment: Qt.AlignVCenter
        color: Theme.foreground
        font.family: "JetBrains Mono"
        font.pixelSize: 32
        font.weight: Font.Medium
        text: root.hasData ? root.tempLabel(root.current.temperature) : "--"
        Accessible.role: Accessible.StaticText
        Accessible.name: root.hasData ? root.tempLabel(root.current.temperature) : ""
      }

      Column {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        spacing: 2

        Text {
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
