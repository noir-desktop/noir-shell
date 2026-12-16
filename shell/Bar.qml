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
import "lib/brightness.js" as BrightnessLogic
import "lib/media.js" as MediaLogic
import "lib/notifications.js" as NotificationsLogic
import "lib/panels.js" as PanelsLogic
import "lib/placement.js" as Placement
import "lib/tooltip.js" as TooltipLogic
import "lib/updates.js" as UpdatesLogic
import "lib/usage.js" as UsageLogic
import "lib/weather.js" as WeatherLogic
import "ui" as Ui

// Edge bar for one screen. It reserves its thickness through the layer-shell
// exclusive zone (F1). Every later row adds its item to one group and one
// child Region to the input mask.
PanelWindow {
  id: bar

  required property var modelData

  readonly property string edge: Placement.barEdge(Quickshell.env("NOIR_SHELL_BAR_EDGE"))
  readonly property bool vertical: edge === "left" || edge === "right"
  readonly property int iconButtonWidth: vertical ? Math.min(Config.barHeight, 32) : 32
  readonly property bool anyPanelOpen: overview.open || clockPanel.open || mediaPanel.open || weatherPanel.open || settingsPanel.open || audioPanel.open || aiPanel.open
    || bluetoothPanel.open || brightnessPanel.open || wifiPanel.open
    || updatesPanel.open || sessionMenu.open || systemPanel.open
    || notificationPanel.open
    || (trayPanelLoader.item ? trayPanelLoader.item.open : false)
    || (trayMenuLoader.item ? trayMenuLoader.item.visible : false)
  readonly property var tooltipTargets: [
    { item: launcherItem, key: "launcher" },
    { item: mediaItem, key: "media" },
    { item: aiItem, key: "ai" },
    { item: metricsItem, key: "metrics" },
    { item: wallpaperItem, key: "wallpaper" },
    { item: brightnessItem, key: "brightness" },
    { item: wifiItem, key: "wifi" },
    { item: bluetoothItem, key: "bluetooth" },
    { item: audioItem, key: "audio" },
    { item: clockItem, key: "clock" },
    { item: notificationItem, key: "notifications" },
    { item: updatesItem, key: "updates" },
    { item: sessionItem, key: "session" }
  ]

  function closeContentPanels(): void {
    clockPanel.closeNow();
    mediaPanel.closeNow();
    weatherPanel.closeNow();
    settingsPanel.closeNow();
    overview.closeNow();
  }

  function openPanel(id: string, anchor: Item): void {
    audioPanel.closeNow();
    aiPanel.closeNow();
    bluetoothPanel.closeNow();
    brightnessPanel.closeNow();
    sessionMenu.closeNow();
    systemPanel.closeNow();
    wifiPanel.closeNow();
    trayPanelLoader.item?.closeNow();
    updatesPanel.closeNow();
    trayMenuLoader.item?.closeNow();
    notificationPanel.closeNow();
    const current = clockPanel.open ? "clock" : (mediaPanel.open ? "media" : (weatherPanel.open ? "weather" : (settingsPanel.open ? "settings" : (overview.open ? "overview" : ""))));
    const next = PanelsLogic.nextPanel(current, id);
    if (next === "") {
      closeContentPanels();
      return;
    }
    if (!PanelsLogic.isKnownPanel(next)) {
      console.warn("noir-shell: panel " + id + " unknown");
      return;
    }
    if (next === "clock") {
      closeContentPanels();
      clockPanel.trigger = anchor ? anchor : clockItem;
      clockPanel.open = true;
    } else if (next === "media") {
      closeContentPanels();
      mediaPanel.trigger = anchor ? anchor : mediaItem;
      mediaPanel.open = true;
    } else if (next === "weather") {
      closeContentPanels();
      weatherPanel.trigger = anchor ? anchor : weatherItem;
      weatherPanel.open = true;
    } else if (next === "settings") {
      closeContentPanels();
      settingsPanel.trigger = anchor ? anchor : settingsItem;
      settingsPanel.open = true;
    } else {
      console.warn("noir-shell: panel " + id + " unknown");
    }
  }

  function closeAllPanels(): void {
    closeContentPanels();
    audioPanel.closeNow();
    aiPanel.closeNow();
    bluetoothPanel.closeNow();
    brightnessPanel.closeNow();
    wifiPanel.closeNow();
    sessionMenu.closeNow();
    systemPanel.closeNow();
    notificationPanel.closeNow();
    updatesPanel.closeNow();
    trayPanelLoader.item?.closeNow();
    trayMenuLoader.item?.closeNow();
    Wallpaper.closePicker();
  }

  function tooltipModel(key: string): var {
    switch (key) {
    case "launcher":
      return TooltipLogic.launcherRows();
    case "media":
      return TooltipLogic.mediaRows({
        available: Media.available,
        title: Media.title,
        artist: Media.artist,
        identity: Media.identity,
        state: Media.state
      });
    case "ai": {
      const p = aiItem.primary;
      let sessionText = "";
      if (p) {
        sessionText = Math.round(p.percent) + "%";
        if (p.endMs !== null && p.endMs !== undefined) {
          sessionText += " · resets in " + UsageLogic.spokenCountdown(p.endMs - AiUsage.nowMs);
        }
      }
      const w = aiItem.projected && aiItem.projected.windows && aiItem.projected.windows.length > 1
        ? aiItem.projected.windows[1] : null;
      let weeklyText = "";
      if (w) {
        weeklyText = Math.round(w.percent) + "%";
        if (w.endMs !== null && w.endMs !== undefined) {
          weeklyText += " · resets in " + UsageLogic.spokenCountdown(w.endMs - AiUsage.nowMs);
        }
      }
      return TooltipLogic.aiRows({
        provider: aiItem.shortName,
        plan: aiItem.provider ? aiItem.provider.plan : "",
        sessionText: sessionText,
        weeklyText: weeklyText
      });
    }
    case "metrics":
      return TooltipLogic.metricsRows({
        cpuPercent: Metrics.cpu,
        tempText: Metrics.temperature !== null ? Metrics.temperature + "°C" : "",
        memText: Metrics.memory !== null
          ? MetricsLogic.formatBytes(Metrics.memory.used) + " (" + Metrics.memory.percent + "%)" : "",
        diskText: Metrics.disk !== null ? Metrics.disk.percent + "% used" : "",
        downText: Metrics.network !== null ? MetricsLogic.formatRate(Metrics.network.down) : "",
        upText: Metrics.network !== null ? MetricsLogic.formatRate(Metrics.network.up) : ""
      });
    case "updates": {
      const pkgs = Updates.packages || [];
      let pacman = 0;
      let aur = 0;
      let flatpak = 0;
      for (let i = 0; i < pkgs.length; i++) {
        if (pkgs[i].source === "pacman") pacman++;
        else if (pkgs[i].source === "aur") aur++;
        else if (pkgs[i].source === "flatpak") flatpak++;
      }
      return TooltipLogic.updatesRows({
        status: Updates.status,
        pending: Updates.dismissed ? 0 : pkgs.length,
        pacman: pacman,
        aur: aur,
        flatpak: flatpak,
        checkedText: Updates.checkedMs > 0 ? UpdatesLogic.clockText(Updates.checkedMs) : "",
        newsUnread: Updates.news !== null
      });
    }
    case "brightness":
      return TooltipLogic.brightnessRows({
        percent: Brightness.headerPercent,
        nightLight: Brightness.nightLightOn
      });
    case "wifi":
      return TooltipLogic.wifiRows({
        state: WifiState.state,
        ssid: WifiState.connectedNetwork ? WifiState.connectedNetwork.ssid : "",
        strength: WifiState.strength,
        count: WifiState.networks ? WifiState.networks.length : 0
      });
    case "bluetooth": {
      const connected = (BluetoothState.devices || [])
        .filter(d => d.connected)
        .map(d => d.name || d.address);
      return TooltipLogic.bluetoothRows({
        state: BluetoothState.state,
        connectedNames: connected
      });
    }
    case "audio":
      return TooltipLogic.audioRows({
        volumePercent: Audio.volumePercent,
        muted: Audio.muted,
        sinkName: Audio.sinkName,
        micPercent: Audio.sourceVolumePercent,
        micMuted: Audio.sourceMuted
      });
    case "clock": {
      return TooltipLogic.clockRows({
        dateText: clockItem.clockDate,
        timeText: clockItem.clockTime,
        weatherText: TooltipLogic.weatherText(Weather.state === "ready", Weather.data ? Weather.data.current : null, Config.weatherUnits)
      });
    }
    case "notifications":
      return TooltipLogic.notificationRows({
        unseen: Notifications.unseen,
        dnd: Notifications.dnd
      });
    case "session":
      return TooltipLogic.sessionRows();
    case "wallpaper":
      return TooltipLogic.wallpaperRows({
        current: Wallpaper.currentFile,
        autoChange: Config.wallpaperAutoChange
      });
    default:
      return null;
    }
  }

  screen: modelData
  anchors {
    left: !bar.vertical || bar.edge === "left"
    right: !bar.vertical || bar.edge === "right"
    top: bar.vertical || bar.edge === "top"
    bottom: bar.vertical || bar.edge === "bottom"
  }
  implicitWidth: vertical ? Config.barHeight : 0
  implicitHeight: vertical ? 0 : Config.barHeight
  exclusiveZone: Config.barHeight
  color: "transparent"
  WlrLayershell.namespace: "noir-shell-bar"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
  // Every new interactive item adds one child Region.
  mask: Region {
    id: inputMask

    Region {
      item: strip
    }
    Region {
      item: launcherItem
    }
    Region {
      item: dots
    }
    Region {
      item: mediaItem
    }
    Region {
      item: aiItem
    }
    Region {
      item: metricsItem
    }
    Region {
      item: trayRowLoader
    }
    Region {
      item: wallpaperItem
    }
    Region {
      item: brightnessItem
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
      item: weatherItem
    }
    Region {
      item: clockItem
    }
    Region {
      item: settingsItem
    }
    Region {
      item: notificationItem
    }
    Region {
      item: updatesItem
    }
    Region {
      item: sessionItem
    }
  }

  readonly property real glassAlpha: 0.5

  Component.onCompleted: {
    const size = vertical ? " width=" + bar.implicitWidth : " height=" + bar.implicitHeight;
    console.log("noir-shell: bar on " + modelData.name + size + " zone=" + bar.exclusiveZone + " edge=" + edge);
    console.log("noir-shell: bar surface blur=" + Config.barBlur + " alpha=" + (Config.barBlur ? glassAlpha : 1) + " namespace=noir-shell-bar");
    console.log("noir-shell: input regions " + inputMask.regions.length);
    console.log("noir-shell: clock " + clockItem.text);
  }

  Rectangle {
    id: strip

    anchors.fill: parent
    color: Config.barBlur ? Qt.alpha(Theme.background, glassAlpha) : Theme.background

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton
      onPressed: mouse => {
        if (bar.anyPanelOpen) {
          bar.closeAllPanels();
          mouse.accepted = true;
        }
      }
    }
  }

  Rectangle {
    anchors.top: bar.edge === "top" ? undefined : parent.top
    anchors.bottom: bar.edge === "bottom" ? undefined : parent.bottom
    anchors.left: bar.edge === "left" ? undefined : parent.left
    anchors.right: bar.edge === "right" ? undefined : parent.right
    width: 1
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
  property string overviewSource: ""

  function openSettings(pageId: string): void {
    if (pageId !== "") {
      SettingsPages.select(pageId);
    }
    if (!settingsPanel.open) {
      openPanel("settings", null);
    }
  }

  function openOverviewTab(tabId: string, source: string): void {
    clockPanel.closeNow();
    mediaPanel.closeNow();
    weatherPanel.closeNow();
    settingsPanel.closeNow();
    audioPanel.closeNow();
    aiPanel.closeNow();
    bluetoothPanel.closeNow();
    brightnessPanel.closeNow();
    sessionMenu.closeNow();
    systemPanel.closeNow();
    wifiPanel.closeNow();
    trayPanelLoader.item?.closeNow();
    updatesPanel.closeNow();
    trayMenuLoader.item?.closeNow();
    notificationPanel.closeNow();
    overviewSource = source;
    overview.trigger = source === "clock" ? clockItem : (source === "media" ? mediaItem : panelClickAnchor);
    overview.openTab(tabId);
  }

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

  GridLayout {
    id: leftGroup

    anchors.left: bar.vertical ? undefined : parent.left
    anchors.leftMargin: 8
    anchors.verticalCenter: bar.vertical ? undefined : parent.verticalCenter
    anchors.horizontalCenter: bar.vertical ? parent.horizontalCenter : undefined
    anchors.top: bar.vertical ? parent.top : undefined
    anchors.topMargin: 8
    height: bar.vertical ? implicitHeight : parent.height
    columns: bar.vertical ? 1 : 3
    rowSpacing: 5
    columnSpacing: 5

    BarItem {
      id: launcherItem

      Layout.preferredWidth: Math.min(bar.iconButtonWidth, 28)
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignCenter
      iconName: "layout-grid"
      accent: true
      error: bar.launcherError
      accessibleName: "Launcher"
      Accessible.description: bar.launcherError ? qsTr("The launcher could not start") : qsTr("Open the launcher")
      onClicked: {
        wifiPanel.closeNow();
        trayPanelLoader.item?.closeNow();
        updatesPanel.closeNow();
        trayMenuLoader.item?.closeNow();
        brightnessPanel.closeNow();
        notificationPanel.closeNow();
        Launcher.run();
      }
    }

    WorkspaceDots {
      id: dots

      Layout.alignment: Qt.AlignCenter
      Layout.leftMargin: bar.vertical ? 0 : 5.5
      Layout.topMargin: bar.vertical ? 5.5 : 0
      outputName: modelData.name
      vertical: bar.vertical
    }

    BarItem {
      id: mediaItem

      property string shownTitle: Media.title

      visible: !bar.vertical && bar.width >= 1000 && Config.barMedia && Media.available
      Layout.preferredWidth: Math.min(implicitWidth, 240)
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignCenter
      Layout.leftMargin: 8
      leftPadding: 12
      rightPadding: 16
      iconName: "music"
      font.weight: Font.Medium
      font.pixelSize: 14
      active: mediaPanel.open
      opacity: Media.state === "playing" ? 1 : 0.6
      contentItem: Row {
        anchors.centerIn: parent
        spacing: 8

        Ui.Icon {
          anchors.verticalCenter: parent.verticalCenter
          width: 16
          height: 16
          name: "music"
          tint: Theme.foreground
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          width: Math.min(implicitWidth, 188)
          color: Theme.foreground
          font: mediaItem.font
          text: mediaItem.shownTitle
          elide: Text.ElideRight
          verticalAlignment: Text.AlignVCenter
        }
      }
      accessibleName: "Media"
      Accessible.description: Media.available ? MediaLogic.describe(Media.state, Media.title, Media.artist) : qsTr("No media playing")

      Behavior on opacity {
        enabled: Motion.speed("bar") !== 0
        NumberAnimation {
          duration: Motion.duration(Motion.blendMs, "bar")
        }
      }

      onShownTitleChanged: {
        if (Motion.speed("bar") !== 0) {
          titleFadeOut.restart();
        }
      }

      SequentialAnimation {
        id: titleFadeOut
        NumberAnimation {
          target: mediaItem.contentItem
          property: "opacity"
          to: 0
          duration: Motion.duration(Motion.fadeMs, "bar") / 2
        }
        NumberAnimation {
          target: mediaItem.contentItem
          property: "opacity"
          to: 1
          duration: Motion.duration(Motion.fadeMs, "bar") / 2
        }
      }

      onClicked: bar.openPanel("media", null)

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          if (Media.player && Media.canToggle) {
            Media.player.togglePlaying();
            console.log("noir-shell: media toggle");
          }
        }
      }
    }
  }

  GridLayout {
    id: centerGroup

    anchors.centerIn: parent
    height: bar.vertical ? implicitHeight : parent.height
    columns: bar.vertical ? 1 : 2
    rowSpacing: 8
    columnSpacing: 12

    AiBarItem {
      id: aiItem

      Layout.preferredWidth: bar.vertical ? bar.iconButtonWidth : implicitWidth
      Layout.preferredHeight: bar.vertical ? 28 : implicitHeight
      Layout.alignment: Qt.AlignCenter
    }

    BarItem {
      id: metricsItem

      visible: (bar.vertical || bar.width >= 1400) && Config.barMetrics
        && (Metrics.cpu !== null || Metrics.memory !== null || Metrics.network !== null)
      Layout.preferredWidth: bar.vertical ? bar.iconButtonWidth : implicitWidth
      Layout.preferredHeight: bar.vertical ? 28 : implicitHeight
      Layout.alignment: Qt.AlignCenter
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
        closeContentPanels();
        audioPanel.closeNow();
        aiPanel.closeNow();
        bluetoothPanel.closeNow();
        brightnessPanel.closeNow();
        wifiPanel.closeNow();
        trayPanelLoader.item?.closeNow();
        updatesPanel.closeNow();
        trayMenuLoader.item?.closeNow();
        sessionMenu.closeNow();
        notificationPanel.closeNow();
        systemPanel.open = !systemPanel.open;
      }

      contentItem: Row {
        anchors.centerIn: parent
        spacing: 12

        Ui.Icon {
          visible: bar.vertical
          anchors.verticalCenter: parent.verticalCenter
          name: "cpu"
        }

        Row {
          visible: !bar.vertical && Metrics.cpu !== null
          anchors.verticalCenter: parent.verticalCenter
          spacing: 6

          Ui.Icon {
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
          visible: !bar.vertical && Metrics.memory !== null
          anchors.verticalCenter: parent.verticalCenter
          spacing: 6

          Ui.Icon {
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
          visible: !bar.vertical && Metrics.network !== null
          anchors.verticalCenter: parent.verticalCenter
          spacing: 6

          Ui.Icon {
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

  GridLayout {
    id: rightGroup

    readonly property int itemWidth: bar.vertical ? bar.iconButtonWidth : 28

    anchors.right: bar.vertical ? undefined : parent.right
    anchors.rightMargin: 12
    anchors.verticalCenter: bar.vertical ? undefined : parent.verticalCenter
    anchors.horizontalCenter: bar.vertical ? parent.horizontalCenter : undefined
    anchors.bottom: bar.vertical ? parent.bottom : undefined
    anchors.bottomMargin: 8
    height: bar.vertical ? implicitHeight : parent.height
    columns: bar.vertical ? 1 : 12
    rowSpacing: 8
    columnSpacing: 4

    Loader {
      id: trayRowLoader

      active: Config.barTray
      Layout.alignment: Qt.AlignCenter
      sourceComponent: TrayRow {
        vertical: bar.vertical
        panelOpen: trayPanelLoader.item ? trayPanelLoader.item.open : false
        menu: trayMenuLoader.item
      }
    }

    Connections {
      target: trayRowLoader.item
      function onChevronClicked() {
        closeContentPanels();
        audioPanel.closeNow();
        aiPanel.closeNow();
        bluetoothPanel.closeNow();
        brightnessPanel.closeNow();
        wifiPanel.closeNow();
        sessionMenu.closeNow();
        systemPanel.closeNow();
        notificationPanel.closeNow();
        updatesPanel.closeNow();
        trayMenuLoader.item?.closeNow();
        Wallpaper.closePicker();
        if (trayPanelLoader.item) {
          trayPanelLoader.item.open = !trayPanelLoader.item.open;
        }
      }
    }

    BarItem {
      id: wallpaperItem

      Layout.preferredWidth: rightGroup.itemWidth
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignCenter
      iconName: "image"
      active: Wallpaper.pickerOpen
      accessibleName: qsTr("Wallpaper")
      Accessible.description: Wallpaper.currentFile !== ""
        ? qsTr("Current wallpaper: %1").arg(Wallpaper.currentFile)
        : qsTr("Choose a wallpaper")
      onClicked: {
        const next = !Wallpaper.pickerOpen;
        bar.closeAllPanels();
        Wallpaper.pickerOpen = next;
        if (next) {
          Wallpaper.refresh();
        }
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: Wallpaper.next()
      }
    }

    BarItem {
      id: brightnessItem

      Layout.preferredWidth: rightGroup.itemWidth
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignCenter
      iconName: "sun"
      active: brightnessPanel.open
      accessibleName: "Brightness"
      Accessible.description: {
        const header = Brightness.headerPercent;
        return header !== "" ? qsTr("Brightness %1 percent").arg(header.replace("%", "")) : qsTr("Open the brightness panel");
      }
      onClicked: {
        closeContentPanels();
        audioPanel.closeNow();
        aiPanel.closeNow();
        bluetoothPanel.closeNow();
        sessionMenu.closeNow();
        systemPanel.closeNow();
        wifiPanel.closeNow();
        trayPanelLoader.item?.closeNow();
        updatesPanel.closeNow();
        trayMenuLoader.item?.closeNow();
        notificationPanel.closeNow();
        brightnessPanel.open = !brightnessPanel.open;
      }
    }

    BarItem {
      id: wifiItem

      Layout.preferredWidth: rightGroup.itemWidth
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignCenter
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
        closeContentPanels();
        audioPanel.closeNow();
        aiPanel.closeNow();
        bluetoothPanel.closeNow();
        brightnessPanel.closeNow();
        sessionMenu.closeNow();
        systemPanel.closeNow();
        notificationPanel.closeNow();
        trayPanelLoader.item?.closeNow();
        updatesPanel.closeNow();
        trayMenuLoader.item?.closeNow();
        wifiPanel.open = !wifiPanel.open;
      }
    }

    BarItem {
      id: bluetoothItem

      Layout.preferredWidth: rightGroup.itemWidth
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignCenter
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
        closeContentPanels();
        wifiPanel.closeNow();
        trayPanelLoader.item?.closeNow();
        updatesPanel.closeNow();
        trayMenuLoader.item?.closeNow();
        audioPanel.closeNow();
        aiPanel.closeNow();
        brightnessPanel.closeNow();
        sessionMenu.closeNow();
        systemPanel.closeNow();
        notificationPanel.closeNow();
        bluetoothPanel.open = !bluetoothPanel.open;
      }
    }

    BarItem {
      id: audioItem

      property real wheelDelta: 0

      Layout.preferredWidth: rightGroup.itemWidth
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignCenter
      iconName: Audio.available ? AudioLogic.iconName(Audio.volume, Audio.muted || Audio.sourceMuted) : "volume-x"
      iconTint: Audio.available ? Theme.foreground : Theme.mutedForeground
      active: audioPanel.open
      opacity: (Audio.muted || Audio.sourceMuted) ? 0.6 : 1
      error: bar.audioSettingsError

      Behavior on opacity {
        enabled: Motion.speed("bar") !== 0
        NumberAnimation {
          duration: Motion.duration(Motion.blendMs, "bar")
        }
      }
      accessibleName: "Audio"
      Accessible.description: bar.audioSettingsError
        ? qsTr("No audio settings program found")
        : !Audio.available
          ? qsTr("Audio is not available")
          : Audio.muted
            ? qsTr("Muted")
            : Audio.sourceMuted
              ? qsTr("Microphone muted, volume %1 percent").arg(Audio.volumePercent)
              : qsTr("Volume %1 percent").arg(Audio.volumePercent)
      onClicked: {
        closeContentPanels();
        wifiPanel.closeNow();
        trayPanelLoader.item?.closeNow();
        updatesPanel.closeNow();
        trayMenuLoader.item?.closeNow();
        sessionMenu.closeNow();
        aiPanel.closeNow();
        bluetoothPanel.closeNow();
        brightnessPanel.closeNow();
        systemPanel.closeNow();
        notificationPanel.closeNow();
        audioPanel.open = !audioPanel.open;
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          if (Audio.source !== null) {
            Audio.toggleSourceMute();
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
      id: weatherItem

      Layout.fillHeight: !bar.vertical
      Layout.preferredWidth: bar.vertical ? bar.iconButtonWidth : implicitWidth
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignVCenter
      leftPadding: bar.vertical ? 0 : 8
      rightPadding: bar.vertical ? 0 : 8
      visible: Config.barWeather && Config.weatherLocation !== null && Config.weatherLocation !== undefined
      iconName: Weather.state === "ready" && Weather.data ? WeatherLogic.iconName(Weather.data.current.code, Weather.data.current.isDay) : "cloud"
      text: bar.vertical ? "" : (Weather.state === "ready" && Weather.data ? WeatherLogic.formatTemperature(Weather.data.current.temperature) : "--")
      active: weatherPanel.open
      accessibleName: qsTr("Weather")
      Accessible.description: Weather.state === "ready" && Weather.data
        ? WeatherLogic.formatTemperature(Weather.data.current.temperature) + " " + WeatherLogic.conditionShort(Weather.data.current.code)
        : qsTr("Open the weather")
      onClicked: bar.openPanel("weather", null)
    }

    BarItem {
      id: clockItem

      property int formatMode: 0
      readonly property string clockTime: CalendarLogic.formatBarTime(clock.date, Qt.locale(), formatMode)
      readonly property string clockDate: CalendarLogic.formatBarDate(clock.date, Qt.locale(), formatMode)
      readonly property string clockText: clockTime + "  " + clockDate

      Layout.fillHeight: !bar.vertical
      Layout.preferredWidth: bar.vertical ? bar.iconButtonWidth : implicitWidth
      Layout.preferredHeight: bar.vertical ? 32 : implicitHeight
      Layout.alignment: Qt.AlignCenter
      Layout.leftMargin: bar.vertical ? 0 : 8
      Layout.rightMargin: bar.vertical ? 0 : 8
      leftPadding: bar.vertical ? 0 : 8
      rightPadding: bar.vertical ? 0 : 8
      text: clockText
      active: clockPanel.open && clockPanel.trigger === clockItem
      accessibleName: clockText
      Accessible.description: clockPanel.open
        ? qsTr("%1. Use Left and Right to change month, Home for this month, and Escape to close.").arg(clockPanel.monthLabel)
        : qsTr("Open the calendar")
      onClicked: bar.openPanel("clock", null)

      contentItem: Item {
        implicitWidth: timeLayout.implicitWidth

        GridLayout {
          id: timeLayout

          anchors.centerIn: parent
          columns: bar.vertical ? 1 : 2
          rowSpacing: 0
          columnSpacing: 8

          Text {
            Layout.alignment: Qt.AlignCenter
            color: Theme.foreground
            font.family: "JetBrains Mono"
            font.pixelSize: 13
            text: bar.vertical ? Qt.formatTime(clock.date, "HH") : clockItem.clockTime
          }

          Text {
            Layout.alignment: Qt.AlignCenter
            color: Theme.foreground
            font.family: bar.vertical ? "JetBrains Mono" : "Inter"
            font.pixelSize: 13
            text: bar.vertical ? Qt.formatTime(clock.date, "mm") : clockItem.clockDate
          }
        }
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: clockItem.formatMode = (clockItem.formatMode + 1) % 3
      }
    }

    BarItem {
      id: notificationItem

      Layout.preferredWidth: rightGroup.itemWidth
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignCenter
      iconName: Notifications.dnd ? "bell-off" : "bell"
      badge: !Notifications.dnd && Notifications.unseen > 0
      active: notificationPanel.open
      accessibleName: qsTr("Notifications")
      Accessible.description: NotificationsLogic.bellDescription(Notifications.entries.length, Notifications.dnd)
      onClicked: {
        closeContentPanels();
        audioPanel.closeNow();
        aiPanel.closeNow();
        bluetoothPanel.closeNow();
        brightnessPanel.closeNow();
        wifiPanel.closeNow();
        trayPanelLoader.item?.closeNow();
        updatesPanel.closeNow();
        trayMenuLoader.item?.closeNow();
        sessionMenu.closeNow();
        systemPanel.closeNow();
        notificationPanel.open = !notificationPanel.open;
      }

      TapHandler {
        acceptedButtons: Qt.MiddleButton
        onTapped: Notifications.dnd = !Notifications.dnd
      }
    }

    UpdatesBarItem {
      id: updatesItem

      visible: Config.updatesEnabled
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignCenter
      Layout.preferredWidth: Math.max(rightGroup.itemWidth, implicitWidth)
    }

    BarItem {
      id: settingsItem

      Layout.preferredWidth: rightGroup.itemWidth
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignCenter
      iconName: "settings"
      active: settingsPanel.open
      accessibleName: qsTr("Settings")
      Accessible.description: qsTr("Open the settings")
      onClicked: bar.openPanel("settings", null)
    }

    BarItem {
      id: sessionItem

      Layout.preferredWidth: rightGroup.itemWidth
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignCenter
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
        brightnessPanel.closeNow();
        closeContentPanels();
        wifiPanel.closeNow();
        trayPanelLoader.item?.closeNow();
        updatesPanel.closeNow();
        trayMenuLoader.item?.closeNow();
        systemPanel.closeNow();
        notificationPanel.closeNow();
        sessionMenu.open = !sessionMenu.open;
      }
    }
  }

  AiUsagePanel {
    id: aiPanel

    barEdge: bar.edge
    trigger: aiItem
  }

  AudioPanel {
    id: audioPanel
    barEdge: bar.edge
    trigger: audioItem
  }

  BrightnessPanel {
    id: brightnessPanel
    barEdge: bar.edge
    trigger: brightnessItem
  }

  NotificationPanel {
    id: notificationPanel
    barEdge: bar.edge
    trigger: notificationItem
  }

  WifiPanel {
    id: wifiPanel
    barEdge: bar.edge
    trigger: wifiItem
  }

  Loader {
    id: trayPanelLoader

    active: Config.barTray && trayRowLoader.status === Loader.Ready
    sourceComponent: TrayPanel {
      barEdge: bar.edge
      trigger: trayRowLoader.item.chevron
      menu: trayMenuLoader.item
      onOpenSettings: bar.openSettings("")
    }
  }

  Loader {
    id: trayMenuLoader

    active: Config.barTray
    sourceComponent: TrayMenu {
      barEdge: bar.edge
    }
  }

  UpdatesPanel {
    id: updatesPanel

    barEdge: bar.edge
    trigger: updatesItem
  }

  Connections {
    target: trayMenuLoader.item
    function onMenuOpened() {
      closeContentPanels();
      audioPanel.closeNow();
      aiPanel.closeNow();
      bluetoothPanel.closeNow();
      brightnessPanel.closeNow();
      wifiPanel.closeNow();
      sessionMenu.closeNow();
      systemPanel.closeNow();
      notificationPanel.closeNow();
      trayPanelLoader.item?.closeNow();
      updatesPanel.closeNow();
    }
  }

  BluetoothPanel {
    id: bluetoothPanel
    barEdge: bar.edge
    trigger: bluetoothItem
  }

  SystemPanel {
    id: systemPanel
    barEdge: bar.edge
    trigger: metricsItem
  }

  Item {
    id: panelClickAnchor

    width: bar.vertical ? bar.width : 2
    height: bar.vertical ? 2 : bar.height
    visible: false
  }

  OverviewPopover {
    id: overview
    barEdge: bar.edge
    trigger: clockItem
    today: clock.date
    onOpenChanged: if (!open) bar.overviewSource = ""
  }

  ClockPanel {
    id: clockPanel
    barEdge: bar.edge
    trigger: clockItem
    today: clock.date
  }

  MediaPanel {
    id: mediaPanel
    barEdge: bar.edge
    trigger: mediaItem
  }

  WeatherPanel {
    id: weatherPanel
    barEdge: bar.edge
    trigger: weatherItem
  }

  SettingsPanel {
    id: settingsPanel
    barEdge: bar.edge
    trigger: settingsItem
  }

  SessionMenu {
    id: sessionMenu
    barEdge: bar.edge
    trigger: sessionItem
  }

  BarTooltip {
    id: barTooltip

    barEdge: bar.edge
    suppressed: bar.anyPanelOpen
    model: bar.tooltipModel(barTooltip.currentKey)
  }

  Repeater {
    model: bar.tooltipTargets

    Item {
      required property var modelData

      Connections {
        target: modelData.item
        function onHoveredChanged() {
          if (modelData.item.hovered) {
            barTooltip.requestShow(modelData.item, modelData.key);
          } else {
            barTooltip.scheduleHide(modelData.item);
          }
        }
        function onClicked() {
          barTooltip.hideNow();
        }
      }
    }
  }

  TapHandler {
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onTapped: (eventPoint, button) => {
      if (button === Qt.LeftButton) {
        if (bar.anyPanelOpen) {
          bar.closeAllPanels();
        }
        return;
      }
      const mx = eventPoint.position.x;
      const my = eventPoint.position.y;
      panelClickAnchor.x = bar.vertical ? 0 : Math.max(0, Math.min(bar.width - panelClickAnchor.width, mx - panelClickAnchor.width / 2));
      panelClickAnchor.y = bar.vertical ? Math.max(0, Math.min(bar.height - panelClickAnchor.height, my - panelClickAnchor.height / 2)) : 0;
      const panelId = PanelsLogic.clickPanelId(button);
      if (panelId === "clock") {
        bar.openPanel("clock", panelClickAnchor);
      } else if (panelId === "settings") {
        bar.openPanel("settings", panelClickAnchor);
      }
    }
  }
}
