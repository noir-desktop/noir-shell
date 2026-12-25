pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/compat.js" as CompatLogic

// Owns the one `noir-compat serve` process for the shell and exposes
// the client every bar surface reads. Referencing `Compat.client`
// starts the daemon; the client reconnects on its own when the
// daemon restarts. With no binary on PATH the shell logs one warning
// and keeps running with no workspace data.
Singleton {
  id: root

  readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR")
  readonly property string socketPath: root.runtimeDir !== ""
    ? root.runtimeDir + "/noir-compat/noir-compat.sock"
    : ""

  // The daemon can exit right after launch (the compositor was not
  // ready yet) or later (idle timeout). Start it again with the client
  // backoff until it answers, so the shell never stays without it.
  property int respawnAttempt: 0

  Process {
    id: serveProc

    running: root.socketPath !== ""
    command: ["noir-compat", "serve"]
    onExited: {
      if (root.socketPath === "") {
        return;
      }
      respawnTimer.interval = CompatLogic.backoffFor(root.respawnAttempt++);
      respawnTimer.restart();
    }
  }

  Timer {
    id: respawnTimer

    repeat: false
    onTriggered: {
      if (!serveProc.running) {
        serveProc.running = true;
      }
    }
  }

  Connections {
    target: CompatClient

    function onGreetedChanged(): void {
      if (CompatClient.greeted) {
        root.respawnAttempt = 0;
      }
    }
  }

  Timer {
    id: missingTimer

    interval: 3000
    repeat: false
    running: root.socketPath !== ""
    onTriggered: {
      if (!serveProc.running && !CompatClient.everConnected) {
        console.warn("noir-shell: noir-compat not found");
      }
    }
  }
}
