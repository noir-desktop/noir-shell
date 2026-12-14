pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/config.js" as ConfigLogic
import "lib/theme.js" as ThemeLogic

Singleton {
  id: root

  readonly property var palette: state.palette

  QtObject {
    id: state
    property var palette: null
  }

  Component.onCompleted: {
    const settings = Config.settings;
    if (!settings.themeValid) {
      console.warn("noir-shell: config theme invalid, using noir");
    }
    state.palette = loadInitialTheme();
  }

  Connections {
    target: Config
    function onSettingsChanged(): void {
      Qt.callLater(root.updateTheme);
    }
  }
  readonly property color primary: palette?.colors["primary"] ?? "transparent"
  readonly property color secondary: palette?.colors["secondary"] ?? "transparent"
  readonly property color tertiary: palette?.colors["tertiary"] ?? "transparent"
  readonly property color neutral: palette?.colors["neutral"] ?? "transparent"
  readonly property color background: palette?.colors["background"] ?? "transparent"
  readonly property color surface: palette?.colors["surface"] ?? "transparent"
  readonly property color elevated: Qt.tint(surface, Qt.alpha(foreground, 0.027))
  readonly property color border: palette?.colors["border"] ?? "transparent"
  readonly property color foreground: palette?.colors["foreground"] ?? "transparent"
  readonly property color mutedForeground: palette?.colors["muted-foreground"] ?? "transparent"
  readonly property color success: palette?.colors["success"] ?? "transparent"
  readonly property color warning: palette?.colors["warning"] ?? "transparent"
  readonly property color destructive: palette?.colors["destructive"] ?? "transparent"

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
    watchChanges: true
    onFileChanged: {
      reload();
      Qt.callLater(root.updateTheme);
    }
    printErrors: false
  }

  FileView {
    id: shippedTheme
    path: Quickshell.shellDir + "/themes/" + Config.theme + ".json"
    blockAllReads: true
    watchChanges: true
    onFileChanged: {
      reload();
      Qt.callLater(root.updateTheme);
    }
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

  function updateTheme(): void {
    if (!palette) {
      return;
    }
    if (!Config.settings.themeValid) {
      console.warn("noir-shell: config theme invalid, keeping " + palette.name);
      return;
    }

    const selected = selectedTheme();
    if (!selected || !selected.valid) {
      const reason = selected ? " invalid (" + selected.error + ")" : " not found";
      console.warn("noir-shell: theme " + Config.theme + reason + ", keeping " + palette.name);
      return;
    }

    const next = { name: Config.theme, variant: selected.variant, colors: selected.colors };
    if (JSON.stringify(next) !== JSON.stringify(palette)) {
      state.palette = next;
      logLoadedTheme();
    }
  }

  function logLoadedTheme(): void {
    console.log("noir-shell: theme " + palette.name + " (" + palette.variant + ") loaded");
  }
}
