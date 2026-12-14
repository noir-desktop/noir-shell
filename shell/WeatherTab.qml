import QtQuick
import QtQuick.Layouts
import "lib/weather.js" as WeatherLogic
import "ui" as Ui

// Full Weather tab: current conditions, four stats and six hourly slots.
ColumnLayout {
  id: root

  width: 696
  spacing: 12

  readonly property var units: WeatherLogic.unitLabels(Config.weatherUnits)

  property string prevState: "unconfigured"
  property double nowMs: Date.now()

  function playReveal(): void {
    if (Motion.speed("popover") === 0) {
      topRow.opacity = 1;
      topTranslate.y = 0;
      bottomRow.opacity = 1;
      bottomTranslate.y = 0;
      return;
    }
    topRow.opacity = 0;
    topTranslate.y = 8;
    bottomRow.opacity = 0;
    bottomTranslate.y = 8;
    revealAnim.restart();
  }

  Component.onCompleted: {
    root.prevState = Weather.state;
    if (Weather.state === "ready" && Weather.data !== null) {
      playReveal();
    }
    updateLineTimer.start();
  }

  Connections {
    target: Weather
    function onStateChanged() {
      if (Weather.state === "ready" && root.prevState !== "ready") {
        root.playReveal();
      }
      root.prevState = Weather.state;
    }
  }

  SequentialAnimation {
    id: revealAnim
    ParallelAnimation {
      NumberAnimation {
        target: topRow
        property: "opacity"
        from: 0
        to: 1
        duration: Motion.duration(Motion.popoverEnterMs, "popover")
      }
      NumberAnimation {
        target: topTranslate
        property: "y"
        from: 8
        to: 0
        duration: Motion.duration(Motion.popoverEnterMs, "popover")
      }
    }
    PauseAnimation {
      duration: Motion.stagger(0, Motion.cascadeStepMs, "popover")
    }
    ParallelAnimation {
      NumberAnimation {
        target: bottomRow
        property: "opacity"
        from: 0
        to: 1
        duration: Motion.duration(Motion.popoverEnterMs, "popover")
      }
      NumberAnimation {
        target: bottomTranslate
        property: "y"
        from: 8
        to: 0
        duration: Motion.duration(Motion.popoverEnterMs, "popover")
      }
    }
  }

  // Ready state
  RowLayout {
    id: topRow
    visible: Weather.state === "ready" && Weather.data !== null
    Layout.fillWidth: true
    spacing: 12
    transform: Translate {
      id: topTranslate
      y: 0
    }

    Rectangle {
      width: 368
      height: 149
      radius: 12
      color: Theme.elevated
      border.width: 1
      border.color: Theme.border
      Accessible.role: Accessible.StaticText
      Accessible.name: qsTr("Current weather")
      Accessible.description: Weather.data ? WeatherLogic.formatTemperature(Weather.data.current.temperature) + " " + WeatherLogic.conditionText(Weather.data.current.code) : ""

      RowLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 16

        Ui.Icon {
          Layout.alignment: Qt.AlignVCenter
          width: 56
          height: 56
          name: Weather.data ? WeatherLogic.iconName(Weather.data.current.code, Weather.data.current.isDay) : "cloud"
          tint: Theme.foreground
        }

        ColumnLayout {
          spacing: 4
          Text {
            color: Theme.foreground
            font.family: "JetBrains Mono"
            font.pixelSize: 40
            text: Weather.data ? WeatherLogic.formatTemperature(Weather.data.current.temperature) + root.units.temperature : "--"
          }
          Text {
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.DemiBold
            text: Weather.data ? WeatherLogic.conditionText(Weather.data.current.code) : ""
          }
          Text {
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            text: Weather.data ? qsTr("Feels like %1 · %2").arg(WeatherLogic.formatTemperature(Weather.data.current.feelsLike)).arg(WeatherLogic.locationLabel(Config.weatherLocation)) : ""
          }
        }
      }
    }

    Rectangle {
      width: 316
      height: 149
      radius: 12
      color: Theme.elevated
      border.width: 1
      border.color: Theme.border

      GridLayout {
        anchors.fill: parent
        anchors.margins: 16
        columns: 2
        rowSpacing: 8
        columnSpacing: 16

        Repeater {
          model: Weather.data ? [
            {label: "Humidity", value: Weather.data.current.humidity !== null ? Weather.data.current.humidity + "%" : "--"},
            {label: "Wind", value: Weather.data.current.windSpeed !== null ? Weather.data.current.windSpeed + " " + root.units.wind : "--"},
            {label: "UV index", value: Weather.data.current.uvIndex !== null ? Weather.data.current.uvIndex : "--"},
            {label: "Pressure", value: Weather.data.current.pressure !== null ? Weather.data.current.pressure + " " + root.units.pressure : "--"}
          ] : []

          ColumnLayout {
            required property var modelData
            spacing: 2
            Text {
              color: Theme.mutedForeground
              font.family: "Inter"
              font.pixelSize: 12
              text: modelData.label
            }
            Text {
              color: Theme.foreground
              font.family: "JetBrains Mono"
              font.pixelSize: 16
              text: modelData.value
            }
          }
        }
      }
    }
  }

  RowLayout {
    id: bottomRow
    visible: Weather.state === "ready" && Weather.data !== null
    Layout.fillWidth: true
    spacing: 12
    transform: Translate {
      id: bottomTranslate
      y: 0
    }

    Repeater {
      model: Weather.data ? Weather.data.hours : []

      Rectangle {
        required property var modelData
        width: 106
        height: 181
        radius: 12
        color: Theme.elevated
        border.width: 1
        border.color: Theme.border
        Accessible.role: Accessible.StaticText
        Accessible.name: modelData.temperature !== null ? modelData.time + ", " + modelData.temperature + "°, " + WeatherLogic.conditionText(modelData.code) : modelData.time

        ColumnLayout {
          anchors.centerIn: parent
          spacing: 8
          Text {
            Layout.alignment: Qt.AlignHCenter
            color: Theme.mutedForeground
            font.family: "JetBrains Mono"
            font.pixelSize: 12
            text: modelData.time
          }
          Ui.Icon {
            Layout.alignment: Qt.AlignHCenter
            width: 24
            height: 24
            name: WeatherLogic.iconName(modelData.code, modelData.isDay)
            tint: Theme.foreground
          }
          Text {
            Layout.alignment: Qt.AlignHCenter
            color: Theme.foreground
            font.family: "JetBrains Mono"
            font.pixelSize: 16
            text: modelData.temperature !== null ? WeatherLogic.formatTemperature(modelData.temperature) : "--"
          }
        }
      }
    }
  }

  // Update line
  Text {
    visible: Weather.state === "ready" && Weather.data !== null
    Layout.alignment: Qt.AlignHCenter
    color: Weather.refreshFailed ? Theme.warning : Theme.mutedForeground
    font.family: "Inter"
    font.pixelSize: 12
    text: {
      const age = WeatherLogic.ageText(Weather.lastUpdateMs, root.nowMs);
      return Weather.refreshFailed ? age + " · refresh failed" : age;
    }
  }

  Ui.PanelPill {
    visible: Weather.state === "ready" && Weather.refreshFailed
    Layout.alignment: Qt.AlignHCenter
    label: qsTr("Retry")
    onClicked: Weather.retry()
  }

  // Unconfigured
  Rectangle {
    visible: Weather.state === "unconfigured"
    Layout.fillWidth: true
    height: 300
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    ColumnLayout {
      anchors.centerIn: parent
      spacing: 8
      Ui.Icon {
        Layout.alignment: Qt.AlignHCenter
        width: 28
        height: 28
        name: "map-pin"
        tint: Theme.mutedForeground
      }
      Text {
        Layout.alignment: Qt.AlignHCenter
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 13
        text: qsTr("No location set")
      }
      Text {
        Layout.alignment: Qt.AlignHCenter
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("Add weather.latitude and weather.longitude to config.json")
      }
    }
  }

  // Loading skeletons
  ColumnLayout {
    visible: Weather.state === "loading"
    spacing: 12
    opacity: pulseValue

    property real pulseValue: 0.7

    RowLayout {
      spacing: 12
      Rectangle {
        width: 368
        height: 149
        radius: 12
        color: Theme.border
      }
      Rectangle {
        width: 316
        height: 149
        radius: 12
        color: Theme.border
      }
    }

    RowLayout {
      spacing: 12
      Repeater {
        model: 6
        Rectangle {
          width: 106
          height: 181
          radius: 12
          color: Theme.border
        }
      }
    }

    NumberAnimation on pulseValue {
      from: 0.4
      to: 1
      duration: Motion.duration(Motion.pulseMs, "popover")
      loops: Animation.Infinite
      running: parent.visible && Motion.speed("popover") !== 0
    }
  }

  // Error
  Rectangle {
    visible: Weather.state === "error"
    Layout.fillWidth: true
    height: 300
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    ColumnLayout {
      anchors.centerIn: parent
      spacing: 8
      Ui.Icon {
        Layout.alignment: Qt.AlignHCenter
        width: 28
        height: 28
        name: "cloud-off"
        tint: Theme.mutedForeground
      }
      Text {
        Layout.alignment: Qt.AlignHCenter
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 13
        text: qsTr("Weather unavailable")
      }
      Ui.PanelPill {
        Layout.alignment: Qt.AlignHCenter
        label: qsTr("Retry")
        onClicked: Weather.retry()
      }
    }
  }

  Timer {
    id: updateLineTimer
    interval: 60000
    repeat: true
    onTriggered: root.nowMs = Date.now()
  }
}
