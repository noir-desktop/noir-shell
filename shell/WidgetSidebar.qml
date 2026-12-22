pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/screens.js" as Screens

// Runtime widget sidebar state. The sidebar stays hidden and slides over
// the windows from the configured screen edge on demand. The open state
// lives only in memory: a shell restart hides it. Opening does nothing
// while widgets are off; game mode and widgets off close it. Edit mode
// leaves it open so docked cards stay reachable while arranging the rest.
Singleton {
  id: root

  property bool open: false
  property string focusedOutput: ""
  property string activeOutput: ""
  property Item returnFocusItem: null

  function toggle(): void {
    if (root.open) {
      root.close();
    } else {
      root.requestOpen();
    }
  }

  function requestOpen(): void {
    if (root.open || !Config.widgetsEnabled) {
      return;
    }
    root.open = true;
  }

  function close(): void {
    if (!root.open) {
      return;
    }
    root.open = false;
    const target = root.returnFocusItem !== null && root.returnFocusItem.visible
      ? root.returnFocusItem : null;
    root.returnFocusItem = null;
    if (target !== null) {
      target.forceActiveFocus(Qt.PopupFocusReason);
    }
  }

  function status(): string {
    return root.open ? "open" : "closed";
  }

  Connections {
    target: Config

    function onWidgetsEnabledChanged(): void {
      if (!Config.widgetsEnabled) {
        root.close();
      }
    }
  }

  Connections {
    target: GameMode

    function onActiveChanged(): void {
      if (GameMode.active) {
        root.close();
      }
    }
  }

  Connections {
    target: WidgetEditor

    function onActiveChanged(): void {
      if (WidgetEditor.active) {
        root.requestOpen();
      } else {
        root.close();
      }
    }
  }

  Process {
    running: true
    command: ["umbriel", "subscribe", "workspaces"]

    stdout: SplitParser {
      onRead: data => {
        const output = Screens.focusedOutput(data);
        if (output !== "") {
          root.focusedOutput = output;
        }
      }
    }
  }

  IpcHandler {
    target: "sidebar"

    function toggle(): void {
      root.toggle();
    }

    function open(): void {
      root.requestOpen();
    }

    function close(): void {
      root.close();
    }

    function status(): string {
      return root.status();
    }
  }
}
