pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/gamemode.js" as GameModeLogic

// Runtime game mode flag. While it is on, the wallpaper layer, the desktop
// widgets and the wallpaper rotation stop, which frees GPU and CPU for the
// game. The flag lives only in memory: a shell restart turns it off. The
// game-mode script drives it through `qs -c noir-shell ipc call gamemode`.
Singleton {
  id: root

  property bool active: false

  function set(value): void {
    const next = GameModeLogic.normalize(value);
    if (next === root.active) {
      return;
    }
    root.active = next;
    console.log("noir-shell: game mode " + GameModeLogic.statusText(next));
  }

  IpcHandler {
    target: "gamemode"

    function on(): void {
      root.set(true);
    }

    function off(): void {
      root.set(false);
    }

    function toggle(): void {
      root.set(!root.active);
    }

    function status(): string {
      return GameModeLogic.statusText(root.active);
    }
  }
}
