import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "lib/weather.js" as WeatherLogic
import "ui" as Ui

// Compact 276 by 98 weather card for the Overview.
Rectangle {
  id: root

  signal openWeather

  width: 276
  height: 98
  radius: 12
  color: Theme.elevated
  border.width: 1
  border.color: cardFocus.hovered ? Theme.mutedForeground : (cardFocus.visualFocus ? Theme.primary : Theme.border)

  Accessible.role: Accessible.Button
  Accessible.name: qsTr("Weather")
  Accessible.description: {
    if (Weather.state !== "ready" || !Weather.data) {
      return qsTr("Weather");
    }
    return WeatherLogic.formatTemperature(Weather.data.current.temperature) + " " + WeatherLogic.conditionShort(Weather.data.current.code);
  }

  Controls.AbstractButton {
    id: cardFocus
    anchors.fill: parent
    hoverEnabled: true
    Accessible.ignored: true

    HoverHandler {
      cursorShape: Qt.PointingHandCursor
    }
    onClicked: {
      if (Weather.state === "ready") {
        root.openWeather();
      }
    }
    Keys.onPressed: event => {
      if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) && Weather.state === "ready") {
        root.openWeather();
        event.accepted = true;
      }
    }
    background: Item {}
    contentItem: Item {}
  }

  Behavior on border.color {
    enabled: Motion.speed("popover") !== 0
    ColorAnimation {
      duration: Motion.duration(Motion.fadeMs, "popover")
    }
  }

  Behavior on opacity {
    enabled: Motion.speed("popover") !== 0
    NumberAnimation {
      duration: Motion.duration(Motion.fadeMs, "popover")
    }
  }

  Component.onCompleted: {
    if (Motion.speed("popover") !== 0) {
      opacity = 0;
      enterAnim.restart();
    }
  }

  SequentialAnimation {
    id: enterAnim
    PauseAnimation {
      duration: Motion.stagger(1, Motion.cascadeStepMs, "popover")
    }
    NumberAnimation {
      target: root
      property: "opacity"
      to: 1
      duration: Motion.duration(Motion.popoverEnterMs, "popover")
    }
  }

  // Ready state
  RowLayout {
    visible: Weather.state === "ready" && Weather.data !== null
    anchors.fill: parent
    anchors.margins: 14
    spacing: 12

    Ui.Icon {
      Layout.alignment: Qt.AlignVCenter
      width: 28
      height: 28
      name: Weather.data ? WeatherLogic.iconName(Weather.data.current.code, Weather.data.current.isDay) : "cloud"
      tint: Theme.foreground
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 2

      Text {
        color: Theme.foreground
        font.family: "JetBrains Mono"
        font.pixelSize: 20
        text: Weather.data ? WeatherLogic.formatTemperature(Weather.data.current.temperature) + WeatherLogic.unitLabels(Config.weatherUnits).temperature : "--"
      }

      Text {
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        elide: Text.ElideRight
        text: Weather.data ? WeatherLogic.conditionShort(Weather.data.current.code) + " · " + WeatherLogic.locationLabel(Config.weatherLocation) : ""
      }
    }
  }

  // Unconfigured state
  RowLayout {
    visible: Weather.state === "unconfigured"
    anchors.centerIn: parent
    spacing: 12

    Ui.Icon {
      name: "map-pin"
      tint: Theme.mutedForeground
    }

    ColumnLayout {
      spacing: 2
      Text {
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 13
        text: qsTr("No location set")
      }
      Text {
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("Set weather.latitude in config.json")
      }
    }
  }

  // Loading skeleton
  RowLayout {
    visible: Weather.state === "loading"
    anchors.fill: parent
    anchors.margins: 14
    spacing: 12
    opacity: pulseValue

    property real pulseValue: 0.7

    Rectangle {
      width: 28
      height: 28
      radius: 6
      color: Theme.border
    }
    ColumnLayout {
      spacing: 6
      Rectangle {
        width: 80
        height: 20
        radius: 4
        color: Theme.border
      }
      Rectangle {
        width: 140
        height: 12
        radius: 4
        color: Theme.border
      }
    }

    NumberAnimation on pulseValue {
      id: pulse
      from: 0.4
      to: 1
      duration: Motion.duration(Motion.pulseMs, "popover")
      loops: Animation.Infinite
      running: parent.visible && Motion.speed("popover") !== 0
    }
  }

  // Error state
  RowLayout {
    visible: Weather.state === "error"
    anchors.centerIn: parent
    spacing: 12

    Ui.Icon {
      name: "cloud-off"
      tint: Theme.mutedForeground
    }

    Text {
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 13
      text: qsTr("Weather unavailable")
    }

    Ui.PanelPill {
      label: qsTr("Retry")
      onClicked: Weather.retry()
    }
  }
}
