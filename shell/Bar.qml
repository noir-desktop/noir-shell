import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "lib/audio.js" as AudioLogic
import "lib/calendar.js" as CalendarLogic

// Bottom bar for one screen. It reserves its height through the layer-shell
// exclusive zone (F1). Every later row adds its item to one group and one
// child Region to the input mask.
PanelWindow {
  id: bar

  required property var modelData

  readonly property bool topEdge: Quickshell.env("NOIR_SHELL_BAR_EDGE") === "top"

  screen: modelData
  anchors {
    left: true
    right: true
    top: bar.topEdge
    bottom: !bar.topEdge
  }
  implicitHeight: Config.barHeight
  exclusiveZone: Config.barHeight
  color: "transparent"
  WlrLayershell.namespace: "noir-shell-bar"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
  // Every new interactive item adds one child Region.
  mask: Region {
    id: inputMask

    Region {
      item: launcherItem
    }
    Region {
      item: audioItem
    }
    Region {
      item: clockItem
    }
  }

  readonly property real glassAlpha: 0.5

  Component.onCompleted: {
    console.log("noir-shell: bar on " + modelData.name + " height=" + bar.implicitHeight + " zone=" + bar.exclusiveZone);
    console.log("noir-shell: bar surface blur=" + Config.barBlur + " alpha=" + (Config.barBlur ? glassAlpha : 1) + " namespace=noir-shell-bar");
    console.log("noir-shell: input regions " + inputMask.regions.length);
    console.log("noir-shell: clock " + clockItem.text);
  }

  Rectangle {
    id: strip

    anchors.fill: parent
    color: Config.barBlur ? Qt.alpha(Theme.background, glassAlpha) : Theme.background
  }

  Rectangle {
    id: topBorder

    anchors.top: bar.topEdge ? undefined : parent.top
    anchors.bottom: bar.topEdge ? parent.bottom : undefined
    anchors.left: parent.left
    anchors.right: parent.right
    height: 1
    color: Theme.border
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  property bool launcherError: false
  property bool audioSettingsError: false

  Connections {
    target: Launcher
    function onFailed(program: string): void {
      bar.launcherError = true;
      errorClearTimer.restart();
    }
    function onSucceeded(): void {
      bar.launcherError = false;
    }
  }

  Connections {
    target: Audio
    function onSettingsFailed(program: string): void {
      bar.audioSettingsError = true;
      audioErrorClearTimer.restart();
    }
    function onSettingsSucceeded(): void {
      bar.audioSettingsError = false;
    }
  }

  Timer {
    id: errorClearTimer

    interval: 2000
    repeat: false
    onTriggered: bar.launcherError = false
  }

  Timer {
    id: audioErrorClearTimer

    interval: 3000
    repeat: false
    onTriggered: bar.audioSettingsError = false
  }

  RowLayout {
    id: leftGroup

    anchors.left: parent.left
    anchors.leftMargin: 8
    anchors.verticalCenter: parent.verticalCenter
    height: parent.height
    spacing: 12

    BarItem {
      id: launcherItem

      Layout.preferredWidth: 28
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignVCenter
      iconName: "layout-grid"
      accent: true
      error: bar.launcherError
      accessibleName: "Launcher"
      Accessible.description: bar.launcherError ? qsTr("The launcher could not start") : qsTr("Open the launcher")
      onClicked: Launcher.run()
    }
  }

  RowLayout {
    id: centerGroup

    anchors.centerIn: parent
    height: parent.height
    spacing: 12
  }

  RowLayout {
    id: rightGroup

    anchors.right: parent.right
    anchors.rightMargin: 8
    anchors.verticalCenter: parent.verticalCenter
    height: parent.height
    spacing: 12

    BarItem {
      id: audioItem

      property real wheelDelta: 0

      Layout.preferredWidth: 32
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignVCenter
      iconName: Audio.available ? AudioLogic.iconName(Audio.volume, Audio.muted) : "volume-x"
      iconTint: Audio.available ? Theme.foreground : Theme.mutedForeground
      active: audioPanel.open
      error: bar.audioSettingsError
      accessibleName: "Audio"
      Accessible.description: bar.audioSettingsError
        ? qsTr("No audio settings program found")
        : !Audio.available
          ? qsTr("Audio is not available")
          : Audio.muted
            ? qsTr("Muted")
            : qsTr("Volume %1 percent").arg(Audio.volumePercent)
      onClicked: {
        calendar.closeNow();
        audioPanel.open = !audioPanel.open;
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton
        onClicked: {
          if (Audio.available) {
            Audio.toggleMute();
          }
        }
        onWheel: wheel => {
          if (!Audio.available) {
            return;
          }
          audioItem.wheelDelta += wheel.angleDelta.y;
          const steps = audioItem.wheelDelta > 0
            ? Math.floor(audioItem.wheelDelta / 120)
            : Math.ceil(audioItem.wheelDelta / 120);
          if (steps !== 0) {
            audioItem.wheelDelta -= steps * 120;
            Audio.stepVolume(steps);
          }
          wheel.accepted = true;
        }
      }
    }

    BarItem {
      id: clockItem

      Layout.fillHeight: true
      text: CalendarLogic.formatClock(clock.date, Qt.locale())
      active: calendar.open
      accessibleName: CalendarLogic.formatClock(clock.date, Qt.locale())
      Accessible.description: calendar.open
        ? qsTr("%1. Use Left and Right to change month, Home for this month, and Escape to close.").arg(calendar.monthLabel)
        : qsTr("Open the monthly calendar")
      onClicked: {
        audioPanel.closeNow();
        calendar.open = !calendar.open;
      }
    }
  }

  AudioPanel {
    id: audioPanel
    trigger: audioItem
  }

  Calendar {
    id: calendar
    trigger: clockItem
    today: clock.date
  }
}
