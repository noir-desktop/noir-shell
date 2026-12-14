import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "lib/audio.js" as AudioLogic
import "lib/bluetooth.js" as BluetoothLogic
import "lib/metrics.js" as MetricsLogic
import "lib/calendar.js" as CalendarLogic
import "lib/session.js" as SessionLogic
import "lib/wifi.js" as WifiLogic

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
      item: aiItem
    }
    Region {
      item: metricsItem
    }
    Region {
      item: wifiItem
    }
    Region {
      item: bluetoothItem
    }
    Region {
      item: audioItem
    }
    Region {
      item: clockItem
    }
    Region {
      item: sessionItem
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
  property bool bluetoothSettingsError: false
  property bool sessionError: false
  property string sessionFailedAction: ""

  function sessionLabel(action: string): string {
    for (let i = 0; i < SessionLogic.ACTIONS.length; i++) {
      if (SessionLogic.ACTIONS[i].id === action) {
        return SessionLogic.ACTIONS[i].label;
      }
    }
    return action;
  }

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

  Connections {
    target: BluetoothState
    function onSettingsFailed(program: string): void {
      bar.bluetoothSettingsError = true;
      bluetoothErrorClearTimer.restart();
    }
    function onSettingsSucceeded(): void {
      bar.bluetoothSettingsError = false;
    }
  }

  Connections {
    target: Session
    function onFailed(action: string, program: string): void {
      bar.sessionFailedAction = action;
      bar.sessionError = true;
      sessionErrorClearTimer.restart();
    }
    function onSucceeded(action: string): void {
      if (bar.sessionFailedAction === action) {
        bar.sessionError = false;
      }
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

  Timer {
    id: bluetoothErrorClearTimer

    interval: 3000
    repeat: false
    onTriggered: bar.bluetoothSettingsError = false
  }

  Timer {
    id: sessionErrorClearTimer

    interval: 3000
    repeat: false
    onTriggered: bar.sessionError = false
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
      onClicked: {
        wifiPanel.closeNow();
        Launcher.run();
      }
    }
  }

  RowLayout {
    id: centerGroup

    anchors.centerIn: parent
    height: parent.height
    spacing: 12

    AiBarItem {
      id: aiItem

      Layout.alignment: Qt.AlignVCenter
    }

    BarItem {
      id: metricsItem

      visible: bar.width >= 1400 && Config.barMetrics && (Metrics.cpu !== null || Metrics.memory !== null || Metrics.network !== null)
      Layout.alignment: Qt.AlignVCenter
      active: systemPanel.open
      accessibleName: "System"
      Accessible.description: {
        const parts = [];
        if (Metrics.cpu !== null) {
          parts.push(qsTr("CPU %1 percent").arg(Metrics.cpu));
        }
        if (Metrics.memory !== null) {
          parts.push(qsTr("%1 memory used").arg(MetricsLogic.formatBytes(Metrics.memory.used)));
        }
        if (Metrics.network !== null) {
          parts.push(qsTr("%1 download").arg(MetricsLogic.formatRate(Metrics.network.down)));
        }
        return parts.join(", ");
      }
      onClicked: {
        overview.closeNow();
        audioPanel.closeNow();
        aiPanel.closeNow();
        bluetoothPanel.closeNow();
        wifiPanel.closeNow();
        sessionMenu.closeNow();
        systemPanel.open = !systemPanel.open;
      }

      contentItem: Row {
        anchors.centerIn: parent
        spacing: 12

        Row {
          visible: Metrics.cpu !== null
          anchors.verticalCenter: parent.verticalCenter
          spacing: 6

          Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: "cpu"
            tint: Theme.foreground
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.foreground
            font.family: "JetBrains Mono"
            font.pixelSize: 13
            text: Metrics.cpu !== null ? Metrics.cpu + "%" : ""
          }
        }

        Row {
          visible: Metrics.memory !== null
          anchors.verticalCenter: parent.verticalCenter
          spacing: 6

          Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: "memory-stick"
            tint: Theme.foreground
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.foreground
            font.family: "JetBrains Mono"
            font.pixelSize: 13
            text: Metrics.memory !== null ? MetricsLogic.formatBytes(Metrics.memory.used) : ""
          }
        }

        Row {
          visible: Metrics.network !== null
          anchors.verticalCenter: parent.verticalCenter
          spacing: 6

          Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: "arrow-down-up"
            tint: Theme.foreground
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.foreground
            font.family: "JetBrains Mono"
            font.pixelSize: 13
            text: Metrics.network !== null ? MetricsLogic.formatRate(Metrics.network.down) : ""
          }
        }
      }
    }
  }

  RowLayout {
    id: rightGroup

    anchors.right: parent.right
    anchors.rightMargin: 8
    anchors.verticalCenter: parent.verticalCenter
    height: parent.height
    spacing: 12

    BarItem {
      id: wifiItem

      Layout.preferredWidth: 32
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignVCenter
      iconName: WifiLogic.barIconName(WifiState.state, WifiState.strength)
      iconTint: WifiState.state === "unavailable" ? Theme.mutedForeground : Theme.foreground
      active: wifiPanel.open
      error: WifiState.settingsError
      accessibleName: qsTr("Wi-Fi")
      Accessible.description: {
        if (WifiState.settingsError) {
          return qsTr("No Wi-Fi settings program found");
        }
        switch (WifiState.state) {
        case "connected":
          return WifiState.connectedNetwork ? WifiLogic.connectedLabel([WifiState.connectedNetwork]) : qsTr("Connected");
        case "blocked": return qsTr("Blocked by a hardware switch");
        case "off": return qsTr("Off");
        case "on": return qsTr("Not connected");
        default: return qsTr("Wi-Fi is not available");
        }
      }
      onClicked: {
        overview.closeNow();
        audioPanel.closeNow();
        aiPanel.closeNow();
        bluetoothPanel.closeNow();
        sessionMenu.closeNow();
        systemPanel.closeNow();
        wifiPanel.open = !wifiPanel.open;
      }
    }

    BarItem {
      id: bluetoothItem

      Layout.preferredWidth: 32
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignVCenter
      iconName: BluetoothLogic.barIconName(BluetoothState.state)
      iconTint: BluetoothState.state === "unavailable" ? Theme.mutedForeground : Theme.foreground
      active: bluetoothPanel.open
      error: bar.bluetoothSettingsError
      accessibleName: "Bluetooth"
      Accessible.description: {
        if (bar.bluetoothSettingsError) {
          return qsTr("No Bluetooth settings program found");
        }
        const state = BluetoothState.state;
        if (state === "unavailable") {
          return qsTr("Bluetooth is not available");
        }
        if (state === "blocked") {
          return qsTr("Blocked");
        }
        if (state === "off") {
          return qsTr("Off");
        }
        if (state === "connected") {
          return BluetoothLogic.connectedLabel(BluetoothState.devices);
        }
        return qsTr("On");
      }
      onClicked: {
        overview.closeNow();
        wifiPanel.closeNow();
        audioPanel.closeNow();
        aiPanel.closeNow();
        sessionMenu.closeNow();
        systemPanel.closeNow();
        bluetoothPanel.open = !bluetoothPanel.open;
      }
    }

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
        overview.closeNow();
        wifiPanel.closeNow();
        sessionMenu.closeNow();
        aiPanel.closeNow();
        bluetoothPanel.closeNow();
        systemPanel.closeNow();
        audioPanel.open = !audioPanel.open;
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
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

      readonly property string clockTime: CalendarLogic.formatBarTime(clock.date, Qt.locale())
      readonly property string clockDate: CalendarLogic.formatBarDate(clock.date, Qt.locale())
      readonly property string clockText: clockTime + "  " + clockDate

      Layout.fillHeight: true
      text: clockText
      active: overview.open
      accessibleName: clockText
      Accessible.description: overview.open
        ? qsTr("%1. Use Left and Right to change month, Home for this month, and Escape to close.").arg(overview.monthLabel)
        : qsTr("Open the overview")
      onClicked: {
        audioPanel.closeNow();
        aiPanel.closeNow();
        bluetoothPanel.closeNow();
        sessionMenu.closeNow();
        systemPanel.closeNow();
        wifiPanel.closeNow();
        overview.open = !overview.open;
      }

      contentItem: Row {
        anchors.centerIn: parent
        spacing: 8

        Text {
          anchors.verticalCenter: parent.verticalCenter
          color: Theme.foreground
          font.family: "JetBrains Mono"
          font.pixelSize: 13
          text: clockItem.clockTime
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 13
          text: clockItem.clockDate
        }
      }
    }

    BarItem {
      id: sessionItem

      Layout.preferredWidth: 32
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignVCenter
      iconName: "power"
      active: sessionMenu.open
      error: bar.sessionError
      accessibleName: "Session"
      Accessible.description: bar.sessionError
        ? qsTr("Could not run %1").arg(bar.sessionLabel(bar.sessionFailedAction))
        : qsTr("Open the session menu")
      onClicked: {
        audioPanel.closeNow();
        aiPanel.closeNow();
        bluetoothPanel.closeNow();
        overview.closeNow();
        wifiPanel.closeNow();
        systemPanel.closeNow();
        sessionMenu.open = !sessionMenu.open;
      }
    }
  }

  AiUsagePanel {
    id: aiPanel

    trigger: aiItem
  }

  AudioPanel {
    id: audioPanel
    trigger: audioItem
  }

  WifiPanel {
    id: wifiPanel
    trigger: wifiItem
  }

  BluetoothPanel {
    id: bluetoothPanel
    trigger: bluetoothItem
  }

  SystemPanel {
    id: systemPanel
    trigger: metricsItem
  }

  OverviewPopover {
    id: overview
    trigger: clockItem
    today: clock.date
  }

  SessionMenu {
    id: sessionMenu
    trigger: sessionItem
  }
}
