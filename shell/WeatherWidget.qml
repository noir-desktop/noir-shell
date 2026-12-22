pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "lib/weather.js" as WeatherLogic
import "lib/widgetlimits.js" as WidgetLimits
import "lib/widgets.js" as WidgetsLogic
import "ui" as Ui

// Desktop Weather widget: current weather card and, when enabled, a
// separate hourly forecast card below it (matching WeatherTab and the
// two-card layout without nested card chrome).
Item {
  id: root

  property string title: qsTr("Weather")
  property string iconName: "cloud-sun"
  property var cardStyle: WidgetLimits.STYLE_DEFAULTS
  property string cardId: "weather"
  anchors.fill: parent

  readonly property string bgMode: root.cardStyle && root.cardStyle.background
    ? root.cardStyle.background : "solid"
  readonly property real bgOpacity: root.cardStyle && typeof root.cardStyle.opacity === "number"
    ? root.cardStyle.opacity : 0.6
  readonly property real contentScale: root.cardStyle && typeof root.cardStyle.scale === "number"
    ? root.cardStyle.scale : 1
  readonly property color cardFill: root.bgMode === "none"
    ? "transparent"
    : (root.bgMode === "translucent" ? Qt.alpha(Theme.elevated, root.bgOpacity) : Theme.elevated)
  readonly property int cardBorderWidth: root.bgMode === "none" ? 0 : 1

  readonly property var display: Config.widgetSettings.weather
  readonly property var units: WeatherLogic.unitLabels(root.display.units === "auto" ? Weather.dataUnits : root.display.units)
  readonly property var current: Weather.data !== null && Weather.data !== undefined ? Weather.data.current : null
  readonly property var hours: Weather.data !== null && Weather.data !== undefined && Array.isArray(Weather.data.hours) ? Weather.data.hours : []
  readonly property bool hasData: root.current !== null && root.current !== undefined
  readonly property bool failedWithoutData: !root.hasData && (Weather.state === "error" || Weather.refreshFailed)

  Accessible.role: Accessible.Grouping
  Accessible.name: root.title

  function highTemp(): var {
    let high = root.hasData ? root.current.temperature : null;
    for (let i = 0; i < root.hours.length; i++) {
      if (root.hours[i] && typeof root.hours[i].temperature === "number" && isFinite(root.hours[i].temperature)) {
        if (high === null || root.hours[i].temperature > high) {
          high = root.hours[i].temperature;
        }
      }
    }
    return high;
  }

  function lowTemp(): var {
    let low = root.hasData ? root.current.temperature : null;
    for (let j = 0; j < root.hours.length; j++) {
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

  onVisibleChanged: demand(visible)
  Component.onCompleted: {
    if (visible) {
      demand(true);
    }
  }
  Component.onDestruction: demand(false)

  ColumnLayout {
    anchors.fill: parent
    spacing: 8

    // Primary card: current temperature, condition, location, High/Low, and icon.
    Rectangle {
      id: topCard

      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.minimumHeight: 64
      radius: Ui.Tokens.radiusCard
      color: root.cardFill
      border.width: root.cardBorderWidth
      border.color: Theme.border
      clip: true

      ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 6
        visible: Weather.state === "ready" && root.hasData

        RowLayout {
          Layout.fillWidth: true
          Layout.fillHeight: true
          spacing: 12

          ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
              Layout.fillWidth: true
              color: Theme.foreground
              font.family: "JetBrains Mono"
              font.pixelSize: Math.max(36, Math.round(root.display.fontSize * 1.25 * root.contentScale))
              fontSizeMode: Text.HorizontalFit
              minimumPixelSize: 20
              font.weight: Font.Medium
              text: root.hasData ? root.tempLabel(root.current.temperature) : "--"
              Accessible.role: Accessible.StaticText
              Accessible.name: root.hasData ? root.tempLabel(root.current.temperature) : ""
            }

            RowLayout {
              Layout.fillWidth: true
              visible: root.display.showCondition || root.display.showLocation
              spacing: 4

              Text {
                Layout.fillWidth: true
                color: Theme.mutedForeground
                font.family: "Inter"
                font.pixelSize: 12
                font.weight: Font.Medium
                elide: Text.ElideRight
                text: {
                  if (!root.hasData) return "";
                  const parts = [];
                  if (root.display.showCondition) {
                    parts.push(WeatherLogic.conditionText(root.current.code));
                  }
                  if (root.display.showLocation) {
                    parts.push(WeatherLogic.locationLabel(Config.weatherLocation));
                  }
                  return parts.join(" · ");
                }
                Accessible.role: Accessible.StaticText
                Accessible.name: text
              }
            }
          }

          Ui.Icon {
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: 44
            Layout.preferredHeight: 44
            name: root.hasData ? WeatherLogic.iconName(root.current.code, root.current.isDay) : "cloud"
            tint: Theme.foreground
          }
        }

        Row {
          id: rangeRow

          visible: root.display.showRange
          Layout.fillWidth: true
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
        anchors.centerIn: parent
        width: parent.width - 32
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
        anchors.centerIn: parent
        width: parent.width - 32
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

    // Separate second card for the hourly forecast.
    Rectangle {
      id: hourlyCard

      visible: Weather.state === "ready" && root.hasData && root.display.showHourly === true && root.hours.length > 0
      Layout.fillWidth: true
      Layout.preferredHeight: 88
      radius: Ui.Tokens.radiusCard
      color: root.cardFill
      border.width: root.cardBorderWidth
      border.color: Theme.border
      clip: true

      RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.topMargin: 10
        anchors.bottomMargin: 10
        spacing: 4

        Repeater {
          model: root.hours

          ColumnLayout {
            id: hourCol

            required property var modelData
            Layout.fillWidth: true
            spacing: 4
            Accessible.role: Accessible.StaticText
            Accessible.name: modelData.temperature !== null
              ? modelData.time + ", " + root.tempLabel(modelData.temperature) + ", " + WeatherLogic.conditionText(modelData.code)
              : modelData.time

            Text {
              Layout.alignment: Qt.AlignHCenter
              color: Theme.mutedForeground
              font.family: "JetBrains Mono"
              font.pixelSize: 11
              text: hourCol.modelData.time
            }

            Ui.Icon {
              Layout.alignment: Qt.AlignHCenter
              Layout.preferredWidth: 18
              Layout.preferredHeight: 18
              name: WeatherLogic.iconName(hourCol.modelData.code, hourCol.modelData.isDay)
              tint: Theme.foreground
            }

            Text {
              Layout.alignment: Qt.AlignHCenter
              color: Theme.foreground
              font.family: "JetBrains Mono"
              font.pixelSize: 13
              text: hourCol.modelData.temperature !== null
                ? WeatherLogic.formatTemperature(WeatherLogic.convertTemperature(hourCol.modelData.temperature, Weather.dataUnits, root.display.units))
                : "--"
            }
          }
        }
      }
    }
  }
}
