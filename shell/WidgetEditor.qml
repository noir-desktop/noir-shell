pragma Singleton

import QtQuick
import Quickshell

// Edit mode for the desktop widgets. Runtime state only, never saved:
// Done, Escape, widgets off or game mode ends it and the surfaces shrink
// back to their cards with an empty mask.
Singleton {
  id: root

  property bool active: false

  function edit(): void {
    if (!Config.widgetsEnabled) {
      return;
    }
    root.active = true;
  }

  function done(): void {
    root.active = false;
  }

  function toggle(): void {
    if (root.active) {
      root.done();
    } else {
      root.edit();
    }
  }

  function reset(): void {
    Config.setKeys([
      { path: ["widgets", "layout", "clock"], value: { monitor: "", x: 32, y: 86 } },
      { path: ["widgets", "layout", "system"], value: { monitor: "", x: 376, y: 86 } },
      { path: ["widgets", "layout", "weather"], value: { monitor: "", x: 32, y: 282 } }
    ]);
  }

  function status(): string {
    return root.active ? "on" : "off";
  }

  Connections {
    target: Config

    function onWidgetsEnabledChanged(): void {
      if (!Config.widgetsEnabled) {
        root.done();
      }
    }
  }

  Connections {
    target: GameMode

    function onActiveChanged(): void {
      if (GameMode.active) {
        root.done();
      }
    }
  }

  IpcHandler {
    target: "widgets"

    function edit(): void {
      root.edit();
    }

    function done(): void {
      root.done();
    }

    function toggle(): void {
      root.toggle();
    }

    function status(): string {
      return root.status();
    }
  }
}
