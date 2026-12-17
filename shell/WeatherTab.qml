import QtQuick
import QtQuick.Layouts
import "lib/weather.js" as WeatherLogic
import "ui" as Ui

// Compact weather card: current conditions on top and four consecutive
// hourly slots below. No stats grid.
ColumnLayout {
  id: root

  width: 344
  spacing: 8

  readonly property var units: WeatherLogic.unitLabels(Config.weatherUnits)

  property string prevState: "unconfigured"

  function playReveal(): void {
    if (Motion.speed("popover") === 0) {
      contentColumn.opacity = 1;
      contentTranslate.y = 0;
      return;
    }
    contentColumn.opacity = 0;
    contentTranslate.y = 8;
    revealAnim.restart();
  }

  Component.onCompleted: {
    root.prevState = Weather.state;
    if (Weather.state === "ready" && Weather.data !== null) {
      playReveal();
    }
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

  ParallelAnimation {
    id: revealAnim
    Ui.EaseNumber {
      target: contentColumn
      property: "opacity"
      from: 0
      to: 1
      kind: "enter"
      surface: "popover"
    }
    Ui.EaseNumber {
      target: contentTranslate
      property: "y"
      from: 8
      to: 0
      kind: "enter"
      surface: "popover"
    }
  }

  // Ready state
  ColumnLayout {
    id: contentColumn
    visible: Weather.state === "ready" && Weather.data !== null
    Layout.fillWidth: true
    spacing: 8
    transform: Translate {
      id: contentTranslate
      y: 0
    }

    Rectangle {
      Layout.fillWidth: true
      height: 132
      radius: Ui.Tokens.radiusCard
      color: Theme.elevated
      border.width: 1
      border.color: Theme.border
      Accessible.role: Accessible.StaticText
      Accessible.name: qsTr("Current weather")
      Accessible.description: Weather.data ? WeatherLogic.formatTemperature(Weather.data.current.temperature) + " " + WeatherLogic.conditionText(Weather.data.current.code) : ""

      RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        anchors.topMargin: 16
        anchors.bottomMargin: 16
        spacing: 14

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 4
          Text {
            color: Theme.foreground
            font.family: "JetBrains Mono"
            font.pixelSize: 44
            text: Weather.data ? WeatherLogic.formatDegrees(Weather.data.current.temperature) + root.units.temperature : "--"
          }
          Text {
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            elide: Text.ElideRight
            text: Weather.data ? WeatherLogic.conditionText(Weather.data.current.code) + " · " + WeatherLogic.locationLabel(Config.weatherLocation) : ""
          }
        }

        Ui.Icon {
          Layout.alignment: Qt.AlignVCenter
          Layout.preferredWidth: 72
          Layout.preferredHeight: 72
          name: Weather.data ? WeatherLogic.iconName(Weather.data.current.code, Weather.data.current.isDay) : "cloud"
          tint: Theme.foreground
        }
      }
    }

    Rectangle {
      Layout.fillWidth: true
      height: 116
      radius: Ui.Tokens.radiusCard
      color: Theme.elevated
      border.width: 1
      border.color: Theme.border

      RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        anchors.topMargin: 16
        anchors.bottomMargin: 16
        spacing: 8

        Repeater {
          model: Weather.data ? Weather.data.hours : []

          ColumnLayout {
            required property var modelData
            Layout.preferredWidth: 70
            spacing: 8
            Accessible.role: Accessible.StaticText
            Accessible.name: modelData.temperature !== null ? modelData.time + ", " + modelData.temperature + "°, " + WeatherLogic.conditionText(modelData.code) : modelData.time

            Text {
              Layout.alignment: Qt.AlignHCenter
              color: Theme.mutedForeground
              font.family: "JetBrains Mono"
              font.pixelSize: 12
              text: modelData.time
            }
            Ui.Icon {
              Layout.alignment: Qt.AlignHCenter
              Layout.preferredWidth: 24
              Layout.preferredHeight: 24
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
    height: 240
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    ColumnLayout {
      anchors.centerIn: parent
      spacing: 8
      Ui.Icon {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: 28
        Layout.preferredHeight: 28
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

  // Loading skeleton
  ColumnLayout {
    visible: Weather.state === "loading"
    spacing: 8
    opacity: pulseValue

    property real pulseValue: 0.7

    Rectangle {
      Layout.preferredWidth: 344
      height: 132
      radius: 12
      color: Theme.border
    }

    Rectangle {
      Layout.preferredWidth: 344
      height: 116
      radius: 12
      color: Theme.border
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
    height: 240
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    ColumnLayout {
      anchors.centerIn: parent
      spacing: 8
      Ui.Icon {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: 28
        Layout.preferredHeight: 28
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
}
