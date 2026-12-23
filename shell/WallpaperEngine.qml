import QtQuick
import Quickshell
import Quickshell.Io
import "lib/gamemode.js" as GameModeLogic
import "lib/wallpaper.js" as WallpaperLogic

// Runs the noir-wallpaper daemon (a separate process that paints the wallpaper
// into wl_shm buffers) and keeps it in sync with Wallpaper, Config and game
// mode. `useQt` is true when the Qt wallpaper windows must run instead:
// wallpaper.engine is "qt", the binary is missing, or the daemon crashed
// three times in 30 seconds.
Scope {
  id: root

  property bool probed: false
  property bool binaryMissing: false
  property bool gaveUp: false
  property var restarts: []
  property bool daemonHidden: false
  property string svgMessage: ""

  readonly property string home: Quickshell.env("HOME") || ""
  readonly property var daemonEnv: ({
      "PATH": (Quickshell.env("PATH") || "/usr/bin") + ":" + root.home + "/.cargo/bin"
    })
  readonly property bool useQt: WallpaperLogic.useQtEngine(Config.wallpaperEngine, root.binaryMissing, root.gaveUp)
  // The daemon runs only after the probe found the binary.
  readonly property bool wantsDaemon: root.probed && !root.useQt
  readonly property string path: Wallpaper.currentPath
  readonly property string fit: Config.wallpaperFit
  readonly property string background: Theme.background.toString()
  readonly property int fadeMs: Motion.speed("panel") === 0 ? 0 : Motion.duration(400, "panel")

  function send(line: string): void {
    if (line !== "" && daemon.running) {
      daemon.write(line + "\n");
    }
  }

  // Send the state the daemon needs. `fade` is the cross-fade time for this change.
  function sync(fade: int): void {
    if (!daemon.running) {
      return;
    }
    const hidden = !GameModeLogic.wallpaperShown(root.path, GameMode.active);
    if (hidden !== root.daemonHidden) {
      root.daemonHidden = hidden;
      root.send(WallpaperLogic.engineCommand({
        "kind": hidden ? "hide" : "show"
      }));
    }
    if (hidden) {
      return;
    }
    if (WallpaperLogic.isSvg(root.path)) {
      root.svgMessage = qsTr("SVG wallpapers need wallpaper.engine = \"qt\"");
      Wallpaper.errorText = root.svgMessage;
      return;
    }
    if (root.svgMessage !== "" && Wallpaper.errorText === root.svgMessage) {
      Wallpaper.errorText = "";
    }
    root.svgMessage = "";
    root.send(WallpaperLogic.engineCommand({
      "kind": "set",
      "path": root.path,
      "fit": root.fit,
      "background": root.background,
      "fadeMs": fade
    }));
  }

  function handleEvent(line: string): void {
    let event = null;
    try {
      event = JSON.parse(line);
    } catch (e) {
      return;
    }
    if (event.event === "context_menu") {
      Desktop.request(String(event.output), Number(event.x), Number(event.y));
    } else if (event.event === "error") {
      console.warn("noir-shell: wallpaper daemon: " + event.message);
      Wallpaper.errorText = String(event.message);
    }
  }

  function daemonExited(): void {
    if (!root.wantsDaemon) {
      return;
    }
    const now = Date.now();
    if (WallpaperLogic.allowRestart(root.restarts, now)) {
      root.restarts = root.restarts.concat([now]);
      restartTimer.restart();
    } else {
      console.warn("noir-shell: wallpaper daemon keeps crashing, using Qt windows");
      root.gaveUp = true;
    }
  }

  onPathChanged: root.sync(root.fadeMs)
  onFitChanged: root.sync(0)
  onBackgroundChanged: root.sync(0)

  onWantsDaemonChanged: {
    if (root.wantsDaemon) {
      daemon.running = true;
    } else if (daemon.running) {
      root.send("{\"cmd\":\"quit\"}");
    }
  }

  Connections {
    target: GameMode

    function onActiveChanged(): void {
      root.sync(0);
    }
  }

  Timer {
    id: restartTimer

    interval: 300
    onTriggered: {
      if (root.wantsDaemon && !daemon.running) {
        daemon.running = true;
      }
    }
  }

  // Looks for the binary once, so a missing install falls back to Qt windows.
  Process {
    id: probe

    command: ["sh", "-c", "command -v noir-wallpaper >/dev/null"]
    environment: root.daemonEnv
    running: Config.wallpaperEngine === "daemon"
    onExited: exitCode => {
      root.binaryMissing = exitCode !== 0;
      if (root.binaryMissing) {
        console.warn("noir-shell: noir-wallpaper not found in PATH, using Qt windows");
      }
      root.probed = true;
    }
  }

  Process {
    id: daemon

    command: ["noir-wallpaper", "serve"]
    environment: root.daemonEnv
    stdinEnabled: true
    onStarted: {
      root.daemonHidden = false;
      root.sync(0);
    }
    onExited: root.daemonExited()

    stdout: SplitParser {
      onRead: data => root.handleEvent(data)
    }
  }
}
