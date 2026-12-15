pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/workspaces.js" as WorkspacesLogic

// Owns the single `umbriel subscribe workspaces` process for all bars and
// exposes the parsed snapshot list. The stream prints a full snapshot per
// line, so every line replaces the whole list. Dots stay hidden until the
// first snapshot and after the stream ends; a 5 s timer retries.
Singleton {
  id: root

  property var workspaces: []
  property bool available: false
  property bool snapshotSinceStart: false

  function start(): void {
    if (!Config.barWorkspaces || proc.running) {
      return;
    }
    console.log("noir-shell: workspaces start");
    root.snapshotSinceStart = false;
    proc.running = true;
  }

  function stop(): void {
    root.snapshotSinceStart = false;
    root.workspaces = [];
    root.available = false;
    proc.running = false;
  }

  function handleLine(line: string): void {
    const parsed = WorkspacesLogic.parseSnapshot(line);
    if (parsed === null) {
      return;
    }
    root.workspaces = parsed;
    root.available = true;
    root.snapshotSinceStart = true;
  }

  Process {
    id: proc

    running: false
    command: ["umbriel", "subscribe", "workspaces"]

    stdout: SplitParser {
      onRead: line => root.handleLine(line)
    }

    onRunningChanged: {
      if (!running) {
        root.available = false;
        if (root.snapshotSinceStart) {
          root.snapshotSinceStart = false;
          console.warn("noir-shell: workspaces stream ended umbriel");
        }
      }
    }
  }

  Timer {
    id: retryTimer

    interval: 5000
    repeat: true
    running: Config.barWorkspaces && !proc.running
    onTriggered: proc.running = true
  }

  Connections {
    target: Config
    function onBarWorkspacesChanged(): void {
      if (Config.barWorkspaces) {
        root.start();
      } else {
        root.stop();
      }
    }
  }
}
