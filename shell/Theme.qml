pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/config.js" as ConfigLogic
import "lib/theme.js" as ThemeLogic

Singleton {
  id: root

  readonly property var palette: loadInitialTheme()
  readonly property color primary: palette.colors["primary"]
  readonly property color secondary: palette.colors["secondary"]
  readonly property color tertiary: palette.colors["tertiary"]
  readonly property color neutral: palette.colors["neutral"]
  readonly property color background: palette.colors["background"]
  readonly property color surface: palette.colors["surface"]
  readonly property color border: palette.colors["border"]
  readonly property color foreground: palette.colors["foreground"]
  readonly property color mutedForeground: palette.colors["muted-foreground"]
  readonly property color success: palette.colors["success"]
  readonly property color warning: palette.colors["warning"]
  readonly property color destructive: palette.colors["destructive"]

  FileView {
    id: defaultTheme
    path: Quickshell.shellDir + "/themes/" + ConfigLogic.DEFAULT_THEME + ".json"
    blockAllReads: true
    printErrors: false
  }

  FileView {
    id: userTheme
    path: Config.configDir + "/themes/" + Config.theme + ".json"
    blockAllReads: true
    printErrors: false
  }

  FileView {
    id: shippedTheme
    path: Quickshell.shellDir + "/themes/" + Config.theme + ".json"
    blockAllReads: true
    printErrors: false
  }

  function selectedTheme(): var {
    const userText = userTheme.text();
    if (userTheme.loaded) {
      return ThemeLogic.parseTheme(userText);
    }
    const shippedText = shippedTheme.text();
    if (shippedTheme.loaded) {
      return ThemeLogic.parseTheme(shippedText);
    }
    return null;
  }

  function loadInitialTheme(): var {
    const selected = selectedTheme();
    if (selected && selected.valid) {
      return { name: Config.theme, variant: selected.variant, colors: selected.colors };
    }

    const fallback = ConfigLogic.DEFAULT_THEME;
    const reason = selected ? " invalid (" + selected.error + ")" : " not found";
    console.warn("noir-shell: theme " + Config.theme + reason + ", using " + fallback);

    const result = ThemeLogic.parseTheme(defaultTheme.text());
    if (!result.valid) {
      throw new Error("noir-shell: restore the shipped theme " + fallback + ".json");
    }
    return { name: fallback, variant: result.variant, colors: result.colors };
  }

  function logLoadedTheme(): void {
    console.log("noir-shell: theme " + palette.name + " (" + palette.variant + ") loaded");
  }
}
