pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/frame.js" as FrameLogic
import "lib/screens.js" as Screens
import "lib/widgets.js" as WidgetsLogic
import "lib/widgetsidebar.js" as SidebarLogic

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
  property int externalDropSlot: -1
  property var externalShownIds: []
  property Item returnFocusItem: null

  function resolveTargetOutput(): string {
    if (root.focusedOutput !== "" && Screens.select(Quickshell.screens, root.focusedOutput).length > 0) {
      return root.focusedOutput;
    }
    const fallback = WidgetsLogic.widgetScreen(Quickshell.screens, Config.barMonitor);
    return fallback !== null ? fallback.name : "";
  }

  function toggle(): void {
    if (root.open) {
      const target = root.resolveTargetOutput();
      if (target !== "" && target !== root.activeOutput) {
        root.activeOutput = target;
        return;
      }
      root.close();
    } else {
      root.requestOpen();
    }
  }

  function requestOpen(): void {
    if (!Config.widgetsEnabled) {
      return;
    }
    const target = root.resolveTargetOutput();
    if (target !== "") {
      root.activeOutput = target;
    }
    if (!root.open) {
      root.open = true;
    }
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

  // "Move to desktop" from the Widget sidebar settings page: the card
  // leaves the sidebar and lands on the first free desktop cell.
  function undock(cardId: string): void {
    const match = Screens.select(Quickshell.screens, root.activeOutput);
    const fallback = WidgetsLogic.widgetScreen(Quickshell.screens, Config.barMonitor);
    const screen = match.length > 0 ? match[0] : fallback;
    if (screen === null || screen === undefined) {
      return;
    }
    const frameArgs = {
      style: Config.frameStyle,
      edgeModes: Config.barEdges,
      barHeight: Config.barHeight,
      barHeightExplicit: Config.barHeightExplicit,
      frameBorder: Config.frameBorder,
      frameRadius: Config.frameRadius
    };
    const usable = FrameLogic.usableAreaFor(Quickshell.screens, screen.name, frameArgs);
    if (usable === null) {
      return;
    }
    const spot = WidgetsLogic.nextFreeSpot(Config.widgetLayout, cardId,
      { width: usable.areaW, height: usable.areaH });
    const pos = spot !== null ? spot : { x: 32, y: 86 };
    Config.setKeys(SidebarLogic.undockEntries(cardId, screen.name, pos));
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

  // The focused output comes from the one `noir-compat` client.
  function trackFocusedOutput(line: string): void {
    const output = Screens.focusedOutput(line);
    if (output !== "") {
      root.focusedOutput = output;
    }
  }

  Connections {
    target: CompatClient

    function onWorkspacesLine(line: string): void {
      root.trackFocusedOutput(line);
    }
  }

  Component.onCompleted: {
    if (CompatClient.lastWorkspacesLine !== "") {
      root.trackFocusedOutput(CompatClient.lastWorkspacesLine);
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
