pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/workspaces.js" as WorkspacesLogic

// Reads workspaces from the one `noir-compat` client for all bars and
// exposes the parsed snapshot list. The daemon prints a full snapshot
// per line, so every line replaces the whole list. Dots stay hidden
// until the first snapshot; the client reconnects on its own when the
// daemon restarts.
Singleton {
  id: root

  property var workspaces: []
  property bool available: false

  function start(): void {
    if (!Config.barWorkspaces) {
      return;
    }
    console.log("noir-shell: workspaces start");
    if (CompatClient.lastWorkspacesLine !== "") {
      root.handleLine(CompatClient.lastWorkspacesLine);
    }
  }

  function stop(): void {
    root.workspaces = [];
    root.available = false;
  }

  function handleLine(line: string): void {
    const parsed = WorkspacesLogic.parseSnapshot(line);
    if (parsed === null) {
      return;
    }
    root.available = true;
    root.workspaces = parsed;
  }

  function stepWorkspace(outputName: string, delta: int): void {
    if (!Config.barWorkspaces || !root.available) {
      return;
    }
    const entries = WorkspacesLogic.forOutput(root.workspaces, outputName);
    const targetIndex = WorkspacesLogic.stepTargetIndex(entries, delta);
    if (targetIndex === null) {
      return;
    }
    const args = WorkspacesLogic.switchArgs(outputName, targetIndex);
    if (args === null) {
      return;
    }
    const child = switchComponent.createObject(root, {
      command: ["setsid"].concat(args)
    });
    console.log("noir-shell: workspace switch umbriel");
    child.running = true;
  }

  Component {
    id: switchComponent

    Process {
      running: false
      onExited: exitCode => {
        if (exitCode !== 0) {
          console.warn("noir-shell: workspace switch failed umbriel");
        }
        destroy();
      }
    }
  }

  // A missing daemon never produces a snapshot: available stays false
  // because no line arrives, and the client retries on its own. No
  // extra watchdog watches the client.
  Connections {
    target: CompatClient

    function onWorkspacesLine(line: string): void {
      if (Config.barWorkspaces) {
        root.handleLine(line);
      }
    }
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
