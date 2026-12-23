pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "ui" as Ui
import "lib/config.js" as ConfigLogic
import "lib/theme.js" as ThemeLogic

// Forwards every color to the noir-ui Theme singleton. The JSON theme files
// below select the colors; Ui.Theme.apply runs on load and on every change.

Singleton {
  id: root

  readonly property var palette: state.palette

  readonly property color primary: Ui.Theme.primary
  readonly property color secondary: Ui.Theme.secondary
  readonly property color tertiary: Ui.Theme.tertiary
  readonly property color neutral: Ui.Theme.neutral
  readonly property color background: Ui.Theme.background
  readonly property color surface: Ui.Theme.surface
  readonly property color elevated: Ui.Theme.elevated
  readonly property color border: Ui.Theme.border
  readonly property color outline: Ui.Theme.outline
  // QML reserves `on*` names for signal handlers, so the noir-ui property
  // is `primaryForeground`; `onPrimary` below stays untouched for now and
  // migrates with its consumers.
  readonly property color onPrimary: palette?.variant === "light" ? Ui.Tokens.light.accent.onPrimary : Ui.Tokens.dark.accent.onPrimary
  readonly property color primaryForeground: Ui.Theme.primaryForeground
  readonly property color foreground: Ui.Theme.foreground
  readonly property color mutedForeground: Ui.Theme.mutedForeground
  readonly property color faintForeground: Ui.Theme.faintForeground
  readonly property color success: Ui.Theme.success
  readonly property color warning: Ui.Theme.warning
  readonly property color destructive: Ui.Theme.destructive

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
    Ui.Theme.variant = state.palette.variant;
    Ui.Theme.apply(uiColors(state.palette.colors));
  }

  Connections {
    target: Config
    function onSettingsChanged(): void {
      Qt.callLater(root.updateTheme);
    }
  }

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

  function uiColors(colors): var {
    return {
      primary: colors["primary"],
      secondary: colors["secondary"],
      tertiary: colors["tertiary"],
      neutral: colors["neutral"],
      background: colors["background"],
      surface: colors["surface"],
      elevated: Qt.tint(colors["surface"], Qt.alpha(colors["foreground"], 0.027)),
      border: colors["border"],
      foreground: colors["foreground"],
      mutedForeground: colors["muted-foreground"],
      success: colors["success"],
      warning: colors["warning"],
      destructive: colors["destructive"]
    };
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
      Ui.Theme.variant = next.variant;
      Ui.Theme.apply(uiColors(next.colors));
      logLoadedTheme();
    }
  }

  function logLoadedTheme(): void {
    console.log("noir-shell: theme " + palette.name + " (" + palette.variant + ") loaded");
  }
}
