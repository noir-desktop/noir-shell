import QtQuick
import Quickshell

// Noir Shell entry point: one Quickshell process, one bar per screen.
ShellRoot {
  Variants {
    model: Quickshell.screens

    Bar {}
  }

  // Component.onCompleted is unavailable on ShellRoot itself in
  // Quickshell 0.3.2, so a child object performs the startup log.
  QtObject {
    id: startupLog

    Component.onCompleted: {
      console.log("noir-shell: config bar.height=" + Config.barHeight);
      Theme.logLoadedTheme();
      Metrics.start();
      AiUsage.start();
    }
  }
}
