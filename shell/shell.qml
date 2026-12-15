import QtQuick
import Quickshell
import "lib/screens.js" as Screens

ShellRoot {
  id: root

  readonly property string monitor: Quickshell.env("NOIR_SHELL_MONITOR")
  readonly property var barScreens: Screens.select(Quickshell.screens, monitor)

  Variants {
    model: Quickshell.screens

    WallpaperLayer {}
  }

  WallpaperPicker {}

  Variants {
    model: root.barScreens

    Bar {}
  }

  NotificationToasts {}

  ScreenshotEditor {}

  Variants {
    model: Quickshell.screens

    ScreenshotOverlay {}
  }

  Component {
    id: barPageComponent

    BarPage {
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

  // Component.onCompleted is unavailable on ShellRoot itself in
  // Quickshell 0.3.2, so a child object performs the startup log.
  QtObject {
    id: startupLog

    Component.onCompleted: {
      if (root.monitor !== "" && root.barScreens.length === 0) {
        console.warn("noir-shell: no Wayland output matches NOIR_SHELL_MONITOR");
      }
      console.log("noir-shell: config bar.height=" + Config.barHeight);
      if (!Config.barTray) {
        console.log("noir-shell: tray disabled");
      }
      Theme.logLoadedTheme();
      Metrics.start();
      Workspaces.start();
      AiUsage.start();
      Weather.start();
      Updates.start();
      Notifications.start();
      Screenshot.start();
      Wallpaper.start();
      SettingsPages.register("bar", "Bar", "panel-top", barPageComponent, "top");
      SettingsPages.register("theme", "Theme and Colors", "palette", themePageComponent, "top");
      SettingsPages.register("wallpaper", "Wallpaper", "image", wallpaperPageComponent, "top");
      SettingsPages.register("screenshot", "Screenshot", "monitor", screenshotPageComponent, "top");
    }
  }
}
