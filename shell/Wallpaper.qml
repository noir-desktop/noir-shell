pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/gamemode.js" as GameModeLogic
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
    running: GameModeLogic.rotationRuns(root.started && Config.wallpaperAutoChange && root.files.length > 1, GameMode.active)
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
