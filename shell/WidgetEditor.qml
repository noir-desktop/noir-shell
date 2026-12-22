pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/frame.js" as FrameLogic
import "lib/widgets.js" as WidgetsLogic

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
  property var dragGhost: null
  property var pendingKey: null
  property var focusedCard: null
  // Live card sizes by widget id, reported by the delegates; the
  // keyboard path clamps against these instead of hardcoded sizes.
  property var cardSizes: ({})
  // Live card rectangles by widget id ({screen, x, y, width, height}),
  // updated like cardSizes from the live rectangles; drag and resize
  // read their snap candidates from here.
  property var cardRects: ({})
  // Alignment guides per output ({screen: [guides]}), drawn by the
  // windows while a pointer drag or resize is in flight.
  property var guides: ({})
  // Open card settings popover ({screen, id}) or null; one at a time.
  property var popoverFor: null
  // In-flight opacity and scale from the popover sliders ({id, opacity,
  // scale} with real values); the frames preview it until the release
  // commits it to the config.
  property var styleDraft: null
  // Default sizes of the plugin cards on the desktop ({id: {width,
  // height}} from the services); the popover and reset read them back
  // because this singleton cannot see the services itself.
  property var pluginDefaults: ({})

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
    root.dragGhost = null;
    root.focusedCard = null;
    root.clearGuides();
    root.popoverFor = null;
    root.styleDraft = null;
    root.active = false;
  }

  function togglePopover(outputName: string, cardId: string): void {
    if (root.popoverFor !== null && root.popoverFor.screen === outputName && root.popoverFor.id === cardId) {
      root.popoverFor = null;
    } else {
      root.popoverFor = { screen: outputName, id: cardId };
    }
  }

  function closePopover(): void {
    root.popoverFor = null;
    root.styleDraft = null;
  }

  function setCardLive(cardId: string, rect: var): void {
    root.cardSizes[cardId] = { width: rect.width, height: rect.height };
    const next = Object.assign({}, root.cardRects);
    next[cardId] = rect;
    root.cardRects = next;
  }

  // Guides are replaced whole so the windows see the change; one drag
  // shows guides on one output at a time.
  function setGuides(outputName: string, guides: var): void {
    const next = {};
    next[outputName] = guides;
    root.guides = next;
  }

  function clearGuides(): void {
    root.guides = ({});
  }

  function toggle(): void {
    if (root.active) {
      root.done();
    } else {
      root.edit();
    }
  }

  // Restore geometry and style in one atomic config batch. The default
  // output gets the original layout; extra cards use available space.
  function reset(): void {
    root.pendingKey = null;
    root.styleDraft = null;
    const primary = WidgetsLogic.widgetScreen(Quickshell.screens, Config.barMonitor);
    if (primary === null) {
      return;
    }

    const screens = [primary];
    for (let i = 0; i < Quickshell.screens.length; i++) {
      const screen = Quickshell.screens[i];
      if (screen.name !== primary.name) {
        screens.push(screen);
      }
    }
    const frameArgs = {
      style: Config.frameStyle,
      layout: Config.barLayout,
      singleEdge: FrameLogic.EDGES.indexOf(Quickshell.env("NOIR_SHELL_BAR_EDGE")) !== -1
        ? Quickshell.env("NOIR_SHELL_BAR_EDGE")
        : "bottom",
      barHeight: Config.barHeight,
      barHeightExplicit: Config.barHeightExplicit,
      frameBorder: Config.frameBorder,
      frameRadius: Config.frameRadius
    };
    const areas = screens.map((screen, index) => {
      const area = FrameLogic.usableAreaFor(Quickshell.screens, screen.name, frameArgs);
      return { monitor: index === 0 ? "" : screen.name, width: area.areaW, height: area.areaH };
    });
    const visible = WidgetsLogic.visibleCards({
      enabled: Config.widgetsEnabled,
      clock: Config.widgetClock,
      system: Config.widgetSystem,
      weather: Config.widgetWeather,
      calendar: Config.widgetCalendar,
      music: Config.widgetMusic
    });
    Config.setKeys(WidgetsLogic.resetEntries(visible, root.pluginDefaults, areas));
  }

  // One card back to its default size and style; the position stays.
  function resetCard(cardId: string, defaultWidth: real, defaultHeight: real): void {
    root.flushKeys();
    if (root.styleDraft !== null && root.styleDraft.id === cardId) {
      root.styleDraft = null;
    }
    Config.setKeys([
      { path: ["widgets", "layout", cardId, "width"], value: defaultWidth },
      { path: ["widgets", "layout", cardId, "height"], value: defaultHeight },
      { path: ["widgets", "style", cardId, "background"], value: "solid" },
      { path: ["widgets", "style", cardId, "opacity"], value: 0.6 },
      { path: ["widgets", "style", cardId, "scale"], value: 1 }
    ]);
  }

  function status(): string {
    return root.active ? "on" : "off";
  }

  // One batching path for key moves and key resizes: a pending key
  // always carries the position and optionally the size, and one batch
  // writes both on quiet.
  function flushKeys(): void {
    if (root.pendingKey === null) {
      return;
    }
    const pending = root.pendingKey;
    root.pendingKey = null;
    const entries = [
      { path: ["widgets", "layout", pending.id, "monitor"], value: pending.monitor },
      { path: ["widgets", "layout", pending.id, "x"], value: pending.x },
      { path: ["widgets", "layout", pending.id, "y"], value: pending.y }
    ];
    if (typeof pending.width === "number" && typeof pending.height === "number") {
      entries.push({ path: ["widgets", "layout", pending.id, "width"], value: pending.width });
      entries.push({ path: ["widgets", "layout", pending.id, "height"], value: pending.height });
    }
    Config.setKeys(entries);
  }

  function removeCard(cardId: string): void {
    root.flushKeys();
    if (root.focusedCard !== null && root.focusedCard.id === cardId) {
      root.focusedCard = null;
    }
    if (root.popoverFor !== null && root.popoverFor.id === cardId) {
      root.closePopover();
    }
    if (cardId === "clock" || cardId === "system" || cardId === "weather"
        || cardId === "calendar" || cardId === "music") {
      Config.setKey(["widgets", cardId], false);
      return;
    }
    Config.setKey(["widgets", "plugins"], Config.widgetsPlugins.filter(name => name !== cardId));
  }

  function pokeKeys(): void {
    // Keyboard moves and resizes use the grid only: any shown guides
    // disappear as soon as a key gesture happens.
    root.clearGuides();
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

    function enable(): void {
      Config.setKey(["widgets", "enabled"], true);
    }

    function disable(): void {
      Config.setKey(["widgets", "enabled"], false);
    }

    function toggleEnabled(): void {
      Config.setKey(["widgets", "enabled"], !Config.widgetsEnabled);
    }

    function enabledStatus(): string {
      return Config.widgetsEnabled ? "on" : "off";
    }
  }
}
