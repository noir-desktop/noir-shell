pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/about.js" as About
import "lib/profile.js" as ProfileLogic

// About data for the Settings About page: the Quickshell version (from a
// single qs --version run per shell run) and the config file state. The
// diagnostics text is built at click time, never logged.
Singleton {
  id: root

  property bool started: false
  property string quickshellVersion: "..."

  readonly property bool configExists: configFile.text() !== ""

  function start(): void {
    if (started) {
      return;
    }
    started = true;
    watchdog.restart();
    qsProcess.running = true;
  }

  function diagnostics(): string {
    return About.diagnosticsText({
      shellVersion: About.SHELL_VERSION,
      quickshellVersion: root.quickshellVersion,
      compositor: ProfileLogic.compositorName(Quickshell.env("XDG_CURRENT_DESKTOP")),
      session: Quickshell.env("XDG_SESSION_TYPE"),
      configPath: Config.configDir + "/config.json",
      configState: About.configState(root.configExists, Config.settings.valid),
      theme: Config.theme,
      barHeight: Config.barHeight,
      motionReduce: Config.motion.reduce,
      home: Quickshell.env("HOME")
    });
  }

  function handleQsOutput(text: string): void {
    if (root.quickshellVersion !== "...") {
      return;
    }
    const parsed = About.parseQuickshellVersion(text);
    if (parsed === "unknown") {
      handleQsError();
      return;
    }
    watchdog.stop();
    root.quickshellVersion = parsed;
  }

  function handleQsError(): void {
    if (root.quickshellVersion !== "...") {
      return;
    }
    watchdog.stop();
    root.quickshellVersion = "unknown";
    console.warn("noir-shell: about failed qs");
  }

  FileView {
    id: configFile

    path: Config.configDir + "/config.json"
    printErrors: false
    blockAllReads: true
    watchChanges: false
  }

  Timer {
    id: watchdog

    interval: 3000
    repeat: false
    onTriggered: root.handleQsError()
  }

  StdioCollector {
    id: qsOut

    onStreamFinished: root.handleQsOutput(qsOut.text)
  }

  Process {
    id: qsProcess

    command: ["qs", "--version"]
    stdout: qsOut
    onExited: exitCode => {
      if (exitCode !== 0) {
        root.handleQsError();
      }
    }
  }
}
