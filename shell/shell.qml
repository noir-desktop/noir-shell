import QtQuick
import Quickshell
import "lib/about.js" as About
import "lib/barlayout.js" as BarLayout
import "lib/frame.js" as FrameLogic
import "lib/profile.js" as ProfileLogic
import "lib/screens.js" as Screens

ShellRoot {
  id: root

  readonly property string monitor: Config.barMonitor
  readonly property var barScreens: Outputs.barScreens
  readonly property var frameScreens: Screens.excluding(Quickshell.screens, monitor)

  // The wallpaper is painted by the noir-wallpaper daemon. The Qt windows stay
  // as the fallback (wallpaper.engine = "qt", missing binary, repeated crashes).
  WallpaperEngine {
    id: wallpaperEngine
  }

  Loader {
    active: wallpaperEngine.useQt
    sourceComponent: Component {
      Variants {
        model: Quickshell.screens

        WallpaperLayer {}
      }
    }
  }

  WindowGate {
    id: pickerGate

    open: Wallpaper.pickerOpen
    lingerMs: 400
  }

  Loader {
    active: pickerGate.keep
    sourceComponent: WallpaperCarousel {
      daemonActive: !wallpaperEngine.useQt
    }
  }

  Loader {
    active: SettingsPages.windowOpen && SettingsPages.openPresentation === "window"
    sourceComponent: SettingsWindow {}
  }

  Loader {
    active: ConfigState.open
    sourceComponent: ConfigWindow {}
  }

  DesktopWidgets {}

  // The sidebar window exists only while open or sliding out. Drag and
  // close state live in the window: a drag only happens while open, and
  // the gate linger covers the exit animation after open turns false.
  WindowGate {
    id: sidebarGate

    open: WidgetSidebar.open
    lingerMs: Motion.duration(Motion.fadeMs, "panel")
  }

  Loader {
    active: sidebarGate.keep
    sourceComponent: SidebarPanel {}
  }

  Variants {
    model: root.barScreens

    Scope {
      id: outputHost

      required property var modelData
      readonly property var screen: modelData
      readonly property string singleEdge: FrameLogic.EDGES.indexOf(Quickshell.env("NOIR_SHELL_BAR_EDGE")) !== -1
        ? Quickshell.env("NOIR_SHELL_BAR_EDGE")
        : "bottom"
      readonly property string layoutMode: FrameLogic.effectiveLayout(Config.frameStyle, Config.barLayout)
      readonly property var barEdges: layoutMode === "four" ? FrameLogic.EDGES : [singleEdge]

      signal closeOthersOnOutput(string sourceEdge)
      signal openSettingsOnOutput(string pageId, var returnFocusItem)

      property var registeredBars: ({})
      property bool dragActive: false
      property string dragItemId: ""
      property string dragSourceEdge: ""
      property real dragScreenX: 0
      property real dragScreenY: 0
      property var dragTarget: null

      function registerBar(edge, barObj): void {
        const next = Object.assign({}, registeredBars);
        next[edge] = barObj;
        registeredBars = next;
      }

      function unregisterBar(edge, barObj): void {
        if (registeredBars[edge] !== barObj) {
          return;
        }
        const next = Object.assign({}, registeredBars);
        delete next[edge];
        registeredBars = next;
      }

      function beginBarDrag(itemId, sourceEdge, screenX, screenY): void {
        dragItemId = itemId;
        dragSourceEdge = sourceEdge;
        dragActive = true;
        updateBarDrag(screenX, screenY);
      }

      function updateBarDrag(screenX, screenY): void {
        dragScreenX = screenX;
        dragScreenY = screenY;
        const snapshots = [];
        for (let i = 0; i < barEdges.length; i++) {
          const b = registeredBars[barEdges[i]];
          if (b && typeof b.barSnapshot === "function") {
            snapshots.push(b.barSnapshot());
          }
        }
        dragTarget = BarLayout.hitTestTarget({
          pointerX: screenX,
          pointerY: screenY,
          bars: snapshots
        });
      }

      function endBarDrag(commit): void {
        if (commit && dragActive && dragTarget && dragItemId !== "") {
          if (layoutMode === "four") {
            const nextFour = BarLayout.moveItemFour(
              PluginHost.barItemsFour,
              dragItemId,
              dragTarget.edge,
              dragTarget.group,
              dragTarget.insertIndex
            );
            Config.setKeys(BarLayout.configEntriesForFour(nextFour));
          } else {
            const nextSingle = BarLayout.moveItemSingle(
              PluginHost.barItemsSingle,
              dragItemId,
              dragTarget.group,
              dragTarget.insertIndex
            );
            Config.setKeys(BarLayout.configEntriesForSingle(nextSingle));
          }
        }
        dragActive = false;
        dragItemId = "";
        dragSourceEdge = "";
        dragTarget = null;
      }

      ShellSurface {
        screenObj: outputHost.screen
        singleEdge: outputHost.singleEdge
        layoutMode: outputHost.layoutMode
        barEdges: outputHost.barEdges
        outputCoordinator: outputHost
      }

      WindowGate {
        id: dragGate

        open: outputHost.dragActive
      }

      Loader {
        active: dragGate.keep
        sourceComponent: BarDragOverlay {
          screenObj: outputHost.screen
          dragActive: outputHost.dragActive
          dragItemId: outputHost.dragItemId
          dragScreenX: outputHost.dragScreenX
          dragScreenY: outputHost.dragScreenY
          dragTarget: outputHost.dragTarget
        }
      }

      LazyDesktopMenu {
        screenObj: outputHost.screen
        outputCoordinator: outputHost
      }
    }
  }

  Variants {
    model: root.frameScreens

    Scope {
      id: frameHost

      required property var modelData
      readonly property var screen: modelData

      ShellSurface {
        screenObj: frameHost.screen
        singleEdge: "bottom"
        layoutMode: "single"
        barEdges: []
        frameOnly: true
      }

      LazyDesktopMenu {
        screenObj: frameHost.screen
      }
    }
  }

  // Toasts exist only while a toast is visible or fading out. The toast
  // list itself lives in the Notifications singleton, so a window created
  // late rebuilds the same model in Component.onCompleted and drains the
  // pending chime there; no toast is lost while unloaded.
  WindowGate {
    id: toastGate

    open: Notifications.toastIds.length > 0
    lingerMs: Motion.duration(Motion.blendMs, "notification")
  }

  Loader {
    active: toastGate.keep
    sourceComponent: NotificationToasts {}
  }

  // The OSD exists only while an indicator is active or fading out. A
  // show that arrives while unloaded loads the window, which replays the
  // sound in Component.onCompleted because the shown signal fired before
  // the window existed.
  WindowGate {
    id: osdGate

    open: Osd.active
    lingerMs: Motion.duration(Motion.blendMs, "osd")
  }

  Loader {
    active: osdGate.keep
    sourceComponent: OsdOverlay {}
  }

  IdleLock {}

  IdleHibernate {}

  // Screenshot windows linger 400 ms after closing: grabToImage callbacks
  // from the overlay and the editor are still running when they close.
  WindowGate {
    id: screenshotEditorGate

    open: Screenshot.editorOpen
    lingerMs: 400
  }

  Loader {
    active: screenshotEditorGate.keep
    sourceComponent: ScreenshotEditor {}
  }

  WindowGate {
    id: displayEditorGate

    open: Displays.editorOpen
  }

  Loader {
    active: displayEditorGate.keep
    sourceComponent: DisplayEditor {}
  }

  WindowGate {
    id: screenshotOverlayGate

    open: Screenshot.overlayOpen
    lingerMs: 400
  }

  Loader {
    active: screenshotOverlayGate.keep
    sourceComponent: Variants {
      model: Quickshell.screens

      ScreenshotOverlay {}
    }
  }

  Component {
    id: homePageComponent

    SettingsHome {
    }
  }

  Component {
    id: personalizationPageComponent

    PersonalizationPage {
    }
  }

  Component {
    id: barPageComponent

    BarPage {
    }
  }

  Component {
    id: widgetsPageComponent

    WidgetsPage {
    }
  }

  Component {
    id: themePageComponent

    ThemePage {
    }
  }

  Component {
    id: wallpaperPageComponent

    WallpaperPage {
    }
  }

  Component {
    id: screenshotPageComponent

    ScreenshotPage {
    }
  }

  Component {
    id: powerPageComponent

    PowerPage {
    }
  }

  Component {
    id: mediaPageComponent

    MediaPage {
    }
  }

  Component {
    id: launcherPageComponent

    LauncherPage {
    }
  }

  Component {
    id: pluginsPageComponent

    PluginsPage {
    }
  }

  Component {
    id: builtinSettingsPageComponent

    BuiltinSettingsPage {
    }
  }

  Component {
    id: sidebarPageComponent

    SidebarPage {
    }
  }

  Component {
    id: aboutPageComponent

    AboutPage {
      shellVersion: About.SHELL_VERSION
      quickshellVersion: AboutInfo.quickshellVersion
      compositorText: ProfileLogic.compositorName(Quickshell.env("XDG_CURRENT_DESKTOP"))
      configText: About.displayPath(Config.configDir + "/config.json", Quickshell.env("HOME"))
      chipSource: Component {
        Row {
          spacing: 8

          RunChip {
            label: qsTr("Open config folder")
            iconName: "folder"
            baseDescription: qsTr("Open config folder")
            command: ["setsid", "-f", "xdg-open", Config.configDir]
            runVerb: "xdg-open"
            failureDescription: qsTr("The folder could not be opened")
          }

          RunChip {
            label: qsTr("Copy diagnostics")
            iconName: "copy"
            successIcon: "check"
            successLabel: qsTr("Copied")
            baseDescription: qsTr("Copy diagnostics to the clipboard")
            buildCommand: () => ["setsid", "wl-copy", "-n", AboutInfo.diagnostics()]
            runVerb: "wl-copy"
            failureDescription: qsTr("The diagnostics could not be copied")
          }
        }
      }

      Component.onCompleted: AboutInfo.start()
    }
  }

  // Component.onCompleted is unavailable on ShellRoot itself in
  // Quickshell 0.3.2, so a child object performs the startup log.
  QtObject {
    id: startupLog

    Component.onCompleted: {
      if (root.monitor !== "" && root.barScreens.length === 0) {
        console.warn("noir-shell: no Wayland output matches bar.monitor=" + root.monitor);
      }
      console.log("noir-shell: config bar.height=" + Config.barHeight);
      if (!Config.barTray) {
        console.log("noir-shell: tray disabled");
      }
      Theme.logLoadedTheme();
      Metrics.start();
      Displays.start();
      Workspaces.start();
      PluginHost.start();
      Weather.start();
      Updates.start();
      Notifications.start();
      Screenshot.start();
      Wallpaper.start();
      SettingsPages.register("home", "Home", "app-window", homePageComponent, "top", "home", []);
      SettingsPages.register("personalization", "Personalization", "user", personalizationPageComponent, "top", "look", []);
      SettingsPages.register("theme", "Theme and Colors", "palette", themePageComponent, "top", "look", ["color", "dark", "light", "blur", "glass", "opacity"]);
      SettingsPages.register("wallpaper", "Wallpaper", "image", wallpaperPageComponent, "top", "look", ["background", "image"]);
      SettingsPages.register("bar", "Bar", "panel-top", barPageComponent, "top", "desktop", ["panel", "taskbar", "clock"]);
      SettingsPages.register("widgets", "Widgets", "layout-grid", widgetsPageComponent, "top", "desktop", ["desktop", "cards"]);
      SettingsPages.register("widget-sidebar", "Widget sidebar", "pin", sidebarPageComponent, "top", "desktop", []);
      syncLauncherPage();
      SettingsPages.register("media", "Media", "volume-2", mediaPageComponent, "top", "desktop", ["audio", "cava", "visualizer"]);
      SettingsPages.register("screenshot", "Screenshot", "monitor", screenshotPageComponent, "top", "desktop", ["capture"]);
      SettingsPages.register("power", "Power and idle", "power", powerPageComponent, "top", "system", ["battery", "idle", "lock", "hibernate"]);
      SettingsPages.register("clock", "Time and Date", "history", builtinSettingsPageComponent, "top", "system", ["time", "date", "24h"]);
      SettingsPages.register("weather", "Weather", "cloud-sun", builtinSettingsPageComponent, "top", "system", ["temperature", "units"]);
      SettingsPages.register("plugins", "Plugins", "package", pluginsPageComponent, "top", "extensions", ["extensions"]);
      SettingsPages.register("about", "About", "circle-help", aboutPageComponent, "bottom", "extensions", ["version"]);
    }
  }

  function hasSettingsPage(id: string): bool {
    for (let i = 0; i < SettingsPages.pages.length; i++) {
      if (SettingsPages.pages[i] && SettingsPages.pages[i].id === id) {
        return true;
      }
    }
    return false;
  }

  function syncLauncherPage(): void {
    const enabled = PluginHost.isEnabled("local.noir-launcher");
    const present = hasSettingsPage("launcher");
    if (enabled && !present) {
      SettingsPages.register("launcher", "Launcher", "search", launcherPageComponent, "top", "desktop", ["apps", "run", "keybind"]);
    } else if (!enabled && present) {
      SettingsPages.unregister("launcher");
    }
  }

  Connections {
    target: PluginHost

    function onEntriesChanged(): void {
      syncLauncherPage();
    }
  }
}
