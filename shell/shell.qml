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

  Variants {
    model: Quickshell.screens

    WallpaperLayer {}
  }

  WallpaperPicker {}

  DesktopWidgets {}

  SidebarPanel {}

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

      BarDragOverlay {
        screenObj: outputHost.screen
        dragActive: outputHost.dragActive
        dragItemId: outputHost.dragItemId
        dragScreenX: outputHost.dragScreenX
        dragScreenY: outputHost.dragScreenY
        dragTarget: outputHost.dragTarget
      }

      DesktopMenu {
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

      DesktopMenu {
        screenObj: frameHost.screen
      }
    }
  }

  NotificationToasts {}

  OsdOverlay {}

  IdleLock {}

  IdleHibernate {}

  ScreenshotEditor {}

  DisplayEditor {}

  Variants {
    model: Quickshell.screens

    ScreenshotOverlay {}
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
    id: pluginsPageComponent

    PluginsPage {
    }
  }

  Component {
    id: pluginSettingsPageComponent

    PluginSettingsPage {
    }
  }

  Component {
    id: builtinSettingsPageComponent

    BuiltinSettingsPage {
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

          AboutChip {
            text: qsTr("Open config folder")
            iconName: "folder"
            baseDescription: qsTr("Open config folder")
            command: ["setsid", "-f", "xdg-open", Config.configDir]
            runVerb: "xdg-open"
            failureDescription: qsTr("The folder could not be opened")
          }

          AboutChip {
            text: qsTr("Copy diagnostics")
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
      SettingsPages.register("bar", "Bar", "panel-top", barPageComponent, "top");
      SettingsPages.register("widgets", "Widgets", "layout-grid", widgetsPageComponent, "top");
      SettingsPages.register("theme", "Theme and Colors", "palette", themePageComponent, "top");
      SettingsPages.register("wallpaper", "Wallpaper", "image", wallpaperPageComponent, "top");
      SettingsPages.register("screenshot", "Screenshot", "monitor", screenshotPageComponent, "top");
      SettingsPages.register("power", "Power", "power", powerPageComponent, "top");
      SettingsPages.register("media", "Media", "music", mediaPageComponent, "top");
      SettingsPages.register("plugins", "Plugins", "package", pluginsPageComponent, "top");
      SettingsPages.register("clock", "Date and Time", "sun", builtinSettingsPageComponent, "top");
      SettingsPages.register("weather", "Weather", "cloud-sun", builtinSettingsPageComponent, "top");
      // Personalization stays registered but out of the navigation: the
      // profile card above the nav opens it instead of a menu entry.
      SettingsPages.register("personalization", "Personalization", "image", personalizationPageComponent, "top");
      PluginHost.pluginPageComponent = pluginSettingsPageComponent;
      SettingsPages.register("about", "About", "circle-help", aboutPageComponent, "bottom");
    }
  }
}
