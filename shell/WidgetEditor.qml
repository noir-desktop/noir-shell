pragma Singleton

import QtQuick
import Quickshell

// Edit mode for the desktop widgets. Runtime state only, never saved:
// Done, Escape, widgets off or game mode ends edit mode and the surfaces
// shrink back to their cards with an empty mask. While dragging,
// dropTargetName names the output under the pointer. Keyboard moves wait
// 300 ms of quiet before saving, and starting a drag flushes them first.
Singleton {
  id: root

  property bool active: false
  property string dropTargetName: ""
  property bool dragging: false
  property var pendingKey: null
  property var focusedCard: null
  // Live card sizes by widget id, reported by the delegates; the
  // keyboard path clamps against these instead of hardcoded sizes.
  property var cardSizes: ({})

  function edit(): void {
    if (!Config.widgetsEnabled) {
      return;
    }
    root.active = true;
  }

  function done(): void {
    root.flushKeys();
    root.dragging = false;
    root.dropTargetName = "";
    root.focusedCard = null;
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
    root.pendingKey = null;
    Config.setKeys([
      { path: ["widgets", "layout", "clock"], value: { monitor: "", x: 32, y: 86 } },
      { path: ["widgets", "layout", "system"], value: { monitor: "", x: 376, y: 86 } },
      { path: ["widgets", "layout", "weather"], value: { monitor: "", x: 282 - 250, y: 282 } }
    ]);
  }

  function status(): string {
    return root.active ? "on" : "off";
  }

  function flushKeys(): void {
    if (root.pendingKey === null) {
      return;
    }
    const pending = root.pendingKey;
    root.pendingKey = null;
    Config.setKeys([
      { path: ["widgets", "layout", pending.id, "monitor"], value: pending.monitor },
      { path: ["widgets", "layout", pending.id, "x"], value: pending.x },
      { path: ["widgets", "layout", pending.id, "y"], value: pending.y }
    ]);
  }

  function pokeKeys(): void {
    quietTimer.restart();
  }

  Timer {
    id: quietTimer

    interval: 300
    repeat: false
    onTriggered: root.flushKeys()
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
