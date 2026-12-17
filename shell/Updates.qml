pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/updates.js" as UpdatesLogic

// Arch updates data source: checks pacman, the AUR helper and Flatpak on a
// timer, caches the result in Quickshell.cachePath("updates.json") and
// launches the user's terminal to apply them. The shell never runs sudo.
Singleton {
  id: root

  property string status: "idle"
  property var packages: []
  property var history: []
  property double checkedMs: 0
  property string dismissedHash: ""
  property var news: null
  property double newsSeenMs: 0
  property var sizeBytes: null
  property bool aurMissing: false
  property bool flatpakFailed: false
  property bool newsFailed: false
  property bool started: false
  property int generation: 0
  property int checkGen: 0
  readonly property bool pluginEnabled: PluginHost.effectiveUpdates
  property bool cacheWriteWarned: false
  property var helperNames: []
  property var foundTerminal: null
  property var pacmanRows: []
  property var aurRows: []
  property var flatpakRows: []

  readonly property bool dismissed: root.dismissedHash !== ""
    && root.dismissedHash === UpdatesLogic.setHash(root.packages)
  readonly property string activeHelper: root.helperNames.indexOf(Config.updatesAurHelper) !== -1
    ? Config.updatesAurHelper : ""
  readonly property bool flatpakAvailable: root.helperNames.indexOf("flatpak") !== -1
  readonly property var updateCommand: UpdatesLogic.resolveUpdateCommand(
    Config.updatesUpdateCommand, { terminal: root.foundTerminal }, root.activeHelper,
    Config.updatesFlatpak && root.flatpakAvailable)
  readonly property string dbPath: Quickshell.cachePath("updates-checkup-db") + "/"
  readonly property int intervalMs: Config.updatesIntervalMinutes * 60000

  readonly property FileView cache: FileView {
    path: Quickshell.cachePath("updates.json")
    blockAllReads: true
    blockWrites: true
    watchChanges: true
    printErrors: false
    onFileChanged: {
      if (root.started && root.status !== "checking") {
        root.restore();
      }
    }
    onSaveFailed: {
      if (!root.cacheWriteWarned) {
        root.cacheWriteWarned = true;
        console.warn("noir-shell: could not save updates cache");
      }
    }
  }

  Timer {
    id: pollTimer

    interval: root.intervalMs
    repeat: true
    running: root.started && root.pluginEnabled
    onTriggered: root.check()
  }

  Connections {
    target: Config

    function onUpdatesEnabledChanged() {
      if (root.pluginEnabled) {
        root.maybeCheck();
      }
    }
  }

  Connections {
    target: PluginHost

    function onEffectiveUpdatesChanged() {
      if (!PluginHost.effectiveUpdates) {
        root.shutdownForDisable();
      } else {
        root.maybeCheck();
      }
    }
  }

  StdioCollector {
    id: whichOut
  }

  Process {
    id: whichProcess

    stdout: whichOut
    onExited: exitCode => root.handleWhichOutput(whichOut.text)
  }

  StdioCollector {
    id: pacmanOut
  }

  StdioCollector {
    id: pacmanErr
  }

  Process {
    id: pacmanProcess

    stdout: pacmanOut
    stderr: pacmanErr
    onExited: exitCode => root.handlePacmanOutput(exitCode, pacmanOut.text, pacmanErr.text)
  }

  StdioCollector {
    id: aurOut
  }

  Process {
    id: aurProcess

    stdout: aurOut
    onExited: exitCode => root.handleAurOutput(exitCode, aurOut.text)
  }

  StdioCollector {
    id: flatpakOut
  }

  Process {
    id: flatpakProcess

    stdout: flatpakOut
    onExited: exitCode => root.handleFlatpakOutput(exitCode, flatpakOut.text)
  }

  StdioCollector {
    id: sizeOut
  }

  Process {
    id: sizeProcess

    stdout: sizeOut
    onExited: exitCode => root.handleSizeOutput(exitCode, sizeOut.text)
  }

  StdioCollector {
    id: newsOut
  }

  Process {
    id: newsProcess

    stdout: newsOut
    onExited: exitCode => root.handleNewsOutput(exitCode, newsOut.text)
  }

  Process {
    id: updateProcess

    onExited: exitCode => {
      if (exitCode !== 0) {
        console.log("noir-shell: updates update failed");
      }
    }
  }

  Process {
    id: openProcess
  }

  function start(): void {
    if (root.started) {
      return;
    }
    root.started = true;
    console.log("noir-shell: updates started");
    root.restore();
    whichProcess.command = ["which", "xdg-terminal-exec", "ghostty", "kitty",
      "alacritty", "foot", "xterm", "paru", "yay", "flatpak"];
    whichProcess.running = true;
  }

  function shutdownForDisable(): void {
    generation++;
    if (root.status === "checking") {
      root.status = "idle";
    }
    pacmanProcess.running = false;
    aurProcess.running = false;
    flatpakProcess.running = false;
    sizeProcess.running = false;
    newsProcess.running = false;
  }

  function maybeCheck(): void {
    if (!root.pluginEnabled) {
      return;
    }
    if (root.checkedMs === 0 || Date.now() - root.checkedMs >= root.intervalMs) {
      root.check();
    }
  }

  function check(): void {
    if (!root.started || root.status === "checking" || !root.pluginEnabled) {
      return;
    }
    root.flatpakFailed = false;
    root.newsFailed = false;
    root.aurMissing = false;
    root.status = "checking";
    checkGen = generation;
    console.log("noir-shell: updates check start");
    pacmanProcess.command = ["env", "CHECKUPDATES_DB=" + root.dbPath, "checkupdates", "--nocolor"];
    pacmanProcess.running = true;
  }

  function handleWhichOutput(text: string): void {
    const names = [];
    const lines = text.split("\n");
    for (let i = 0; i < lines.length; i++) {
      const trimmed = lines[i].trim();
      if (trimmed === "") {
        continue;
      }
      const slash = trimmed.lastIndexOf("/");
      names.push(slash === -1 ? trimmed : trimmed.slice(slash + 1));
    }
    root.helperNames = names;
    root.foundTerminal = UpdatesLogic.firstTerminal(text);
    root.maybeCheck();
  }

  function checkAlive(): bool {
    return root.pluginEnabled && root.checkGen === root.generation && root.status === "checking";
  }

  function handlePacmanOutput(exitCode: int, stdout: string, stderr: string): void {
    if (!root.checkAlive()) {
      return;
    }
    const result = UpdatesLogic.classifyCheckupdates(exitCode, stderr);
    if (result.status === "offline") {
      console.log("noir-shell: updates offline");
      root.status = root.packages.length > 0 ? "offline" : "error";
      return;
    }
    if (result.status !== "ok") {
      console.log("noir-shell: updates check failed pacman");
      root.status = "error";
      return;
    }
    root.pacmanRows = UpdatesLogic.parseUpdateLines(stdout).map(row => ({
        source: "pacman", name: row.name, old: row.old, new: row.new
      }));
    root.startAur();
  }

  function startAur(): void {
    if (!root.checkAlive()) {
      return;
    }
    if (root.activeHelper === "") {
      root.aurMissing = true;
      root.aurRows = [];
      root.startFlatpak();
      return;
    }
    aurProcess.command = [Config.updatesAurHelper, "-Qua"];
    aurProcess.running = true;
  }

  function handleAurOutput(exitCode: int, stdout: string): void {
    if (!root.checkAlive()) {
      return;
    }
    const result = UpdatesLogic.classifyAur(exitCode, stdout);
    if (result.status === "missing") {
      root.aurMissing = true;
      root.aurRows = [];
    } else if (result.status === "error") {
      console.log("noir-shell: updates check failed aur");
    } else {
      root.aurRows = UpdatesLogic.parseUpdateLines(stdout).map(row => ({
          source: "aur", name: row.name, old: row.old, new: row.new
        }));
    }
    root.startFlatpak();
  }

  function startFlatpak(): void {
    if (!root.checkAlive()) {
      return;
    }
    if (!Config.updatesFlatpak) {
      root.flatpakRows = [];
      root.startSize();
      return;
    }
    if (root.helperNames.indexOf("flatpak") === -1) {
      root.flatpakRows = [];
      root.startSize();
      return;
    }
    flatpakProcess.command = ["flatpak", "remote-ls", "--updates", "--columns=application,version"];
    flatpakProcess.running = true;
  }

  function handleFlatpakOutput(exitCode: int, stdout: string): void {
    if (!root.checkAlive()) {
      return;
    }
    if (exitCode !== 0) {
      console.log("noir-shell: updates check failed flatpak");
      root.flatpakFailed = true;
    } else {
      root.flatpakRows = UpdatesLogic.parseFlatpak(stdout).map(row => ({
          source: "flatpak", name: row.name, old: "", new: row.version
        }));
    }
    root.startSize();
  }

  function startSize(): void {
    if (!root.checkAlive()) {
      return;
    }
    if (root.pacmanRows.length === 0) {
      root.sizeBytes = null;
      root.startNews();
      return;
    }
    sizeProcess.command = ["pacman", "-Sup", "--print-format", "%s", "--dbpath", root.dbPath];
    sizeProcess.running = true;
  }

  function handleSizeOutput(exitCode: int, stdout: string): void {
    if (!root.checkAlive()) {
      return;
    }
    if (exitCode !== 0) {
      console.log("noir-shell: updates check failed size");
      root.sizeBytes = null;
    } else {
      root.sizeBytes = UpdatesLogic.parseSizes(stdout);
    }
    root.startNews();
  }

  function startNews(): void {
    if (!root.checkAlive()) {
      return;
    }
    if (!Config.updatesNews) {
      root.finishCheck();
      return;
    }
    newsProcess.command = ["curl", "-q", "-sS", "--max-time", "10", "--proto", "=https",
      "--max-filesize", "1000000", "https://archlinux.org/feeds/news/"];
    newsProcess.running = true;
  }

  function handleNewsOutput(exitCode: int, stdout: string): void {
    if (!root.checkAlive()) {
      return;
    }
    if (exitCode !== 0) {
      console.log("noir-shell: updates check failed news");
      root.newsFailed = true;
    } else {
      const items = UpdatesLogic.parseNews(stdout);
      if (root.newsSeenMs === 0) {
        root.newsSeenMs = UpdatesLogic.initialSeen(items);
      } else {
        root.news = UpdatesLogic.unreadNews(items, root.newsSeenMs);
      }
    }
    root.finishCheck();
  }

  function finishCheck(): void {
    if (!root.checkAlive()) {
      return;
    }
    root.packages = root.pacmanRows.concat(root.aurRows, root.flatpakRows);
    root.checkedMs = Date.now();
    root.history = UpdatesLogic.pushHistory(root.history,
      { ms: root.checkedMs, pending: root.packages.length }, 15);
    root.status = "ok";
    console.log("noir-shell: updates check done pending=" + root.packages.length);
    root.save();
  }

  function dismiss(): void {
    root.dismissedHash = UpdatesLogic.setHash(root.packages);
    console.log("noir-shell: updates dismissed");
    root.save();
  }

  function openNews(): void {
    const item = root.news;
    if (!item || item.link.indexOf("https://archlinux.org/news/") !== 0) {
      return;
    }
    openProcess.command = ["setsid", "xdg-open", item.link];
    openProcess.running = true;
    root.newsSeenMs = item.pubMs;
    root.news = null;
    console.log("noir-shell: updates news opened");
    root.save();
  }

  function runUpdate(): void {
    if (root.updateCommand.length === 0 || updateProcess.running) {
      return;
    }
    updateProcess.command = ["setsid"].concat(root.updateCommand);
    updateProcess.running = true;
    console.log("noir-shell: updates update launched");
  }

  function save(): void {
    root.cache.setText(UpdatesLogic.encode({
      checkedMs: root.checkedMs,
      packages: root.packages,
      sizeBytes: root.sizeBytes,
      history: root.history,
      dismissedHash: root.dismissedHash,
      newsSeenMs: root.newsSeenMs
    }));
  }

  function restore(): void {
    root.cache.reload();
    const state = UpdatesLogic.decode(root.cache.text(), Date.now());
    if (!state) {
      return;
    }
    root.checkedMs = state.checkedMs;
    root.packages = state.packages;
    root.sizeBytes = state.sizeBytes;
    root.history = state.history;
    root.dismissedHash = state.dismissedHash;
    root.newsSeenMs = state.newsSeenMs;
    console.log("noir-shell: updates cache loaded");
  }
}
