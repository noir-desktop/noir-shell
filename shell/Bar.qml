import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import "lib/audio.js" as AudioLogic
import "lib/barlayout.js" as BarLayout
import "lib/barvisibility.js" as BarVisibility
import "lib/battery.js" as BatteryLogic
import "lib/bluetooth.js" as BluetoothLogic
import "lib/metrics.js" as MetricsLogic
import "lib/calendar.js" as CalendarLogic
import "lib/session.js" as SessionLogic
import "lib/wifi.js" as WifiLogic
import "lib/panelmotion.js" as PanelMotion
import "ui" as Ui
import "lib/brightness.js" as BrightnessLogic
import "lib/frame.js" as FrameLogic
import "lib/media.js" as MediaLogic
import "lib/notifications.js" as NotificationsLogic
import "lib/panels.js" as PanelsLogic
import "lib/placement.js" as Placement
import "lib/tooltip.js" as TooltipLogic
import "lib/updates.js" as UpdatesLogic
import "lib/visualizer.js" as VisualizerLogic
import "lib/weather.js" as WeatherLogic
import "lib/widgets.js" as WidgetsLogic
import "ui" as Ui

// Edge bar for one screen, hosted inside ShellSurface.
Item {
  id: bar

  property alias maskItem: maskShape
  property var modelData: null
  property var screenObj: null
  property var shellSurface: null
  readonly property var screen: shellSurface ? shellSurface.screen : null
  property string edgeOverride: ""
  property var outputCoordinator: null

  readonly property var targetScreen: screenObj ? screenObj : modelData
  readonly property string edge: edgeOverride !== "" ? edgeOverride : Config.barSingleEdge
  readonly property bool edgeStyle: Config.frameStyle === "edge"
  readonly property bool vertical: edge === "left" || edge === "right"

  // Visibility: per-edge mode with an auto-hide slide and hide on
  // fullscreen. The bar root sits on the full bar rect while shown or
  // sliding; settled hidden it sits off screen by the slide vector and the
  // mask shrinks to the reveal strip (auto-hide) or to zero (a visible bar
  // hidden by fullscreen, which has no strip).
  property real baseX: 0
  property real baseY: 0
  readonly property string outputName: bar.shellSurface ? bar.shellSurface.outputName : ""
  readonly property string effMode: {
    const configured = Config.barEdges[bar.edge];
    if (Config.frameStyle === "floating" && configured === "hidden") {
      return "visible";
    }
    return configured;
  }
  readonly property bool fullscreenHere: FullscreenWatch.isFullscreen(bar.outputName)
  readonly property bool pointerOver: revealHover.hovered
  readonly property bool revealHold: bar.pointerOver || bar.panelOpen
  property bool autoHidden: true
  readonly property bool hiddenTarget: bar.effMode === "hidden"
    ? true
    : (bar.effMode === "auto-hide"
      ? bar.autoHidden
      : (Config.barHideOnFullscreen && bar.fullscreenHere && !bar.panelOpen))
  readonly property var slideVec: BarVisibility.slideOffset(bar.edge, bar.barThickness, true)
  property real slide: bar.hiddenTarget ? 1 : 0

  Behavior on slide {
    enabled: Motion.speed("bar") > 0 && !Config.motion.reduce
    // The same Noir spring as the Settings sidebar, both ways: quick and
    // elastic. Past the hidden end the bar only bounces further off screen.
    SpringAnimation {
      spring: Motion.springStiffness * Motion.speed("bar")
      damping: Motion.springDamping
      mass: Motion.springMass
      epsilon: 0.008
    }
  }

  readonly property bool settledHidden: bar.hiddenTarget && bar.slide > 0.5

  x: bar.baseX + bar.slideVec.x * bar.slide
  y: bar.baseY + bar.slideVec.y * bar.slide

  Timer {
    id: hideTimer

    interval: 500
    repeat: false
    onTriggered: bar.autoHidden = true
  }

  function syncAutoHide(): void {
    if (bar.effMode !== "auto-hide") {
      hideTimer.stop();
      return;
    }
    if (bar.revealHold) {
      hideTimer.stop();
      bar.autoHidden = false;
    } else {
      hideTimer.restart();
    }
  }

  onRevealHoldChanged: bar.syncAutoHide()
  onEffModeChanged: {
    bar.syncAutoHide();
    bar.logVisibility();
  }

  readonly property var maskLocal: {
    if (!bar.settledHidden) {
      return { x: 0, y: 0, width: bar.width, height: bar.height };
    }
    if (bar.effMode === "visible" && bar.fullscreenHere) {
      return { x: 0, y: 0, width: 0, height: 0 };
    }
    const strip = BarVisibility.stripRect(bar.edge, {
      x: bar.baseX, y: bar.baseY, width: bar.width, height: bar.height
    }, 2);
    return {
      x: strip.x - bar.x,
      y: strip.y - bar.y,
      width: strip.width,
      height: strip.height
    };
  }

  property string lastVisibilityLog: ""

  function logVisibility(): void {
    const output = bar.outputName !== "" ? bar.outputName : "unknown";
    const state = bar.hiddenTarget ? "hidden" : "shown";
    const layer = BarVisibility.surfaceLayer(BarVisibility.hasAutoHide(Config.barEdges), bar.fullscreenHere);
    const line = "noir-shell: bar visibility edge=" + bar.edge
      + " mode=" + bar.effMode
      + " state=" + state
      + " zone=" + bar.frameGeom.insets[bar.edge]
      + " layer=" + layer + " on " + output;
    if (line === bar.lastVisibilityLog) {
      return;
    }
    bar.lastVisibilityLog = line;
    console.log(line);
  }

  onHiddenTargetChanged: bar.logVisibility()
  onFullscreenHereChanged: bar.logVisibility()
  readonly property var frameGeom: FrameLogic.computeInsets({
    screenWidth: targetScreen ? targetScreen.width : 1920,
    screenHeight: targetScreen ? targetScreen.height : 1080,
    style: Config.frameStyle,
    edgeModes: Config.barEdges,
    barHeight: Config.barHeight,
    barHeightExplicit: Config.barHeightExplicit,
    frameBorder: Config.frameBorder,
    frameRadius: Config.frameRadius
  })
  readonly property int barThickness: FrameLogic.barThickness(edge, Config.frameStyle, Config.barHeight, Config.barHeightExplicit)
  // Single narrow reference for every bar: icon-only cells are 28 wide and
  // shrink with the bar below that, so corner items share the same center
  // line (thickness / 2) at any height. Glyph centers never move.
  readonly property int iconButtonWidth: Math.min(barThickness, 28)
  // Optical nudge: trailing glyphs read slightly outward next to the side
  // bars (unread dots and asymmetric icon ink sit on the right side), so the
  // horizontal end groups sit 2 px further in, at every height.
  readonly property int trailingInset: 2

  readonly property var activeLayoutGroups: {
    return PluginHost.barItems[bar.edge] || { leading: [], center: [], trailing: [] };
  }

  function groupItems(groupName: string): var {
    return bar.activeLayoutGroups[groupName] || [];
  }

  function ownsItem(itemId: string): bool {
    return BarLayout.barOwnsItem(bar.edge, itemId, PluginHost.barItems);
  }

  // Owner-bound panels: each loads only in the bar that owns its item.
  // Null means this bar does not own the item; call sites treat that as closed.
  readonly property var audioPanel: audioPanelLoader.item
  readonly property var brightnessPanel: brightnessPanelLoader.item
  readonly property var notificationPanel: notificationPanelLoader.item
  readonly property var wifiPanel: wifiPanelLoader.item
  readonly property var vpnPanel: vpnPanelLoader.item
  readonly property var batteryPanel: batteryPanelLoader.item
  readonly property var updatesPanel: updatesPanelLoader.item
  readonly property var bluetoothPanel: bluetoothPanelLoader.item
  readonly property var systemPanel: systemPanelLoader.item
  readonly property var sessionMenu: sessionMenuLoader.item

  property var pluginBarItems: ({})

  function itemForId(itemId: string): Item {
    switch (itemId) {
    case "launcher": return launcherItem;
    case "workspaces": return dots;
    case "media": return mediaItem;
    case "clock": return clockItem;
    case "metrics": return metricsItem;
    case "tray": return trayRowLoader;
    case "wallpaper": return wallpaperItem;
    case "brightness": return brightnessItem;
    case "wifi": return wifiItem;
    case "battery": return batteryItem;
    case "bluetooth": return bluetoothItem;
    case "audio": return audioItem;
    case "weather": return weatherItem;
    case "notifications": return notificationItem;
    case "updates": return updatesItem;
    case "settings": return settingsItem;
    case "session": return sessionItem;
    case "sidebar": return sidebarItem;
    default: return bar.pluginBarItems[itemId] || null;
    }
  }

  function isItemHidden(itemId: string): bool {
    return (Config.barHiddenItems || []).indexOf(itemId) !== -1;
  }

  readonly property var itemVisibilityMap: {
    const visibleItems = {
      launcher: bar.ownsItem("launcher") && !bar.isItemHidden("launcher") && PluginHost.entryFor("local.noir-launcher") === null,
      workspaces: bar.ownsItem("workspaces") && !bar.isItemHidden("workspaces") && dots.shown,
      media: bar.ownsItem("media") && !bar.isItemHidden("media") && (bar.vertical ? bar.edgeStyle : bar.width >= 1000) && Config.barMedia && Media.available,
      metrics: bar.ownsItem("metrics") && !bar.isItemHidden("metrics") && (bar.vertical || bar.width >= 1400) && Config.barMetrics
        && (Metrics.cpu !== null || Metrics.memory !== null || Metrics.network !== null),
      tray: Config.barTray && bar.ownsItem("tray") && !bar.isItemHidden("tray") && trayRowLoader.active,
      wallpaper: bar.ownsItem("wallpaper") && !bar.isItemHidden("wallpaper"),
      brightness: bar.ownsItem("brightness") && !bar.isItemHidden("brightness"),
      wifi: bar.ownsItem("wifi") && !bar.isItemHidden("wifi"),
      battery: bar.ownsItem("battery") && !bar.isItemHidden("battery") && BatteryState.present,
      bluetooth: bar.ownsItem("bluetooth") && !bar.isItemHidden("bluetooth"),
      audio: bar.ownsItem("audio") && !bar.isItemHidden("audio"),
      weather: bar.ownsItem("weather") && !bar.isItemHidden("weather") && Config.barWeather && PluginHost.effectiveWeather && Config.weatherLocation !== null && Config.weatherLocation !== undefined,
      clock: bar.ownsItem("clock") && !bar.isItemHidden("clock"),
      notifications: bar.ownsItem("notifications") && !bar.isItemHidden("notifications"),
      updates: bar.ownsItem("updates") && !bar.isItemHidden("updates") && PluginHost.effectiveUpdates,
      settings: bar.ownsItem("settings") && !bar.isItemHidden("settings"),
      session: bar.ownsItem("session") && !bar.isItemHidden("session"),
      sidebar: bar.ownsItem("sidebar") && !bar.isItemHidden("sidebar")
    };
    for (const id of PluginHost.barEnabledIds) {
      visibleItems[id] = bar.ownsItem(id) && !bar.isItemHidden(id);
    }
    return visibleItems;
  }

  function itemVisible(itemId: string): bool {
    return Boolean(bar.itemVisibilityMap[itemId]);
  }
  // One hold for the auto-hide reveal: any of the bar's eleven panels open,
  // plus the menus and plugin panels that attach to this bar.
  readonly property bool panelOpen: PanelsLogic.anyPanelOpen(bar)
    || (sessionMenu?.open ?? false) || (systemPanel?.open ?? false)
    || (notificationPanel?.open ?? false) || itemMenu.open
    || (trayPanelLoader.item ? trayPanelLoader.item.open : false)
    || (trayMenuLoader.item ? trayMenuLoader.item.visible : false)
    || bar.anyPluginPanelOpen()

  // Invisible input shape for the surface mask: it follows the bar rect
  // while shown or sliding and shrinks to the reveal strip (or to zero)
  // once settled hidden. The HoverHandler on it drives the reveal.
  Item {
    id: maskShape

    opacity: 0
    x: bar.maskLocal.x
    y: bar.maskLocal.y
    width: bar.maskLocal.width
    height: bar.maskLocal.height

    HoverHandler {
      id: revealHover

      onHoveredChanged: console.log("noir-shell: bar reveal hover edge=" + bar.edge
        + " hovered=" + revealHover.hovered + " on " + bar.outputName
        + " mask=" + Math.round(maskShape.x) + "," + Math.round(maskShape.y) + " "
        + Math.round(maskShape.width) + "x" + Math.round(maskShape.height)
        + " bar=" + Math.round(bar.x) + "," + Math.round(bar.y) + " " + Math.round(bar.width) + "x" + Math.round(bar.height))
    }
  }
  // Per-icon tooltip of a plugin's custom bar item (key plus rows), or null.
  property var cellTooltip: null

  readonly property var tooltipTargets: [
    { item: launcherItem, key: "launcher" },
    { item: mediaItem, key: "media" },
    { item: metricsItem, key: "metrics" },
    { item: wallpaperItem, key: "wallpaper" },
    { item: brightnessItem, key: "brightness" },
    { item: wifiItem, key: "wifi" },
    { item: batteryItem, key: "battery" },
    { item: bluetoothItem, key: "bluetooth" },
    { item: audioItem, key: "audio" },
    { item: weatherItem, key: "weather" },
    { item: clockItem, key: "clock" },
    { item: notificationItem, key: "notifications" },
    { item: updatesItem, key: "updates" },
    { item: settingsItem, key: "settings" },
    { item: sessionItem, key: "session" },
    { item: sidebarItem, key: "sidebar" }
  ].concat(Object.keys(bar.pluginBarItems).map(id => {
    const slot = bar.pluginBarItems[id];
    const inner = slot && slot.tooltipTarget !== undefined ? slot.tooltipTarget : slot;
    return { item: inner, key: id };
  }))

  function closeContentPanels(): void {
    clockPanel.closeNow();
    mediaPanel.closeNow();
    weatherPanel.closeNow();
    settingsPanel.closeNow();
  }

  function closeOthers(keepId: string): bool {
    const panels = [
      clockPanel, mediaPanel, weatherPanel, settingsPanel,
      audioPanel, bluetoothPanel, brightnessPanel,
      wifiPanel, vpnPanel, batteryPanel, sessionMenu, systemPanel, notificationPanel, updatesPanel,
      itemMenu
    ];
    let closedAny = false;
    for (let i = 0; i < panels.length; i++) {
      const panel = panels[i];
      if (!panel || panel.panelId === keepId) {
        continue;
      }
      if (panel.open) {
        closedAny = true;
      }
      panel.open = false;
    }
    for (let j = 0; j < pluginPanels.count; j++) {
      const pluginPanel = pluginPanels.objectAt(j);
      if (pluginPanel && pluginPanel.panelId !== keepId) {
        if (pluginPanel.open) {
          closedAny = true;
        }
        pluginPanel.open = false;
      }
    }
    if (keepId !== "tray") {
      trayPanelLoader.item?.closeNow();
    }
    if (keepId !== "tray-menu") {
      trayMenuLoader.item?.closeNow();
    }
    if (keepId !== "" && bar.outputCoordinator) {
      bar.outputCoordinator.closeOthersOnOutput(bar.edge);
    }
    return closedAny;
  }

  property var _pendingPanel: null

  Timer {
    id: switchTimer
    repeat: false
    onTriggered: {
      if (bar._pendingPanel) {
        bar._pendingPanel.open = true;
        bar._pendingPanel = null;
      }
    }
  }

  function openWithSwitchDelay(panel): void {
    if (!panel) {
      return;
    }
    const delay = PanelMotion.switchDelayMs(Motion.speed(panel.motionSurface), Motion.exitMs, Motion.hoverMs);
    if (delay > 0) {
      bar._pendingPanel = panel;
      switchTimer.interval = delay;
      switchTimer.restart();
    } else {
      panel.open = true;
    }
  }

  function openPanel(id: string, anchor: Item): void {
    // The gear item and the bar middle click land here with "settings":
    // the presentation key decides, so route them to openSettings.
    if (id === "settings") {
      bar.openSettings("", anchor);
      return;
    }
    // A bar popover opening while the window is showing closes it.
    if (SettingsPages.windowOpen && SettingsPages.openPresentation === "window") {
      SettingsPages.close();
    }
    const current = clockPanel.open ? "clock" : (mediaPanel.open ? "media" : (weatherPanel.open ? "weather" : (settingsPanel.open ? "settings" : "")));
    const next = PanelsLogic.nextPanel(current, id);
    if (next === "") {
      closeOthers("");
      return;
    }
    if (!PanelsLogic.isKnownPanel(next)) {
      console.warn("noir-shell: panel " + id + " unknown");
      return;
    }
    const hadOther = closeOthers(next);
    let target = null;
    if (next === "clock") {
      clockPanel.trigger = anchor ? anchor : clockItem;
      target = clockPanel;
    } else if (next === "media") {
      mediaPanel.trigger = anchor ? anchor : mediaItem;
      target = mediaPanel;
    } else if (next === "weather") {
      weatherPanel.trigger = anchor ? anchor : weatherItem;
      target = weatherPanel;
    } else if (next === "settings") {
      settingsPanel.trigger = anchor ? anchor : settingsItem;
      target = settingsPanel;
    }
    if (target) {
      if (hadOther) {
        openWithSwitchDelay(target);
      } else {
        target.open = true;
      }
    }
  }

  function closeAllPanels(): void {
    closeContentPanels();
    audioPanel?.closeNow();
    bluetoothPanel?.closeNow();
    brightnessPanel?.closeNow();
    wifiPanel?.closeNow();
    vpnPanel?.closeNow();
    batteryPanel?.closeNow();
    sessionMenu?.closeNow();
    systemPanel?.closeNow();
    notificationPanel?.closeNow();
    updatesPanel?.closeNow();
    bar.closeAllPluginPanels();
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
    case "metrics":
      return TooltipLogic.metricsRows({
        cpuPercent: Config.systemCardsCpu ? Metrics.cpu : null,
        tempText: Config.systemCardsCpu && Metrics.temperature !== null ? Metrics.temperature + "°C" : "",
        memText: Config.systemCardsMemory && Metrics.memory !== null
          ? MetricsLogic.formatBytes(Metrics.memory.used) + " (" + Metrics.memory.percent + "%)" : "",
        diskText: Config.systemCardsDisk && Metrics.disk !== null
          ? MetricsLogic.formatDiskPrimary(Metrics.disk, Config.systemDiskMode) ?? "" : "",
        downText: Config.systemCardsNetwork && Metrics.network !== null ? MetricsLogic.formatRate(Metrics.network.down) : "",
        upText: Config.systemCardsNetwork && Metrics.network !== null ? MetricsLogic.formatRate(Metrics.network.up) : ""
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
    case "battery":
      return TooltipLogic.batteryRows({
        state: BatteryState.state,
        percent: BatteryState.percent,
        remaining: BatteryState.remaining
      });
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
    case "weather":
      return TooltipLogic.weatherRows({
        text: TooltipLogic.weatherText(Weather.state === "ready", Weather.data ? Weather.data.current : null, Config.weatherUnits)
      });
    case "settings":
      return TooltipLogic.settingsRows();
    case "sidebar":
      return { rows: [{ label: qsTr("Widget sidebar"), value: WidgetSidebar.open ? qsTr("Close sidebar") : qsTr("Open sidebar") }] };
    default: {
      const entry = PluginHost.entryFor(key);
      if (entry && entry.source === "local") {
        const nativeService = PluginHost.nativeFor(key);
        return { rows: nativeService && nativeService.tooltipRows ? nativeService.tooltipRows : [{ label: entry.name, value: nativeService && nativeService.barDescription ? nativeService.barDescription : PluginHost.countdown(key) || qsTr("Open plugin panel") }] };
      }
      return null;
    }
    }
  }

  implicitWidth: vertical ? barThickness : (targetScreen ? targetScreen.width : 1920)
  implicitHeight: vertical ? frameGeom.freeHeight : barThickness

  readonly property real glassAlpha: 0.5
  readonly property real effectiveAlpha: Config.barOpacity < 1 ? Config.barOpacity : (bar.edgeStyle ? 1 : (Config.barBlur ? glassAlpha : 1))
  readonly property alias itemPool: itemPool

  Item {
    id: itemPool
    visible: false
  }

  Component.onCompleted: {
    const size = vertical ? " width=" + bar.width : " height=" + bar.height;
    const outName = targetScreen ? targetScreen.name : "unknown";
    console.log("noir-shell: bar on " + outName + size + " edge=" + edge);
    console.log("noir-shell: clock " + clockItem.text);
    Qt.callLater(bar.logVisibility);
    if (bar.outputCoordinator && typeof bar.outputCoordinator.registerBar === "function") {
      bar.outputCoordinator.registerBar(bar.edge, bar);
    }
    Qt.callLater(() => {
      const loaded = [];
      if (audioPanel) {
        loaded.push("audio");
      }
      if (bluetoothPanel) {
        loaded.push("bluetooth");
      }
      if (brightnessPanel) {
        loaded.push("brightness");
      }
      if (wifiPanel) {
        loaded.push("wifi");
      }
      if (vpnPanel) {
        loaded.push("vpn");
      }
      if (batteryPanel) {
        loaded.push("battery");
      }
      if (updatesPanel) {
        loaded.push("updates");
      }
      if (sessionMenu) {
        loaded.push("session");
      }
      if (systemPanel) {
        loaded.push("metrics");
      }
      if (notificationPanel) {
        loaded.push("notifications");
      }
      for (let i = 0; i < pluginPanels.count; i++) {
        const panel = pluginPanels.objectAt(i);
        if (panel) {
          loaded.push(panel.pluginId);
        }
      }
      const output = bar.targetScreen ? bar.targetScreen.name : "";
      console.debug("noir-shell: bar panels " + output + " " + bar.edge + " " + loaded.join(","));
    });
  }

  Component.onDestruction: {
    if (bar.outputCoordinator && typeof bar.outputCoordinator.unregisterBar === "function") {
      bar.outputCoordinator.unregisterBar(bar.edge, bar);
    }
  }

  function barScreenOrigin(): var {
    const sw = bar.targetScreen ? bar.targetScreen.width : 1920;
    const sh = bar.targetScreen ? bar.targetScreen.height : 1080;
    const bx = bar.edge === "right" ? (sw - bar.width) : 0;
    const by = bar.edge === "bottom"
      ? (sh - bar.height)
      : ((bar.vertical && bar.height < sh) ? bar.frameGeom.insets.top : 0);
    return { x: bx, y: by };
  }

  function toScreenCoords(localX: real, localY: real): var {
    const origin = barScreenOrigin();
    return { x: origin.x + localX, y: origin.y + localY };
  }

  function itemIdAt(localX: real, localY: real): string {
    const groups = ["leading", "center", "trailing"];
    for (let g = 0; g < groups.length; g++) {
      const ids = bar.groupItems(groups[g]);
      for (let i = 0; i < ids.length; i++) {
        const id = ids[i];
        if (!bar.itemVisible(id)) {
          continue;
        }
        const item = bar.itemForId(id);
        if (!item || item.width <= 0 || item.height <= 0) {
          continue;
        }
        const pt = item.mapToItem(bar, 0, 0);
        if (localX >= pt.x && localX <= pt.x + item.width && localY >= pt.y && localY <= pt.y + item.height) {
          return id;
        }
      }
    }
    return "";
  }

  function groupSnapshot(groupName: string, groupContainer: Item, origin: var): var {
    const ids = bar.groupItems(groupName);
    const items = [];
    for (let i = 0; i < ids.length; i++) {
      const id = ids[i];
      if (!bar.itemVisible(id)) {
        continue;
      }
      const item = bar.itemForId(id);
      if (!item || item.width <= 0 || item.height <= 0) {
        continue;
      }
      const pt = item.mapToItem(bar, 0, 0);
      items.push({
        id: id,
        index: i,
        x: origin.x + pt.x,
        y: origin.y + pt.y,
        width: item.width,
        height: item.height
      });
    }
    return {
      x: origin.x + groupContainer.x,
      y: origin.y + groupContainer.y,
      width: groupContainer.width,
      height: groupContainer.height,
      items: items
    };
  }

  function barSnapshot(): var {
    const origin = barScreenOrigin();
    return {
      edge: bar.edge,
      x: origin.x,
      y: origin.y,
      width: bar.width,
      height: bar.height,
      vertical: bar.vertical,
      groups: {
        leading: groupSnapshot("leading", leftGroup, origin),
        center: groupSnapshot("center", centerGroup, origin),
        trailing: groupSnapshot("trailing", rightGroup, origin)
      }
    };
  }

  Connections {
    target: bar.outputCoordinator

    function onCloseOthersOnOutput(sourceEdge: string): void {
      if (sourceEdge !== bar.edge) {
        bar.closeAllPanels();
      }
    }

    function onOpenSettingsOnOutput(pageId: string, returnFocusItem: var): void {
      if (bar.ownsItem("settings")) {
        bar.openSettings(pageId, returnFocusItem);
      }
    }
  }

  Connections {
    target: PluginHost

    function onSettingsRequested(id: string): void {
      const panel = bar.pluginPanelFor(id);
      if (panel && panel.open) {
        bar.openSettings("plugin-" + id, bar.pluginIconItem(id));
      }
    }
  }

  // Auto-hide plate reaches past the screen edge, so the elastic overshoot
  // of the reveal never leaves a gap between the bar and the edge.
  readonly property real platePad: BarVisibility.platePad(bar.effMode, bar.barThickness)

  Rectangle {
    id: strip

    x: bar.edge === "left" ? -bar.platePad : 0
    y: bar.edge === "top" ? -bar.platePad : 0
    width: parent.width + (bar.vertical ? bar.platePad : 0)
    height: parent.height + (bar.vertical ? 0 : bar.platePad)
    color: Qt.alpha(Theme.background, bar.effectiveAlpha)

    MouseArea {
      id: stripMouse

      property real wheelDelta: 0

      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
      onPressed: mouse => {
        if (mouse.button === Qt.LeftButton && bar.panelOpen) {
          bar.closeAllPanels();
          mouse.accepted = true;
        }
      }
      onClicked: mouse => {
        if (mouse.button === Qt.LeftButton) {
          return;
        }
        panelClickAnchor.x = bar.vertical ? 0 : Math.max(0, Math.min(bar.width - panelClickAnchor.width, mouse.x - panelClickAnchor.width / 2));
        panelClickAnchor.y = bar.vertical ? Math.max(0, Math.min(bar.height - panelClickAnchor.height, mouse.y - panelClickAnchor.height / 2)) : 0;
        const panelId = PanelsLogic.clickPanelId(mouse.button);
        if (panelId !== "") {
          bar.openPanel(panelId, panelClickAnchor);
        }
      }
      onWheel: wheel => {
        if (!Config.barWorkspaces || !Workspaces.available) {
          return;
        }
        const rawDelta = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
        if (rawDelta === 0) {
          return;
        }
        stripMouse.wheelDelta += rawDelta;
        const steps = stripMouse.wheelDelta > 0
          ? Math.floor(stripMouse.wheelDelta / 120)
          : Math.ceil(stripMouse.wheelDelta / 120);
        if (steps !== 0) {
          stripMouse.wheelDelta -= steps * 120;
          const outputName = bar.targetScreen ? bar.targetScreen.name : "";
          Workspaces.stepWorkspace(outputName, -steps);
        }
        wheel.accepted = true;
      }
    }
  }

  // Concave joins of a revealed auto-hide bar: they follow the frame radius
  // and meet the visible bars or the border band, like the frame corners.
  Repeater {
    model: bar.edgeStyle && bar.effMode === "auto-hide"
      ? BarVisibility.joinFlares(bar.edge, { width: bar.width, height: bar.height },
        bar.frameGeom.insets, bar.frameGeom.radius)
      : []

    ConcaveFlare {
      required property var modelData

      arcCenter: modelData.arcCenter
      x: modelData.x
      y: modelData.y
      radius: bar.frameGeom.radius
      fillColor: Qt.alpha(Theme.background, bar.effectiveAlpha)
      opacity: BarVisibility.reveal(bar.effMode, bar.slide)
    }
  }

  Rectangle {
    visible: !bar.edgeStyle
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
    precision: Config.barClockShowSeconds || CalendarLogic.patternHasSeconds(Config.barClockCustomFormat)
      ? SystemClock.Seconds
      : SystemClock.Minutes
  }

  property bool launcherError: false
  property bool audioSettingsError: false
  property bool bluetoothSettingsError: false
  property bool sessionError: false
  property string sessionFailedAction: ""
  function openSettings(pageId: string, returnFocusItem: var): void {
    if (!bar.ownsItem("settings") && !returnFocusItem && bar.outputCoordinator) {
      bar.outputCoordinator.openSettingsOnOutput(pageId, returnFocusItem);
      return;
    }
    const id = pageId || "";
    // Toggle whatever is showing: the attached panel or the window.
    // A key change while open never opens the other side by itself.
    if (id === "" && settingsPanel.open) {
      closeOthers("");
      return;
    }
    if (id === "" && SettingsPages.windowOpen && SettingsPages.openPresentation === "window") {
      SettingsPages.close();
      return;
    }
    SettingsPages.returnFocusItem = returnFocusItem ? returnFocusItem : null;
    SettingsPages.targetScreen = bar.screen ? bar.screen : null;
    SettingsPages.open(id, "");
    if (SettingsPages.windowOpen && SettingsPages.openPresentation !== "window") {
      // Attached panel presentation: open it like the other panels.
      const anchor = returnFocusItem ? returnFocusItem : settingsItem;
      const hadOther = closeOthers("settings");
      settingsPanel.returnFocusTarget = returnFocusItem ? returnFocusItem : null;
      settingsPanel.trigger = anchor;
      if (hadOther) {
        openWithSwitchDelay(settingsPanel);
      } else {
        settingsPanel.open = true;
      }
    }
  }

  Connections {
    target: SettingsPages

    // Opening Settings closes every popover, so none stays open above it.
    function onOpenRequested(): void {
      bar.closeAllPanels();
    }

    function onPanelOpenRequested(pageId: string): void {
      if (!bar.ownsItem("settings")) {
        return;
      }
      const activeOutput = WidgetSidebar.activeOutput;
      if (activeOutput !== "" && bar.screen && bar.screen.name !== activeOutput) {
        return;
      }
      if (activeOutput === "") {
        const targetScreen = WidgetsLogic.widgetScreen(Quickshell.screens, Config.barMonitor);
        if (targetScreen && bar.screen && bar.screen !== targetScreen) {
          return;
        }
      }
      SettingsPages.open(pageId, "panel");
      settingsPanel.returnFocusTarget = null;
      settingsPanel.trigger = settingsItem;
      settingsPanel.open = true;
    }
  }

  function openItemMenu(itemId: string, item: Item): void {
    if (!item || !BarLayout.isKnownItem(itemId)) {
      return;
    }
    bar.closeOthers("bar-item-menu");
    itemMenu.itemId = itemId;
    itemMenu.returnFocusTarget = item;
    itemMenu.trigger = item;
    itemMenu.open = true;
  }

  BarItemMenu {
    id: itemMenu

    trigger: bar
    barEdge: bar.edge
    barWindow: bar
    onHideRequested: itemId => {
      Config.setKey(["bar", "hidden_items"], BarLayout.toggleHiddenItem(Config.barHiddenItems, itemId));
    }
    onSettingsRequested: (pageId, returnFocusItem) => {
      bar.openSettings(pageId, returnFocusItem);
    }
  }

  Instantiator {
    model: bar.tooltipTargets

    delegate: QtObject {
      required property var modelData
      readonly property var conn: Connections {
        target: modelData.item && typeof modelData.item.rightClicked === "function" ? modelData.item : null
        function onRightClicked(): void {
          bar.openItemMenu(modelData.key, modelData.item);
        }
      }
    }
  }

  function openPowerSettings(): void {
    batteryPanel?.closeNow();
    bar.openSettings("power", settingsItem);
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

  DragHandler {
    id: dragCatcher

    property string activeItemId: ""

    target: null
    acceptedButtons: Qt.LeftButton
    acceptedModifiers: Qt.MetaModifier
    grabPermissions: PointerHandler.CanTakeOverFromAnything
    dragThreshold: 4

    onActiveChanged: {
      if (active) {
        const p = centroid.position;
        const hitId = bar.itemIdAt(p.x, p.y);
        if (hitId === "") {
          return;
        }
        activeItemId = hitId;
        bar.closeAllPanels();
        barTooltip.hideNow();
        const pos = bar.toScreenCoords(p.x, p.y);
        if (bar.outputCoordinator && typeof bar.outputCoordinator.beginBarDrag === "function") {
          bar.outputCoordinator.beginBarDrag(hitId, bar.edge, pos.x, pos.y);
        }
      } else if (activeItemId !== "") {
        activeItemId = "";
        if (bar.outputCoordinator) {
          bar.outputCoordinator.endBarDrag(true);
        }
      }
    }

    onTranslationChanged: {
      if (!active || activeItemId === "" || !bar.outputCoordinator) {
        return;
      }
      const pos = bar.toScreenCoords(centroid.position.x, centroid.position.y);
      bar.outputCoordinator.updateBarDrag(pos.x, pos.y);
    }
  }

  GridLayout {
    id: leftGroup

    anchors.left: bar.vertical ? undefined : parent.left
    anchors.leftMargin: !bar.vertical && bar.frameGeom.insets.left > Config.frameBorder ? Math.max(0, Math.round((bar.frameGeom.insets.left - 28) / 2)) : 8
    anchors.verticalCenter: bar.vertical ? undefined : parent.verticalCenter
    anchors.horizontalCenter: bar.vertical ? parent.horizontalCenter : undefined
    anchors.top: bar.vertical ? parent.top : undefined
    anchors.topMargin: 8
    height: bar.vertical ? implicitHeight : parent.height
    columns: bar.vertical ? 1 : 32
    rowSpacing: 6
    columnSpacing: 5

    Repeater {
      model: bar.groupItems("leading")
      BarGroupProxy {
        itemId: modelData
        barWindow: bar
      }
    }
  }

  BarItem {
    id: launcherItem

    visible: bar.ownsItem("launcher") && PluginHost.entryFor("local.noir-launcher") === null
    iconName: "layout-grid"
      accent: true
      error: bar.launcherError
      accessibleName: "Launcher"
      Accessible.description: bar.launcherError ? qsTr("The launcher could not start") : qsTr("Open the launcher")
      onClicked: {
        wifiPanel?.closeNow();
        vpnPanel?.closeNow();
        trayPanelLoader.item?.closeNow();
        updatesPanel?.closeNow();
        trayMenuLoader.item?.closeNow();
        brightnessPanel?.closeNow();
        notificationPanel?.closeNow();
        Launcher.run();
      }
    }

    WorkspaceDots {
      id: dots

      visible: bar.ownsItem("workspaces") && shown
      outputName: bar.targetScreen ? bar.targetScreen.name : ""
      vertical: bar.vertical
    }

    BarItem {
      id: mediaItem

      property string shownTitle: Media.title
      readonly property bool spectrumVisible: VisualizerLogic.surfaceVisible(CavaSpectrum.barEligible, CavaSpectrum.hasFrame)

      function syncVisualizerDemand(): void {
        const holder = parent;
        const owned = holder !== null && holder !== bar && holder !== bar.itemPool
          && holder.itemId === "media" && holder.itemShown === true;
        if (owned) {
          CavaSpectrum.addBarConsumer(bar);
        } else {
          CavaSpectrum.removeBarConsumer(bar);
        }
      }

      visible: bar.ownsItem("media") && (bar.vertical ? bar.edgeStyle : bar.width >= 1000) && Config.barMedia && Media.available
      onVisibleChanged: syncVisualizerDemand()
      onParentChanged: syncVisualizerDemand()
      Component.onCompleted: syncVisualizerDemand()
      Component.onDestruction: CavaSpectrum.removeBarConsumer(bar)

      Connections {
        target: bar
        function onItemVisibilityMapChanged(): void {
          mediaItem.syncVisualizerDemand();
        }
      }
      leftPadding: bar.vertical ? 0 : 12
      rightPadding: bar.vertical ? 0 : 16
      iconName: "music"
      font.weight: Font.Medium
      font.pixelSize: 14
      active: mediaPanel.open
      opacity: Media.state === "playing" ? 1 : 0.6
      contentItem: Item {
        implicitWidth: mediaRow.implicitWidth
        implicitHeight: mediaRow.implicitHeight

        Row {
          id: mediaRow

          anchors.centerIn: parent
          spacing: bar.vertical ? 0 : 8

          Item {
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16

            Ui.Icon {
              anchors.fill: parent
              name: "music"
              tint: Theme.foreground
              visible: !mediaItem.spectrumVisible
            }

            MediaVisualizer {
              anchors.fill: parent
              bands: 6
              spectrum: CavaSpectrum.frame
              intensity: Config.visualizerIntensity
              colorStyle: Config.visualizerColor
              shape: Config.visualizerShape
              visible: mediaItem.spectrumVisible
            }
          }

          Item {
            id: titleClip

            visible: !bar.vertical
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(titleText.implicitWidth, MediaLogic.MARQUEE_MAX_WIDTH)
            height: titleText.implicitHeight
            clip: true

            readonly property real overflow: MediaLogic.marqueeOverflow(titleText.implicitWidth, width)
            readonly property bool scrolling: MediaLogic.marqueeScrolling(overflow, Media.state === "playing", Motion.speed("bar"))

            Text {
              id: titleText

              width: titleClip.scrolling ? implicitWidth : Math.min(implicitWidth, MediaLogic.MARQUEE_MAX_WIDTH)
              color: Theme.foreground
              font: mediaItem.font
              text: mediaItem.shownTitle
              elide: Text.ElideRight
              verticalAlignment: Text.AlignVCenter
            }

            SequentialAnimation {
              id: marquee

              loops: Animation.Infinite
              running: titleClip.scrolling
              onRunningChanged: {
                if (!running) {
                  titleText.x = 0;
                }
              }

              PauseAnimation {
                duration: MediaLogic.MARQUEE_PAUSE_MS
              }
              NumberAnimation {
                target: titleText
                property: "x"
                to: -titleClip.overflow
                duration: MediaLogic.marqueeDurationMs(titleClip.overflow)
                easing.type: Easing.Linear
              }
              PauseAnimation {
                duration: MediaLogic.MARQUEE_PAUSE_MS
              }
              PropertyAction {
                target: titleText
                property: "x"
                value: 0
              }
            }
          }
        }
      }
      accessibleName: "Media"
      Accessible.description: Media.available ? MediaLogic.describe(Media.state, Media.title, Media.artist) : qsTr("No media playing")

      Behavior on opacity {
        Ui.EaseNumber {
          kind: "hover"
          surface: "bar"
        }
      }

      onShownTitleChanged: {
        if (Motion.speed("bar") !== 0) {
          titleFadeOut.restart();
        }
      }

      SequentialAnimation {
        id: titleFadeOut
        Ui.EaseNumber {
          target: mediaItem.contentItem
          property: "opacity"
          to: 0
          kind: "exit"
          surface: "bar"
        }
        Ui.EaseNumber {
          target: mediaItem.contentItem
          property: "opacity"
          to: 1
          kind: "enter"
          surface: "bar"
        }
      }

      onClicked: bar.openPanel("media", null)

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          Media.playPause();
        }
      }
    }
  GridLayout {
    id: centerGroup

    anchors.centerIn: parent
    height: bar.vertical ? implicitHeight : parent.height
    columns: bar.vertical ? 1 : 32
    rowSpacing: 8
    columnSpacing: 12

    Repeater {
      model: bar.groupItems("center")
      BarGroupProxy {
        itemId: modelData
        barWindow: bar
      }
    }
  }

  BarItem {
    id: metricsItem

    // True when the config and the layout ask for the item, before any value
    // arrives. Metrics samples only while a reader like this one exists.
    readonly property bool readsMetrics: bar.ownsItem("metrics") && (bar.vertical || bar.width >= 1400) && Config.barMetrics

    onReadsMetricsChanged: {
      if (readsMetrics) {
        Metrics.addReader(metricsItem);
      } else {
        Metrics.removeReader(metricsItem);
      }
    }
    Component.onCompleted: {
      if (readsMetrics) {
        Metrics.addReader(metricsItem);
      }
    }
    Component.onDestruction: Metrics.removeReader(metricsItem)

    visible: bar.ownsItem("metrics") && (bar.vertical || bar.width >= 1400) && Config.barMetrics
      && ((Config.systemCardsCpu && Metrics.cpu !== null) || (Config.systemCardsMemory && Metrics.memory !== null)
        || (Config.systemCardsNetwork && Metrics.network !== null) || (Config.systemCardsDisk && Metrics.disk !== null))
    active: systemPanel?.open ?? false
    accessibleName: "System"
    Accessible.description: {
      const parts = [];
      if (Config.systemCardsCpu && Metrics.cpu !== null) {
        parts.push(qsTr("CPU %1 percent").arg(Metrics.cpu));
      }
      if (Config.systemCardsMemory && Metrics.memory !== null) {
        parts.push(qsTr("%1 memory used").arg(MetricsLogic.formatBytes(Metrics.memory.used)));
      }
      if (Config.systemCardsNetwork && Metrics.network !== null) {
        parts.push(qsTr("%1 download").arg(MetricsLogic.formatRate(Metrics.network.down)));
      }
      if (Config.systemCardsDisk && Metrics.disk !== null) {
        const diskText = MetricsLogic.formatDiskPrimary(Metrics.disk, Config.systemDiskMode);
        if (diskText !== null) {
          parts.push(qsTr("Disk %1").arg(diskText));
        }
      }
      return parts.join(", ");
    }
    onClicked: {
      if (!systemPanel) {
        return;
      }
      bar.closeOthers("system");
      systemPanel.open = !systemPanel.open;
    }

    contentItem: Item {
      implicitWidth: metricsRow.implicitWidth
      implicitHeight: metricsRow.implicitHeight

      Row {
        id: metricsRow

        anchors.centerIn: parent
        spacing: 12

      Ui.Icon {
        visible: bar.vertical
        anchors.verticalCenter: parent.verticalCenter
        name: "cpu"
      }

      Row {
        visible: !bar.vertical && Config.systemCardsCpu && Metrics.cpu !== null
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
        visible: !bar.vertical && Config.systemCardsMemory && Metrics.memory !== null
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
        visible: !bar.vertical && Config.systemCardsNetwork && Metrics.network !== null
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

      Row {
        visible: !bar.vertical && Config.systemCardsDisk && Metrics.disk !== null
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Ui.Icon {
          anchors.verticalCenter: parent.verticalCenter
          name: "hard-drive"
          tint: Theme.foreground
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          color: Theme.foreground
          font.family: "JetBrains Mono"
          font.pixelSize: 13
          text: MetricsLogic.formatDiskPrimary(Metrics.disk, Config.systemDiskMode) ?? ""
        }
      }
      }
    }
  }

  BarItem {
    id: wallpaperItem

    visible: bar.ownsItem("wallpaper")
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
    id: weatherItem

    leftPadding: bar.vertical ? 0 : 8
    rightPadding: bar.vertical ? 0 : 8
    visible: bar.ownsItem("weather") && Config.barWeather && PluginHost.effectiveWeather && Config.weatherLocation !== null && Config.weatherLocation !== undefined
    iconName: Weather.state === "ready" && Weather.data ? WeatherLogic.iconName(Weather.data.current.code, Weather.data.current.isDay) : "cloud"
    text: bar.vertical ? "" : (Weather.state === "ready" && Weather.data ? WeatherLogic.formatTemperature(Weather.data.current.temperature) : "--")
    active: weatherPanel.open
    accessibleName: qsTr("Weather")
    Accessible.description: Weather.state === "ready" && Weather.data
      ? WeatherLogic.formatTemperature(Weather.data.current.temperature) + " " + WeatherLogic.conditionShort(Weather.data.current.code)
      : qsTr("Open the weather")
    onClicked: bar.openPanel("weather", null)

    contentItem: Item {
      implicitWidth: weatherGrid.implicitWidth
      implicitHeight: weatherGrid.implicitHeight

      GridLayout {
        id: weatherGrid

        anchors.centerIn: parent
        columns: bar.vertical ? 1 : 2
        rowSpacing: 2
        columnSpacing: 6

        Ui.Icon {
          Layout.alignment: Qt.AlignCenter
          width: 16
          height: 16
          name: weatherItem.iconName
          tint: Theme.foreground
        }

        Text {
          Layout.alignment: Qt.AlignCenter
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: bar.vertical ? 11 : 13
          text: Weather.state === "ready" && Weather.data ? WeatherLogic.formatTemperature(Weather.data.current.temperature) : "--"
        }
      }
    }
  }

  BarItem {
    id: clockItem

    readonly property string activePattern: Config.barClockCustomFormat.trim() !== ""
      ? Config.barClockCustomFormat.trim()
      : CalendarLogic.defaultBarPattern(Qt.locale(), Config.barClockFormat, Config.barClockShowDate, Config.barClockShowSeconds)
    readonly property string clockTime: CalendarLogic.formatCustomClock(clock.date, activePattern)
    readonly property string clockText: clockTime

    leftPadding: bar.vertical ? 0 : 8
    rightPadding: bar.vertical ? 0 : 8
    visible: bar.ownsItem("clock")
    text: clockText
    active: clockPanel.open && clockPanel.trigger === clockItem
    accessibleName: clockText
    Accessible.description: clockPanel.open
      ? qsTr("%1. Use Left and Right to change month, Home for this month, and Escape to close.").arg(clockPanel.monthLabel)
      : qsTr("Open the calendar")
    onClicked: bar.openPanel("clock", null)

    contentItem: Item {
      implicitWidth: timeLayout.implicitWidth
      implicitHeight: timeLayout.implicitHeight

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
          visible: bar.vertical
          Layout.alignment: Qt.AlignCenter
          color: Theme.foreground
          font.family: "JetBrains Mono"
          font.pixelSize: 13
          text: Qt.formatTime(clock.date, "mm")
        }
      }
    }
  }

  GridLayout {
    id: rightGroup

    readonly property int itemWidth: bar.vertical ? bar.iconButtonWidth : 28

    anchors.right: bar.vertical ? undefined : parent.right
    anchors.rightMargin: (!bar.vertical && bar.frameGeom.insets.right > Config.frameBorder ? Math.max(0, Math.round((bar.frameGeom.insets.right - rightGroup.itemWidth) / 2)) : 12) + bar.trailingInset
    anchors.verticalCenter: bar.vertical ? undefined : parent.verticalCenter
    anchors.horizontalCenter: bar.vertical ? parent.horizontalCenter : undefined
    anchors.bottom: bar.vertical ? parent.bottom : undefined
    anchors.bottomMargin: 8
    height: bar.vertical ? implicitHeight : parent.height
    columns: bar.vertical ? 1 : 32
    rowSpacing: 6
    columnSpacing: 4

    Repeater {
      model: bar.groupItems("trailing")
      BarGroupProxy {
        itemId: modelData
        barWindow: bar
      }
    }
  }

  Loader {
    id: trayRowLoader

    active: Config.barTray && bar.ownsItem("tray") && !bar.isItemHidden("tray")
    sourceComponent: TrayRow {
      vertical: bar.vertical
      barEdge: bar.edge
      suppressTooltips: bar.panelOpen
      panelOpen: trayPanelLoader.item ? trayPanelLoader.item.open : false
      menu: trayMenuLoader.item
    }
  }

  Connections {
    target: trayRowLoader.item
    function onChevronClicked() {
      bar.closeOthers("tray");
      Wallpaper.closePicker();
      if (trayPanelLoader.item) {
        trayPanelLoader.item.open = !trayPanelLoader.item.open;
      }
    }
  }

  BarItem {
    id: brightnessItem

    visible: bar.ownsItem("brightness")
    iconName: "sun"
      active: brightnessPanel?.open ?? false
      accessibleName: "Brightness"
      Accessible.description: {
        const header = Brightness.headerPercent;
        return header !== "" ? qsTr("Brightness %1 percent").arg(header.replace("%", "")) : qsTr("Open the brightness panel");
      }
      onClicked: {
        if (!brightnessPanel) {
          return;
        }
        bar.closeOthers("brightness");
        brightnessPanel.open = !brightnessPanel.open;
      }
    }

    BarItem {
      id: wifiItem

      visible: bar.ownsItem("wifi")
      iconName: WifiLogic.barIconName(WifiState.state, WifiState.strength)
      iconTint: WifiState.state === "unavailable" ? Theme.mutedForeground : Theme.foreground
      active: wifiPanel?.open ?? false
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
        if (!wifiPanel) {
          return;
        }
        bar.closeOthers("wifi");
        wifiPanel.open = !wifiPanel.open;
      }
    }

    BarItem {
      id: batteryItem

      readonly property bool isLow: BatteryState.state === "low"

      visible: bar.ownsItem("battery") && BatteryState.present
      iconName: BatteryLogic.barIcon(BatteryState.state, BatteryState.percent)
      iconTint: batteryItem.isLow ? Theme.destructive : Theme.foreground
      textTint: batteryItem.isLow ? Theme.destructive : Theme.foreground
      text: bar.vertical ? "" : BatteryState.percent + "%" + (batteryItem.isLow ? " Low" : "")
      font.family: "JetBrains Mono"
      font.pixelSize: 13
      active: batteryPanel?.open ?? false
      accessibleName: "Battery"
      Accessible.description: {
        const detail = BatteryState.percent + "%";
        if (BatteryState.state === "unavailable") {
          return qsTr("Battery is not available");
        }
        if (BatteryState.remaining !== "") {
          return detail + ", " + BatteryState.badge + ", " + BatteryState.remaining;
        }
        return detail + ", " + BatteryState.badge;
      }
      onClicked: {
        if (!batteryPanel) {
          return;
        }
        bar.closeOthers("battery");
        batteryPanel.open = !batteryPanel.open;
      }
    }

    BarItem {
      id: bluetoothItem

      visible: bar.ownsItem("bluetooth")
      iconName: BluetoothLogic.barIconName(BluetoothState.state)
      iconTint: BluetoothState.state === "unavailable" ? Theme.mutedForeground : Theme.foreground
      active: bluetoothPanel?.open ?? false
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
        if (!bluetoothPanel) {
          return;
        }
        bar.closeOthers("bluetooth");
        bluetoothPanel.open = !bluetoothPanel.open;
      }
    }

    BarItem {
      id: audioItem

      property real wheelDelta: 0

      visible: bar.ownsItem("audio")
      iconName: Audio.available ? AudioLogic.iconName(Audio.volume, Audio.muted || Audio.sourceMuted) : "volume-x"
      iconTint: Audio.available ? Theme.foreground : Theme.mutedForeground
      active: audioPanel?.open ?? false
      opacity: (Audio.muted || Audio.sourceMuted) ? 0.6 : 1
      error: bar.audioSettingsError

      Behavior on opacity {
        Ui.EaseNumber {
          kind: "hover"
          surface: "bar"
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
        if (!audioPanel) {
          return;
        }
        bar.closeOthers("audio");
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
      id: notificationItem

      visible: bar.ownsItem("notifications")
      iconName: Notifications.dnd ? "bell-off" : "bell"
      badge: !Notifications.dnd && Notifications.unseen > 0
      active: notificationPanel?.open ?? false
      accessibleName: qsTr("Notifications")
      Accessible.description: NotificationsLogic.bellDescription(Notifications.entries.length, Notifications.dnd)
      onClicked: {
        if (!notificationPanel) {
          return;
        }
        bar.closeOthers("notifications");
        notificationPanel.open = !notificationPanel.open;
      }

      TapHandler {
        acceptedButtons: Qt.MiddleButton
        onTapped: Notifications.dnd = !Notifications.dnd
      }
    }

    UpdatesBarItem {
      id: updatesItem

      visible: bar.ownsItem("updates") && PluginHost.effectiveUpdates
    }

    Instantiator {
      model: PluginHost.barEnabledIds

      // Plugin slot: one single-icon BarItem, unless the native service
      // provides its own barComponent (a multi-icon row like the tray),
      // which renders instead and asks for the panel via requestPanel.
      delegate: Item {
        id: pluginSlot

        required property string modelData
        parent: itemPool
        visible: bar.itemVisible(modelData)
        implicitWidth: customBar.item ? customBar.item.implicitWidth : singleIcon.implicitWidth
        implicitHeight: customBar.item ? customBar.item.implicitHeight + (bar.vertical ? 12 : 0) : 28
        readonly property var nativeService: PluginHost.nativeFor(modelData)
        readonly property bool hasCustomBar: !!(nativeService && nativeService.barComponent)
        readonly property Item tooltipTarget: hasCustomBar ? null : singleIcon

        BarItem {
          id: singleIcon

          anchors.fill: parent
          visible: !pluginSlot.hasCustomBar
          leftPadding: 6
          rightPadding: 6
          iconName: pluginSlot.nativeService && pluginSlot.nativeService.barIcon ? pluginSlot.nativeService.barIcon : PluginHost.iconFor(pluginSlot.modelData)
          readonly property string countdown: PluginHost.countdown(pluginSlot.modelData)
          active: bar.pluginPanelFor(pluginSlot.modelData)?.open ?? false
          iconTint: pluginSlot.nativeService && pluginSlot.nativeService.barColor !== undefined ? pluginSlot.nativeService.barColor : countdown === "" ? Theme.foreground : Theme.primary
          textTint: pluginSlot.nativeService ? Theme.foreground : Theme.primary
          text: bar.vertical ? "" : pluginSlot.nativeService ? pluginSlot.nativeService.barText || "" : countdown
          progress: !bar.vertical && pluginSlot.nativeService && typeof pluginSlot.nativeService.barProgress === "number" ? pluginSlot.nativeService.barProgress : -1
          contentItem.opacity: pluginSlot.nativeService && typeof pluginSlot.nativeService.barOpacity === "number" ? pluginSlot.nativeService.barOpacity : 1
          font.family: "JetBrains Mono"
          font.pixelSize: 12
          focusPolicy: Qt.StrongFocus
          accessibleName: {
            const entry = PluginHost.entryFor(pluginSlot.modelData);
            return entry ? entry.name : pluginSlot.modelData;
          }
          Accessible.description: pluginSlot.nativeService && pluginSlot.nativeService.barDescription ? pluginSlot.nativeService.barDescription : countdown === "" ? qsTr("Open plugin panel") : qsTr("Time remaining: %1").arg(countdown)
          Keys.onLeftPressed: if (pluginSlot.nativeService && typeof pluginSlot.nativeService.cycle === "function") pluginSlot.nativeService.cycle(-1)
          Keys.onRightPressed: if (pluginSlot.nativeService && typeof pluginSlot.nativeService.cycle === "function") pluginSlot.nativeService.cycle(1)
          TapHandler {
            enabled: !!pluginSlot.nativeService && typeof pluginSlot.nativeService.cycle === "function"
            acceptedButtons: Qt.MiddleButton
            onTapped: pluginSlot.nativeService.cycle(1)
          }
          onClicked: {
            if (pluginSlot.nativeService && typeof pluginSlot.nativeService.activate === "function") {
              pluginSlot.nativeService.activate();
            } else {
              bar.openPluginPanel(pluginSlot.modelData);
            }
          }
        }

        Loader {
          id: customBar

          anchors.centerIn: parent
          width: item ? item.implicitWidth : 0
          height: item ? item.implicitHeight : 28
          active: pluginSlot.hasCustomBar
          sourceComponent: pluginSlot.hasCustomBar ? pluginSlot.nativeService.barComponent : null
          onLoaded: pluginSlot.syncCustomBar()
        }

        Connections {
          target: bar
          function onVerticalChanged(): void {
            pluginSlot.syncCustomBar();
          }
          function onAnyPanelOpenChanged(): void {
            pluginSlot.syncCustomBar();
          }
        }

        // A custom bar item reports the icon under the pointer through
        // hoveredCell; the plugin's tooltip rows show for that icon.
        property Item tooltipCell: null

        Connections {
          target: customBar.item
          ignoreUnknownSignals: true
          function onHoveredCellChanged(): void {
            const cell = customBar.item.hoveredCell;
            if (cell) {
              pluginSlot.tooltipCell = cell;
              bar.cellTooltip = cell.tooltipRows ? { key: pluginSlot.modelData, rows: cell.tooltipRows } : null;
              barTooltip.requestShow(cell, pluginSlot.modelData);
            } else if (pluginSlot.tooltipCell) {
              barTooltip.scheduleHide(pluginSlot.tooltipCell);
              pluginSlot.tooltipCell = null;
            }
          }
          function onRequestPanel(): void {
            bar.openPluginPanel(pluginSlot.modelData);
          }
        }

        function syncCustomBar(): void {
          const item = customBar.item;
          if (!item) {
            return;
          }
          if (item.vertical !== undefined) {
            item.vertical = bar.vertical;
          }
          if (item.suppressTooltips !== undefined) {
            item.suppressTooltips = bar.panelOpen;
          }
        }
      }

      onObjectAdded: (index, object) => {
        const next = Object.assign({}, bar.pluginBarItems);
        next[object.modelData] = object;
        bar.pluginBarItems = next;
      }

      onObjectRemoved: (index, object) => {
        const next = Object.assign({}, bar.pluginBarItems);
        delete next[object.modelData];
        bar.pluginBarItems = next;
      }
    }

    function pluginPanelFor(pluginId: string): var {
      for (let i = 0; i < pluginPanels.count; i++) {
        const panel = pluginPanels.objectAt(i);
        if (panel && panel.pluginId === pluginId) {
          return panel;
        }
      }
      return null;
    }

    function anyPluginPanelOpen(): bool {
      for (let i = 0; i < pluginPanels.count; i++) {
        const panel = pluginPanels.objectAt(i);
        if (panel && panel.open) {
          return true;
        }
      }
      return false;
    }

    function closeAllPluginPanels(): void {
      for (let i = 0; i < pluginPanels.count; i++) {
        const panel = pluginPanels.objectAt(i);
        if (panel) {
          panel.closeNow();
        }
      }
    }

    function pluginIconItem(pluginId: string): Item {
      return bar.pluginBarItems[pluginId] || null;
    }

    function openPluginPanel(pluginId: string): void {
      const panel = bar.pluginPanelFor(pluginId);
      if (!panel || !bar.itemVisible(pluginId) || !bar.pluginIconItem(pluginId)) {
        return;
      }
      const next = !panel.open;
      bar.closeOthers("plugins:" + pluginId);
      if (next) {
        panel.trigger = bar.pluginIconItem(pluginId);
      }
      panel.open = next;
    }

    Connections {
      target: PluginHost
      function onEffectiveWeatherChanged(): void {
        if (!PluginHost.effectiveWeather) {
          weatherPanel.closeNow();
        }
      }
      function onEffectiveUpdatesChanged(): void {
        if (!PluginHost.effectiveUpdates) {
          updatesPanel?.closeNow();
        }
      }
      function onBarEnabledIdsChanged(): void {
        for (let i = 0; i < pluginPanels.count; i++) {
          const panel = pluginPanels.objectAt(i);
          if (panel && PluginHost.barEnabledIds.indexOf(panel.pluginId) === -1) {
            panel.open = false;
          }
        }
      }
    }

    BarItem {
      id: sessionItem

      visible: bar.ownsItem("session")
      iconName: "power"
      active: sessionMenu?.open ?? false
      error: bar.sessionError
      accessibleName: "Session"
      Accessible.description: bar.sessionError
        ? qsTr("Could not run %1").arg(bar.sessionLabel(bar.sessionFailedAction))
        : qsTr("Open the session menu")
      onClicked: {
        if (!sessionMenu) {
          return;
        }
        bar.closeOthers("session");
        sessionMenu.open = !sessionMenu.open;
      }
    }

  BarItem {
    id: sidebarItem

    visible: bar.ownsItem("sidebar") && Config.widgetsEnabled
    iconName: Config.widgetSidebarEdge === "left" ? "panel-left" : "panel-right"
    active: WidgetSidebar.open
    accessibleName: qsTr("Widget sidebar")
    Accessible.description: WidgetSidebar.open ? qsTr("Close the widget sidebar") : qsTr("Open the widget sidebar")
    onClicked: {
      bar.closeAllPanels();
      WidgetSidebar.returnFocusItem = sidebarItem;
      WidgetSidebar.toggle();
    }
  }

  BarItem {
    id: settingsItem

    visible: bar.ownsItem("settings")
    width: 28
    height: 28
    iconName: "settings"
    active: settingsPanel.open
    accessibleName: qsTr("Settings")
    Accessible.description: qsTr("Open the settings")
    onClicked: bar.openPanel("settings", null)
  }

  Loader {
    id: audioPanelLoader
    active: bar.ownsItem("audio")
    sourceComponent: AudioPanel {
      barWindow: bar
      barEdge: bar.edge
      trigger: audioItem
    }
  }

  Loader {
    id: brightnessPanelLoader
    active: bar.ownsItem("brightness")
    sourceComponent: BrightnessPanel {
      barWindow: bar
      barEdge: bar.edge
      trigger: brightnessItem
    }
  }

  Loader {
    id: notificationPanelLoader
    active: bar.ownsItem("notifications")
    sourceComponent: NotificationPanel {
      barWindow: bar
      barEdge: bar.edge
      trigger: notificationItem
    }
  }

  Loader {
    id: wifiPanelLoader
    active: bar.ownsItem("wifi")
    sourceComponent: WifiPanel {
      barWindow: bar
      barEdge: bar.edge
      trigger: wifiItem
      onVpnRequested: {
        bar.closeOthers("vpn");
        bar.openWithSwitchDelay(vpnPanel);
      }
    }
  }

  Loader {
    id: vpnPanelLoader
    active: bar.ownsItem("wifi")
    sourceComponent: VpnPanel {
      barWindow: bar
      barEdge: bar.edge
      trigger: wifiItem
    }
  }

  Loader {
    id: batteryPanelLoader
    active: bar.ownsItem("battery")
    sourceComponent: BatteryPanel {
      barWindow: bar
      barEdge: bar.edge
      trigger: batteryItem
      onSettingsRequested: bar.openPowerSettings()
    }
  }

  Loader {
    id: trayPanelLoader

    active: Config.barTray && trayRowLoader.status === Loader.Ready
    sourceComponent: TrayPanel {
      barWindow: bar
      barEdge: bar.edge
      trigger: trayRowLoader.item.chevron
      menu: trayMenuLoader.item
      onOpenSettings: bar.openSettings("", trayRowLoader.item ? trayRowLoader.item.chevron : null)
    }
  }

  Loader {
    id: trayMenuLoader

    active: Config.barTray
    sourceComponent: TrayMenu {
      barEdge: bar.edge
    }
  }

  Loader {
    id: updatesPanelLoader
    active: bar.ownsItem("updates")
    sourceComponent: UpdatesPanel {
      barWindow: bar
      barEdge: bar.edge
      trigger: updatesItem
    }
  }

  onItemVisibilityMapChanged: {
    for (let i = 0; i < pluginPanels.count; i++) {
      const panel = pluginPanels.objectAt(i);
      if (panel && panel.open && !bar.itemVisible(panel.pluginId)) {
        panel.closeNow();
      }
    }
  }

  Instantiator {
    id: pluginPanels

    model: PanelsLogic.ownedPluginIds(PluginHost.barEnabledIds, id => bar.ownsItem(id))

    delegate: PluginsPanel {
      required property string modelData

      pluginId: modelData
      barWindow: bar
      barEdge: bar.edge
      trigger: bar.pluginIconItem(modelData) || bar
    }
    onObjectRemoved: (index, object) => object?.closeNow()
  }

  Connections {
    target: trayMenuLoader.item
    function onMenuOpened() {
      bar.closeOthers("tray-menu");
    }
  }

  Loader {
    id: bluetoothPanelLoader
    active: bar.ownsItem("bluetooth")
    sourceComponent: BluetoothPanel {
      barWindow: bar
      barEdge: bar.edge
      trigger: bluetoothItem
    }
  }

  Loader {
    id: systemPanelLoader
    active: bar.ownsItem("metrics")
    sourceComponent: SystemPanel {
      barWindow: bar
      barEdge: bar.edge
      trigger: metricsItem
    }
  }

  Item {
    id: panelClickAnchor

    width: bar.vertical ? bar.width : 2
    height: bar.vertical ? 2 : bar.height
    visible: false
  }

  ClockPanel {
    id: clockPanel
    barWindow: bar
    barEdge: bar.edge
    trigger: clockItem
    today: clock.date
  }

  MediaPanel {
    id: mediaPanel
    barWindow: bar
    barEdge: bar.edge
    trigger: mediaItem
  }

  WeatherPanel {
    id: weatherPanel
    barWindow: bar
    barEdge: bar.edge
    trigger: weatherItem
  }

  SettingsPanel {
    id: settingsPanel
    barWindow: bar
    barEdge: bar.edge
    trigger: settingsItem
    fallbackTrigger: settingsItem
  }

  Loader {
    id: sessionMenuLoader
    active: bar.ownsItem("session")
    sourceComponent: SessionMenu {
      barWindow: bar
      barEdge: bar.edge
      trigger: sessionItem
    }
  }

  Ui.Tooltip {
    id: barTooltip

    manual: true
    placement: Placement.panelEdge(bar.edge)
    active: !bar.panelOpen
    rows: {
      const key = barTooltip.currentKey;
      if (key === "") {
        return [];
      }
      const model = bar.cellTooltip && bar.cellTooltip.key === key ? bar.cellTooltip : bar.tooltipModel(key);
      return model && model.rows ? model.rows : [];
    }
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
}
