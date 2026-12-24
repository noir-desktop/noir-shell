pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/gamemode.js" as GameModeLogic
import "lib/profile.js" as ProfileLogic
import "lib/wallpaper.js" as WallpaperLogic

// Wallpaper state and directory scanner. Reads wallpaper.* keys from Config,
// lists images in the configured directory with `ls -1`, and rotates on a
// Timer when auto_change is enabled.
Singleton {
  id: root

  property bool started: false
  property bool pickerOpen: false
  property bool reopenAfterBrowse: false
  property bool pickFirstOnLoad: false
  property bool loading: false
  property string errorText: ""
  property var files: []
  // Avatar picker state. The processes live here (not in the Settings page)
  // so picking survives the panel closing when the chooser takes focus.
  // avatarChooser: "" unknown, "ok", "missing". avatarError: "", "missing", "invalid".
  property string avatarChooser: ""
  property string avatarError: ""

  readonly property string home: Quickshell.env("HOME") || ""
  readonly property string expandedDirectory: WallpaperLogic.expandDirectory(Config.wallpaperDirectory, root.home)
  readonly property string currentFile: Config.wallpaperCurrent
  readonly property string currentPath: WallpaperLogic.resolvePath(
    Config.wallpaperDirectory, Config.wallpaperCurrent, root.home)

  function start(): void {
    if (started) {
      return;
    }
    started = true;
    refresh();
  }

  function refresh(): void {
    if (root.expandedDirectory === "") {
      root.files = [];
      root.errorText = qsTr("Invalid directory");
      return;
    }
    root.loading = true;
    root.errorText = "";
    if (listProcess.running) {
      listProcess.running = false;
    }
    listProcess.command = ["ls", "-1", root.expandedDirectory];
    listProcess.running = true;
  }

  function select(filename: string): void {
    if (!WallpaperLogic.isImageFile(filename)) {
      return;
    }
    Config.setKey(["wallpaper", "current"], filename);
  }

  function setDirectory(dir: string): void {
    const clean = typeof dir === "string" ? dir.trim() : "";
    if (clean === "" || WallpaperLogic.expandDirectory(clean, root.home) === "") {
      return;
    }
    if (clean !== Config.wallpaperDirectory) {
      root.pickFirstOnLoad = true;
    }
    Config.setKey(["wallpaper", "directory"], clean);
  }

  function setAutoChange(enabled: bool): void {
    Config.setKey(["wallpaper", "auto_change"], enabled);
  }

  function setIntervalMinutes(minutes: int): void {
    const clamped = Math.max(1, Math.min(1440, Math.round(minutes)));
    Config.setKey(["wallpaper", "interval_minutes"], clamped);
  }

  function next(): void {
    const pick = WallpaperLogic.nextWallpaper(root.files, root.currentFile);
    if (pick !== "") {
      select(pick);
    }
  }

  function openPicker(): void {
    pickerOpen = true;
    refresh();
  }

  function closePicker(): void {
    pickerOpen = false;
  }

  function togglePicker(): void {
    if (pickerOpen) {
      closePicker();
    } else {
      openPicker();
    }
  }

  function browseDirectory(): void {
    if (browseProcess.running) {
      return;
    }
    if (root.pickerOpen) {
      root.reopenAfterBrowse = true;
      root.pickerOpen = false;
    }
    const startDir = root.expandedDirectory !== "" ? root.expandedDirectory : root.home;
    browseProcess.command = startDir !== ""
      ? ["zenity", "--file-selection", "--directory", "--filename=" + startDir + "/", "--title=Select wallpaper directory"]
      : ["zenity", "--file-selection", "--directory", "--title=Select wallpaper directory"];
    browseProcess.running = true;
  }

  // Avatar picking with zenity, like browseDirectory but without a picker to
  // reopen: the Settings panel may close once the chooser takes focus, so
  // the outcome stays on this singleton for the page to read on reopen.
  // Fixed arguments, no shell: a cancel changes nothing, an invalid file
  // records "invalid", a missing zenity records "missing".
  function pickAvatar(): void {
    if (avatarProbe.running || avatarProcess.running) {
      return;
    }
    root.avatarError = "";
    if (root.avatarChooser === "missing") {
      root.avatarError = "missing";
      return;
    }
    if (root.avatarChooser !== "ok") {
      avatarProbe.command = ["zenity", "--version"];
      avatarProbe.running = true;
      return;
    }
    avatarProcess.command = [
      "zenity",
      "--file-selection",
      "--title=Choose profile image",
      "--file-filter=Images | *.png *.jpg *.jpeg *.webp"
    ];
    avatarProcess.running = true;
  }

  Connections {
    target: Config
    function onWallpaperDirectoryChanged() {
      if (root.started) {
        root.refresh();
      }
    }
  }

  Timer {
    id: rotateTimer

    interval: Math.max(1, Config.wallpaperIntervalMinutes) * 60000
    repeat: true
    running: GameModeLogic.rotationRuns(root.started && Config.wallpaperAutoChange && root.files.length > 1 && !root.pickerOpen, GameMode.active)
    onTriggered: root.next()
  }

  IpcHandler {
    target: "wallpaper"

    function open(): void {
      root.openPicker();
    }

    function toggle(): void {
      root.togglePicker();
    }

    function next(): void {
      root.next();
    }
  }

  Process {
    id: browseProcess

    stdout: StdioCollector {
      id: browseCollector
    }

    onExited: exitCode => {
      const reopen = root.reopenAfterBrowse;
      root.reopenAfterBrowse = false;
      if (exitCode === 0) {
        const chosen = browseCollector.text.trim();
        if (chosen !== "") {
          root.setDirectory(chosen);
        }
      }
      if (reopen) {
        root.pickerOpen = true;
      }
    }
  }

  Process {
    id: avatarProbe

    running: false
    stdout: StdioCollector {}
    stderr: StdioCollector {}

    onExited: exitCode => {
      if (exitCode === 0) {
        root.avatarChooser = "ok";
        root.pickAvatar();
      } else {
        root.avatarChooser = "missing";
        root.avatarError = "missing";
        console.warn("noir-shell: zenity not found, avatar chooser disabled");
      }
    }
  }

  Process {
    id: avatarProcess

    running: false

    stdout: StdioCollector {
      id: avatarCollector
    }
    stderr: StdioCollector {}

    onExited: exitCode => {
      if (exitCode !== 0) {
        return;
      }
      const chosen = avatarCollector.text.trim();
      if (chosen === "") {
        return;
      }
      if (!ProfileLogic.isAvatarImage(chosen) || WallpaperLogic.hasUnsafeSegment(chosen)) {
        root.avatarError = "invalid";
        return;
      }
      root.avatarError = "";
      Config.setKey(["profile", "avatar"], chosen);
    }
  }

  Process {
    id: listProcess

    stdout: StdioCollector {
      id: outCollector
    }

    onExited: exitCode => {
      root.loading = false;
      if (exitCode !== 0) {
        root.files = [];
        root.errorText = qsTr("Could not read directory");
        return;
      }
      root.files = WallpaperLogic.filterImages(outCollector.text);
      root.errorText = "";
      const shouldPick = root.pickFirstOnLoad;
      root.pickFirstOnLoad = false;
      if (root.files.length > 0 && (shouldPick || root.files.indexOf(root.currentFile) === -1)) {
        root.select(root.files[0]);
      }
    }
  }
}
