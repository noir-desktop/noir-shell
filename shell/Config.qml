pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/config.js" as ConfigLogic
import "lib/frame.js" as FrameLogic
import "lib/keybind.js" as KeybindLogic

Singleton {
  id: root

  readonly property string configDir: {
    const xdg = Quickshell.env("XDG_CONFIG_HOME");
    return (xdg || Quickshell.env("HOME") + "/.config") + "/noir-shell";
  }
  readonly property var settings: loadConfig()
  readonly property int barHeight: settings.height
  readonly property bool barHeightExplicit: settings.heightExplicit
  // Deprecated alias (read-only): kept for the pre-visibility consumers.
  // Lifecycle: docs/noir-shell/MIGRATION.md.
  readonly property string barLayout: settings.barLayout
  // Migration anchor only: the env var feeds the default single edge after
  // this plan, it never moves a bar.
  readonly property string barSingleEdge: {
    const edge = Quickshell.env("NOIR_SHELL_BAR_EDGE");
    return ["top", "bottom", "left", "right"].indexOf(edge) !== -1 ? edge : "bottom";
  }
  readonly property var barEdges: settings.barEdges
  readonly property var barMonitors: settings.barMonitors
  readonly property bool barHideOnFullscreen: settings.barHideOnFullscreen
  readonly property var barItems: settings.barItems
  // Derived single monitor: the name when exactly one monitor is selected,
  // else "" (every connected output). Widgets, toasts, OSD and the
  // Settings window keep reading this.
  readonly property string barMonitor: settings.barMonitors.length === 1 ? settings.barMonitors[0] : ""
  // Deprecated (Task 2 removes them): kept so the pre-visibility bar
  // consumers keep working until they read barItems.
  readonly property var barItemsSingle: settings.barItemsSingle
  readonly property var barItemsFour: settings.barItemsFour
  readonly property var barHiddenItems: settings.barHiddenItems
  readonly property string barClockFormat: settings.barClockFormat
  readonly property bool barClockShowDate: settings.barClockShowDate
  readonly property bool barClockShowSeconds: settings.barClockShowSeconds
  readonly property string barClockCustomFormat: settings.barClockCustomFormat
  readonly property string frameStyle: settings.frameStyle
  readonly property int frameRadius: settings.frameRadius
  readonly property int frameBorder: settings.frameBorder
  readonly property bool configValid: settings.valid
  readonly property string theme: settings.theme
  readonly property var motion: settings.motion
  readonly property bool barBlur: settings.blur
  readonly property string barBlurBackend: settings.blurBackend
  readonly property real barOpacity: settings.barOpacity
  readonly property bool barMetrics: settings.metrics
  readonly property list<string> launcherCommand: settings.launcherCommand
  readonly property string launcherKeybind: settings.launcherKeybind
  readonly property list<string> audioSettingsCommand: settings.audioSettingsCommand
  readonly property list<string> bluetoothSettingsCommand: settings.bluetoothSettingsCommand
  readonly property list<string> wifiSettingsCommand: settings.wifiSettingsCommand
  readonly property list<string> vpnSettingsCommand: settings.vpnSettingsCommand
  readonly property var sessionCommands: settings.sessionCommands
  readonly property bool barMedia: settings.media
  readonly property bool visualizerEnabled: settings.visualizerEnabled
  readonly property bool visualizerBar: settings.visualizerBar
  readonly property bool visualizerPanel: settings.visualizerPanel
  readonly property bool visualizerWidget: settings.visualizerWidget
  readonly property int visualizerIntensity: settings.visualizerIntensity
  readonly property string visualizerColor: settings.visualizerColor
  readonly property string visualizerShape: settings.visualizerShape
  readonly property string osdPosition: settings.osdPosition
  readonly property var pluginsEnabled: settings.pluginsEnabled
  readonly property bool barWeather: settings.weather
  readonly property bool barWorkspaces: settings.workspaces
  readonly property var weatherLocation: settings.weatherLocation
  readonly property string weatherUnits: settings.weatherUnits
  readonly property int weatherRefreshMinutes: settings.weatherRefreshMinutes
  readonly property int nightLightTemperature: settings.nightLightTemperature
  readonly property string nightLightSunrise: settings.nightLightSunrise
  readonly property string nightLightSunset: settings.nightLightSunset
  readonly property int notificationDefaultTimeout: settings.notificationDefaultTimeout
  readonly property bool barTray: settings.tray
  readonly property var barTrayPinned: settings.trayPinned
  readonly property bool barTrayHideRest: settings.trayHideRest
  readonly property bool updatesEnabled: settings.updatesEnabled
  readonly property int updatesIntervalMinutes: settings.updatesIntervalMinutes
  readonly property string updatesAurHelper: settings.updatesAurHelper
  readonly property bool updatesFlatpak: settings.updatesFlatpak
  readonly property bool updatesShowZero: settings.updatesShowZero
  readonly property var updatesUpdateCommand: settings.updatesUpdateCommand
  readonly property bool updatesNews: settings.updatesNews
  readonly property bool screenshotSaveToDisk: settings.screenshotSaveToDisk
  readonly property string screenshotDirectory: settings.screenshotDirectory
  readonly property string screenshotFormat: settings.screenshotFormat
  readonly property string wallpaperDirectory: settings.wallpaperDirectory
  readonly property string wallpaperCurrent: settings.wallpaperCurrent
  readonly property bool wallpaperAutoChange: settings.wallpaperAutoChange
  readonly property int wallpaperIntervalMinutes: settings.wallpaperIntervalMinutes
  readonly property string wallpaperFit: settings.wallpaperFit
  readonly property string wallpaperEngine: settings.wallpaperEngine
  readonly property string wallpaperKeybind: settings.wallpaperKeybind
  readonly property string settingsPresentation: settings.settingsPresentation
  readonly property string profileName: settings.profileName
  readonly property string profileAvatar: settings.profileAvatar
  readonly property bool powerLockOnIdle: settings.powerLockOnIdle
  readonly property int powerLockAfterMinutes: settings.powerLockAfterMinutes
  readonly property bool powerHibernateOnIdle: settings.powerHibernateOnIdle
  readonly property int powerHibernateAfterMinutes: settings.powerHibernateAfterMinutes
  readonly property int batteryLowWarning: settings.batteryLowWarning
  readonly property string batteryDefaultProfile: settings.batteryDefaultProfile
  readonly property string systemDiskMount: settings.systemDiskMount
  readonly property string systemDiskMode: settings.systemDiskMode
  readonly property bool systemCardsCpu: settings.systemCardsCpu
  readonly property bool systemCardsMemory: settings.systemCardsMemory
  readonly property bool systemCardsNetwork: settings.systemCardsNetwork
  readonly property bool systemCardsDisk: settings.systemCardsDisk
  readonly property bool widgetsEnabled: settings.widgetsEnabled
  readonly property bool widgetClock: settings.widgetClock
  readonly property bool widgetWeather: settings.widgetWeather
  readonly property bool widgetSystem: settings.widgetSystem
  readonly property bool widgetCalendar: settings.widgetCalendar
  readonly property bool widgetMusic: settings.widgetMusic
  readonly property var widgetLayout: settings.widgetLayout
  readonly property string widgetSidebarEdge: settings.widgetSidebarEdge
  readonly property string widgetSidebarKeybind: settings.widgetSidebarKeybind
  readonly property var widgetStyle: settings.widgetStyle
  readonly property var widgetSettings: settings.widgetSettings
  readonly property var widgetsPlugins: settings.widgetsPlugins

  signal saveFailed()

  FileView {
    id: source
    path: root.configDir + "/config.json"
    blockAllReads: true
    watchChanges: true
    onFileChanged: reload()
    printErrors: false
    onSaved: {
      console.log("noir-shell: config saved");
      reload();
    }
    onSaveFailed: {
      console.warn("noir-shell: config save failed");
      root.saveFailed();
    }
  }

  // Writes one key to the config file without touching the other keys.
  // Never overwrites a file that holds invalid JSON: ok is false, the file
  // is left alone and saveFailed is emitted.
  function setKey(path: var, value: var): void {
    const result = ConfigLogic.setConfigValue(source.text(), path, value);
    if (!result.ok) {
      console.warn("noir-shell: config save failed");
      root.saveFailed();
      return;
    }
    source.setText(result.text);
  }

  function setKeys(entries: var): void {
    const result = ConfigLogic.setConfigValues(source.text(), entries);
    if (!result.ok) {
      console.warn("noir-shell: config save failed");
      root.saveFailed();
      return;
    }
    source.setText(result.text);
  }

  // The shell owns the corner radius: Umbriel rounds every window with its
  // own appearance.corner_radius, so the shell pushes its frame radius
  // there on startup and on every change. Fixed arguments, no shell.
  property int pushedRadius: -1

  function pushFrameRadius(): void {
    if (!configValid) {
      return;
    }
    const pending = FrameLogic.radiusPushValue(pushedRadius, frameRadius);
    if (pending === null || pushProcess.running) {
      return;
    }
    pushProcess.command = ["umbriel", "config", "set", "appearance.corner_radius", String(pending)];
    pushProcess.running = true;
  }

  function scheduleRadiusPush(): void {
    pushDebounce.restart();
  }

  onFrameRadiusChanged: scheduleRadiusPush()

  Timer {
    id: pushDebounce
    interval: 400
    repeat: false
    onTriggered: root.pushFrameRadius()
  }

  Process {
    id: pushProcess
    running: false
    onExited: exitCode => {
      if (exitCode !== 0) {
        console.warn("noir-shell: frame radius push failed");
        return;
      }
      const pushed = parseInt(pushProcess.command[pushProcess.command.length - 1], 10);
      if (isFinite(pushed)) {
        root.pushedRadius = pushed;
      }
    }
  }

  // Sync configured sidebar and launcher keybinds to Umbriel's keybinds.toml
  // include file (umbriel config set does not accept dynamic keybinds.* keys).
  readonly property string umbrielDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/umbriel"
  readonly property string umbrielConfigPath: root.umbrielDir + "/config.toml"
  readonly property string umbrielKeybindsPath: root.umbrielDir + "/keybinds.toml"
  readonly property bool umbrielKeybindsIncluded: KeybindLogic.hasUmbrielInclude(umbrielConfigFile.text(), "keybinds.toml")

  FileView {
    id: umbrielConfigFile
    path: root.umbrielConfigPath
    blockAllReads: true
    watchChanges: true
    printErrors: false
  }

  FileView {
    id: umbrielKeybindsFile
    path: root.umbrielKeybindsPath
    blockAllReads: true
    printErrors: false
  }

  Component {
    id: umbrielIncludeView

    FileView {
      blockAllReads: true
      printErrors: false
    }
  }

  function removeUmbrielKeybind(chord: string): void {
    const normalized = KeybindLogic.toUmbrielChord(chord);
    if (normalized === "") {
      return;
    }
    const includes = KeybindLogic.parseUmbrielIncludes(umbrielConfigFile.text());
    for (let i = 0; i < includes.length; i++) {
      const name = includes[i];
      if (name === "keybinds.toml") {
        continue;
      }
      const fullPath = name.indexOf("/") === 0 ? name : root.umbrielDir + "/" + name;
      const view = umbrielIncludeView.createObject(root, { path: fullPath });
      if (view) {
        const current = view.text();
        const updated = KeybindLogic.removeUmbrielKeybindFromToml(current, normalized);
        if (updated !== current) {
          view.setText(updated);
        }
        view.destroy();
      }
    }
  }

  function enableUmbrielKeybindsInclude(): void {
    const current = umbrielConfigFile.text();
    const updated = KeybindLogic.addUmbrielInclude(current, "keybinds.toml");
    if (updated !== current) {
      umbrielConfigFile.setText(updated);
    }
  }

  function syncUmbrielKeybinds(): void {
    if (!configValid) {
      return;
    }
    const toml = KeybindLogic.renderUmbrielKeybindsToml(
      widgetSidebarKeybind,
      launcherKeybind,
      launcherCommand,
      wallpaperKeybind
    );
    umbrielKeybindsFile.setText(toml);
  }

  function scheduleKeybindSync(): void {
    keybindDebounce.restart();
  }

  onWidgetSidebarKeybindChanged: scheduleKeybindSync()
  onLauncherKeybindChanged: scheduleKeybindSync()
  onWallpaperKeybindChanged: scheduleKeybindSync()
  onLauncherCommandChanged: scheduleKeybindSync()
  onBarBlurChanged: scheduleBlurPush()
  Component.onCompleted: {
    scheduleRadiusPush();
    scheduleBlurPush();
    if (widgetSidebarKeybind !== "" || launcherKeybind !== "" || wallpaperKeybind !== "") {
      scheduleKeybindSync();
    }
  }

  property int pushedBlur: -1

  function pushBlurEnabled(): void {
    if (!configValid) {
      return;
    }
    const next = barBlur ? 1 : 0;
    if (pushedBlur === next || blurPushProcess.running) {
      return;
    }
    blurPushProcess.command = ["umbriel", "config", "set", "appearance.blur.enabled", barBlur ? "true" : "false"];
    blurPushProcess.running = true;
  }

  function scheduleBlurPush(): void {
    blurDebounce.restart();
  }

  Timer {
    id: blurDebounce
    interval: 250
    repeat: false
    onTriggered: root.pushBlurEnabled()
  }

  Process {
    id: blurPushProcess
    running: false
    onExited: exitCode => {
      if (exitCode !== 0) {
        console.warn("noir-shell: blur push failed");
        return;
      }
      const arg = blurPushProcess.command[blurPushProcess.command.length - 1];
      root.pushedBlur = arg === "true" ? 1 : 0;
    }
  }

  Timer {
    id: keybindDebounce
    interval: 250
    repeat: false
    onTriggered: root.syncUmbrielKeybinds()
  }

  function loadConfig(): var {
    const text = source.text();
    const result = ConfigLogic.parseConfig(text, { singleEdge: barSingleEdge });
    if (typeof text === "string" && text !== "" && !result.valid && result.themeValid) {
      console.warn("noir-shell: config invalid, using defaults");
    }
    console.log("noir-shell: config bar edges top=" + result.barEdges.top
      + " bottom=" + result.barEdges.bottom
      + " left=" + result.barEdges.left
      + " right=" + result.barEdges.right
      + " monitors=" + result.barMonitors.length);
    return result;
  }
}
