pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/config.js" as ConfigLogic

// Loads $XDG_CONFIG_HOME/noirshell/config.json once at startup (REQ-001).
// Missing or invalid input falls back to DEFAULT_HEIGHT silently,
// except a present file with unparseable content, which logs a warning.
Singleton {
  id: root

  readonly property string configPath: {
    // Quickshell.env returns null for an unset variable.
    const xdg = Quickshell.env("XDG_CONFIG_HOME");
    if (xdg) {
      return xdg + "/noirshell/config.json";
    }
    return Quickshell.env("HOME") + "/.config/noirshell/config.json";
  }

  readonly property int barHeight: loadBarHeight()

  FileView {
    id: source
    path: root.configPath
    blockLoading: true
    printErrors: false
  }

  function loadBarHeight(): int {
    const text = source.text();
    if (typeof text === "string" && text !== "" && !configIsValid(text)) {
      console.warn("noir-shell: config invalid, using defaults");
    }
    return ConfigLogic.parseHeight(text);
  }

  function configIsValid(text: string): bool {
    try {
      const height = JSON.parse(text).bar.height;
      return Number.isInteger(height) && height >= ConfigLogic.MIN_HEIGHT && height <= ConfigLogic.MAX_HEIGHT;
    } catch (e) {
      return false;
    }
  }
}
