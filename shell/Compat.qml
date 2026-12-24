pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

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

  Process {
    id: serveProc

    running: root.socketPath !== ""
    command: ["noir-compat", "serve"]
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
