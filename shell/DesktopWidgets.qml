pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "lib/frame.js" as FrameLogic
import "lib/widgets.js" as WidgetsLogic
import "lib/widgetsidebar.js" as SidebarLogic
import "ui" as Ui

// Desktop widget surfaces: one Bottom-layer window per output that holds
// cards, above the wallpaper Background layer and below windows. An output
// without cards gets no surface at all. Every click and scroll passes
// through the empty input mask to the desktop, so the wallpaper context
// menu keeps working. Cards fade and rise in with the panel motion tokens.
//
// In edit mode every connected output gets a full-size surface, cards show
// a dashed outline with a grip handle and follow the pointer, and the
// toolbar pill on the default widget output ends (Done) or resets the mode.
// Dropping a card over another output moves it there (the drop outline and
// the "Drop here" pill mark the target), the chips under each card jump it
// between outputs, and Tab/arrows/M move the focused card from the
// keyboard with a solid focus ring; key moves save after 300 ms of quiet.
Scope {
  id: root

  // Config exposes the card flags as widgetClock/Weather/System/Calendar/
  // Music; the flags object keeps the key names the pure helper expects.
  readonly property var cardFlags: ({
    enabled: Config.widgetsEnabled,
    clock: Config.widgetClock,
    system: Config.widgetSystem,
    weather: Config.widgetWeather,
    calendar: Config.widgetCalendar,
    music: Config.widgetMusic
  })
  readonly property var visibleIds: WidgetsLogic.visibleCards(root.cardFlags)
  // Docked cards live only in the sidebar, never on the desktop.
  readonly property var desktopVisibleIds: SidebarLogic.desktopIds(root.visibleIds, Config.widgetLayout)
  // Every dockable id for dock counts and dock order: built-ins plus plugins.
  readonly property var sidebarAllIds: {
    const ids = WidgetsLogic.CARD_IDS.slice();
    const plugins = Config.widgetsPlugins || [];
    for (let i = 0; i < plugins.length; i++) {
      ids.push(plugins[i]);
    }
    return ids;
  }
  readonly property int dockedCount: SidebarLogic.dockedIds(root.sidebarAllIds, Config.widgetLayout).length
  readonly property var placements: {
    const out = [];
    for (let i = 0; i < root.desktopVisibleIds.length; i++) {
      const id = root.desktopVisibleIds[i];
      const layout = Config.widgetLayout[id];
      const placed = WidgetsLogic.placement(layout, id, Quickshell.screens, Config.barMonitor);
      if (placed !== null) {
        const fallback = WidgetsLogic.DEFAULT_LAYOUT[id];
        const size = {
          width: layout && typeof layout.width === "number" ? layout.width : fallback.width,
          height: layout && typeof layout.height === "number" ? layout.height : fallback.height
        };
        const fitted = WidgetsLogic.fitWidgetPlacement(id, placed, size, root.frameGeometry(placed.screen).insets);
        out.push(Object.assign({ id: id }, fitted));
      }
    }
    return out;
  }
  readonly property var grouped: WidgetsLogic.groupByScreen(root.placements)
  readonly property string defaultScreenName: {
    const picked = WidgetsLogic.widgetScreen(Quickshell.screens, Config.barMonitor);
    return picked !== null ? picked.name : "";
  }
  function frameGeometry(screen): var {
    return FrameLogic.computeInsets({
      screenWidth: screen.width,
      screenHeight: screen.height,
      style: Config.frameStyle,
      layout: Config.barLayout,
      singleEdge: FrameLogic.EDGES.indexOf(Quickshell.env("NOIR_SHELL_BAR_EDGE")) !== -1
        ? Quickshell.env("NOIR_SHELL_BAR_EDGE")
        : "bottom",
      barHeight: Config.barHeight,
      barHeightExplicit: Config.barHeightExplicit,
      frameBorder: Config.frameBorder,
      frameRadius: Config.frameRadius
    });
  }

  // Widget-surface plugin cards on the desktop, in membership order. A
  // card needs the plugin installed with the widgets surface, enabled,
  // and a service exposing widgetComponent; anything else stays listed
  // in Settings with an error but is never placed. Reading
  // nativeServices keeps the list in sync when services reload.
  readonly property var pluginCards: {
    const synced = PluginHost.nativeServices;
    const wanted = PluginHost.widgetPlugins;
    const out = [];
    const ids = SidebarLogic.desktopIds(Config.widgetsPlugins, Config.widgetLayout);
    for (let i = 0; i < ids.length; i++) {
      let info = null;
      for (let j = 0; j < wanted.length; j++) {
        if (wanted[j].id === ids[i]) {
          info = wanted[j];
          break;
        }
      }
      if (info === null || !info.hasWidget) {
        continue;
      }
      const service = PluginHost.nativeFor(ids[i]);
      if (service === null || service === undefined || service.widgetComponent === undefined) {
        continue;
      }
      const raw = Config.widgetLayout[ids[i]];
      // A saved size wins; the service size is only the default.
      const size = (raw !== undefined && typeof raw.width === "number" && typeof raw.height === "number")
        ? { width: raw.width, height: raw.height }
        : WidgetsLogic.widgetCardSize(service.widgetWidth, service.widgetHeight);
      const placed = WidgetsLogic.placement(
        raw !== undefined ? raw : { monitor: "", x: 32, y: 86 },
        ids[i], Quickshell.screens, Config.barMonitor);
      if (placed === null) {
        continue;
      }
      const insets = root.frameGeometry(placed.screen).insets;
      const bounded = WidgetsLogic.clampPluginPlacement(placed, size, insets);
      const fitted = WidgetsLogic.fitWidgetPlacement(ids[i], bounded, size, insets);
      out.push(Object.assign({ id: ids[i], name: info.name, icon: info.icon || "" }, fitted));
    }
    return out;
  }

  // Service-declared default sizes of the plugin cards on the desktop,
  // pushed to WidgetEditor for the popover and reset (which cannot see
  // the services themselves).
  readonly property var pluginSizeDefaults: {
    const defaults = {};
    const wanted = PluginHost.widgetPlugins;
    const ids = Config.widgetsPlugins;
    for (let i = 0; i < ids.length; i++) {
      let ok = false;
      for (let j = 0; j < wanted.length; j++) {
        if (wanted[j].id === ids[i] && wanted[j].hasWidget) {
          ok = true;
          break;
        }
      }
      if (!ok) {
        continue;
      }
      const service = PluginHost.nativeFor(ids[i]);
      if (service === null || service === undefined || service.widgetComponent === undefined) {
        continue;
      }
      defaults[ids[i]] = WidgetsLogic.widgetCardSize(service.widgetWidth, service.widgetHeight);
    }
    return defaults;
  }

  onPluginSizeDefaultsChanged: WidgetEditor.pluginDefaults = root.pluginSizeDefaults

  Component.onCompleted: {
    WidgetEditor.pluginDefaults = root.pluginSizeDefaults;
    if (root.visibleIds.length > 0) {
      console.log("noir-shell: widgets on " + root.visibleIds.length);
    }
  }

  Component {
    id: clockComponent

    ClockWidget {
      anchors.fill: parent
    }
  }

  Component {
    id: systemComponent

    SystemWidget {
      anchors.fill: parent
    }
  }

  Component {
    id: weatherComponent

    WeatherWidget {
      anchors.fill: parent
    }
  }

  Component {
    id: calendarComponent

    CalendarWidget {
      anchors.fill: parent
    }
  }

  Component {
    id: musicComponent

    MusicWidget {
      anchors.fill: parent
    }
  }

  function componentForCard(cardId: string): Component {
    if (cardId === "clock") {
      return clockComponent;
    }
    if (cardId === "system") {
      return systemComponent;
    }
    if (cardId === "weather") {
      return weatherComponent;
    }
    if (cardId === "calendar") {
      return calendarComponent;
    }
    if (cardId === "music") {
      return musicComponent;
    }
    const service = PluginHost.nativeFor(cardId);
    return (service !== null && service !== undefined && service.widgetComponent !== undefined)
      ? service.widgetComponent
      : null;
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: win

      required property ShellScreen modelData

      readonly property var group: root.grouped[win.modelData.name]
      readonly property bool editMode: WidgetEditor.active
      readonly property var frameGeom: FrameLogic.computeInsets({
        screenWidth: win.modelData.width,
        screenHeight: win.modelData.height,
        style: Config.frameStyle,
        layout: Config.barLayout,
        singleEdge: FrameLogic.EDGES.indexOf(Quickshell.env("NOIR_SHELL_BAR_EDGE")) !== -1
          ? Quickshell.env("NOIR_SHELL_BAR_EDGE")
          : "bottom",
        barHeight: Config.barHeight,
        barHeightExplicit: Config.barHeightExplicit,
        frameBorder: Config.frameBorder,
        frameRadius: Config.frameRadius
      })
      readonly property real animMs: Motion.speed("panel") === 0 ? 0 : Motion.duration(Motion.fadeMs, "panel")
      readonly property real risePx: Motion.speed("panel") === 0 ? 0 : Motion.riseDistance
      readonly property int areaWidth: win.modelData.width - win.frameGeom.insets.left - win.frameGeom.insets.right
      readonly property int areaHeight: win.modelData.height - win.frameGeom.insets.top - win.frameGeom.insets.bottom
      readonly property bool isDefaultOutput: win.modelData.name === root.defaultScreenName
      // The sidebar lives on the bar output: only that output shows the
      // edit-mode drop zone, a 96 px strip on the configured edge.
      readonly property bool isSidebarHost: win.modelData.name === root.defaultScreenName
      readonly property var dropZoneRect: SidebarLogic.dropZone(
        { width: win.areaWidth, height: win.areaHeight }, Config.widgetSidebarEdge, 96)
      // Center of the card being dragged, in this output's usable
      // coordinates: the ghost rect while crossing outputs, the live rect
      // while dragging inside this output.
      readonly property var dragCenter: {
        if (!WidgetEditor.dragging) {
          return null;
        }
        const ghost = WidgetEditor.dragGhost;
        if (ghost !== null && ghost.targetScreen === win.modelData.name) {
          return { x: ghost.x + ghost.width / 2, y: ghost.y + ghost.height / 2 };
        }
        const fc = WidgetEditor.focusedCard;
        if (fc !== null && fc.screen === win.modelData.name) {
          const live = WidgetEditor.cardRects[fc.id];
          if (live !== undefined && live.screen === win.modelData.name) {
            return { x: live.x + live.width / 2, y: live.y + live.height / 2 };
          }
        }
        return null;
      }
      readonly property bool zoneActive: win.dragCenter !== null && SidebarLogic.hitsDropZone(
        { x: win.dragCenter.x - 1, y: win.dragCenter.y - 1, width: 2, height: 2 }, win.dropZoneRect)
      readonly property bool surfaceConfigured: win.width === win.implicitWidth && win.height === win.implicitHeight
      readonly property bool useEditLayout: win.editMode ? win.surfaceConfigured : !win.surfaceConfigured

      screen: win.modelData
      visible: (win.group !== undefined || win.editMode) && GameMode.active !== true
      anchors {
        top: true
        left: true
      }
      margins {
        top: win.frameGeom.insets.top + (win.useEditLayout || !win.group ? 0 : win.group.bounds.y)
        left: win.frameGeom.insets.left + (win.useEditLayout || !win.group ? 0 : win.group.bounds.x)
      }
      implicitWidth: win.editMode ? win.areaWidth : (win.group ? win.group.bounds.width : 0)
      implicitHeight: win.editMode ? win.areaHeight : (win.group ? win.group.bounds.height : 0)
      exclusionMode: ExclusionMode.Ignore
      color: "transparent"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.namespace: "noir-shell-widgets"
      WlrLayershell.keyboardFocus: win.editMode ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

      // The mask stays empty outside edit mode except for interactive
      // card controls (music buttons/seek and calendar month buttons),
      // so every other click reaches the desktop.
      mask: Region {
        Region {
          x: win.toolbarRect.x
          y: win.toolbarRect.y
          width: win.toolbarRect.width
          height: win.toolbarRect.height
        }
        Region {
          x: win.cardRect0.x
          y: win.cardRect0.y
          width: win.cardRect0.width
          height: win.cardRect0.height
        }
        Region {
          x: win.cardRect1.x
          y: win.cardRect1.y
          width: win.cardRect1.width
          height: win.cardRect1.height
        }
        Region {
          x: win.cardRect2.x
          y: win.cardRect2.y
          width: win.cardRect2.width
          height: win.cardRect2.height
        }
        Region {
          x: win.cardRect3.x
          y: win.cardRect3.y
          width: win.cardRect3.width
          height: win.cardRect3.height
        }
        Region {
          x: win.cardRect4.x
          y: win.cardRect4.y
          width: win.cardRect4.width
          height: win.cardRect4.height
        }
        Region {
          x: win.interactiveRect0.x
          y: win.interactiveRect0.y
          width: win.interactiveRect0.width
          height: win.interactiveRect0.height
        }
        Region {
          x: win.interactiveRect1.x
          y: win.interactiveRect1.y
          width: win.interactiveRect1.width
          height: win.interactiveRect1.height
        }
        Region {
          x: win.interactiveRect2.x
          y: win.interactiveRect2.y
          width: win.interactiveRect2.width
          height: win.interactiveRect2.height
        }
        Region {
          x: win.interactiveRect3.x
          y: win.interactiveRect3.y
          width: win.interactiveRect3.width
          height: win.interactiveRect3.height
        }
        Region {
          x: win.interactiveRect4.x
          y: win.interactiveRect4.y
          width: win.interactiveRect4.width
          height: win.interactiveRect4.height
        }
        Region {
          x: win.interactiveRect5.x
          y: win.interactiveRect5.y
          width: win.interactiveRect5.width
          height: win.interactiveRect5.height
        }
        Region {
          x: win.interactiveRect6.x
          y: win.interactiveRect6.y
          width: win.interactiveRect6.width
          height: win.interactiveRect6.height
        }
      }

      readonly property var toolbarRect: (win.editMode && toolbar.visible)
        ? { x: toolbar.x, y: toolbar.y, width: toolbar.width, height: toolbar.height }
        : { x: 0, y: 0, width: 0, height: 0 }
      readonly property var cardRect0: win.editRectFor(0)
      readonly property var cardRect1: win.editRectFor(1)
      readonly property var cardRect2: win.editRectFor(2)
      readonly property var cardRect3: win.editRectFor(3)
      readonly property var cardRect4: win.editRectFor(4)
      // The calendar's Today button shows only off the current month, so
      // its mask slot follows the live CalendarWidget monthOffset.
      function calendarOffset(): int {
        if (!win.group || cardsRepeater.count <= 0) {
          return 0;
        }
        const cards = win.group.cards;
        let index = -1;
        for (let i = 0; i < cards.length; i++) {
          if (cards[i].id === "calendar") {
            index = i;
            break;
          }
        }
        if (index < 0 || index >= cardsRepeater.count) {
          return 0;
        }
        const frame = cardsRepeater.itemAt(index);
        const content = frame ? frame.contentItem : null;
        return content && typeof content.monthOffset === "number" ? content.monthOffset : 0;
      }
      readonly property var interactiveMask: {
        if (win.editMode || !win.group) {
          return [];
        }
        const out = [];
        const cards = win.group.cards;
        for (let i = 0; i < cards.length; i++) {
          const fitted = WidgetsLogic.clampSize(cards[i].id, cards[i].width, cards[i].height,
            cards[i].x, cards[i].y, win.areaWidth, win.areaHeight);
          const sty = Config.widgetStyle[cards[i].id];
          const sc = sty && typeof sty.scale === "number" ? sty.scale : 1;
          const rects = WidgetsLogic.interactiveRects(cards[i].id,
            { x: cards[i].x - win.group.bounds.x, y: cards[i].y - win.group.bounds.y },
            fitted, sc, cards[i].id === "calendar" ? win.calendarOffset() : 0);
          for (let j = 0; j < rects.length; j++) {
            out.push(rects[j]);
          }
        }
        return out;
      }
      function interactiveRectAt(index: int): var {
        return index < win.interactiveMask.length
          ? win.interactiveMask[index]
          : { x: 0, y: 0, width: 0, height: 0 };
      }
      readonly property var interactiveRect0: win.interactiveRectAt(0)
      readonly property var interactiveRect1: win.interactiveRectAt(1)
      readonly property var interactiveRect2: win.interactiveRectAt(2)
      readonly property var interactiveRect3: win.interactiveRectAt(3)
      readonly property var interactiveRect4: win.interactiveRectAt(4)
      readonly property var interactiveRect5: win.interactiveRectAt(5)
      readonly property var interactiveRect6: win.interactiveRectAt(6)

      // Card slots expand around the card in edit mode for the -3 px
      // outline, the top-left grip tab and the top-right close button.
      function editRectFor(index: number): var {
        const zero = { x: 0, y: 0, width: 0, height: 0 };
        if (!win.editMode || !win.group) {
          return zero;
        }
        const card = win.group.cards[index];
        if (card === undefined) {
          return zero;
        }
        const live = cardsRepeater.itemAt(index);
        if (live === null) {
          return zero;
        }
        return { x: live.liveRect.x - 4, y: live.liveRect.y - 14, width: live.width + 14, height: live.height + 18 };
      }

      // Usable area of any output: global geometry plus usable size, so
      // key moves clamp against the card's output.
      function usableAreaFor(screenName: string): var {
        return FrameLogic.usableAreaFor(Quickshell.screens, screenName, {
          style: Config.frameStyle,
          layout: Config.barLayout,
          singleEdge: FrameLogic.EDGES.indexOf(Quickshell.env("NOIR_SHELL_BAR_EDGE")) !== -1
            ? Quickshell.env("NOIR_SHELL_BAR_EDGE")
            : "bottom",
          barHeight: Config.barHeight,
          barHeightExplicit: Config.barHeightExplicit,
          frameBorder: Config.frameBorder,
          frameRadius: Config.frameRadius
        });
      }

      // Saved or in-flight position of the focused card, whichever is newer.
      function focusedBase(fc: var): var {
        const pending = WidgetEditor.pendingKey;
        if (pending !== null && pending.id === fc.id) {
          return { x: pending.x, y: pending.y, screen: pending.monitor };
        }
        const cards = root.placements;
        for (let i = 0; i < cards.length; i++) {
          if (cards[i].id === fc.id) {
            return { x: cards[i].x, y: cards[i].y, screen: cards[i].screen };
          }
        }
        return null;
      }

      // A move keeps an in-flight key-resize size so the resize is
      // not lost when a move follows it before the quiet window.
      function pendingSizeFor(fc: var): var {
        const pending = WidgetEditor.pendingKey;
        if (pending !== null && pending.id === fc.id
            && typeof pending.width === "number" && typeof pending.height === "number") {
          return { width: pending.width, height: pending.height };
        }
        return WidgetEditor.cardSizes[fc.id] || { width: 320, height: 200 };
      }

      function moveFocused(dx: number, dy: number): void {
        const fc = WidgetEditor.focusedCard;
        if (fc === null) {
          return;
        }
        const base = win.focusedBase(fc);
        if (base === null) {
          return;
        }
        const area = win.usableAreaFor(base.screen);
        if (area === null) {
          return;
        }
        const size = win.pendingSizeFor(fc);
        const pos = WidgetsLogic.clampPosition(base.x + dx, base.y + dy, size.width, size.height, area.areaW, area.areaH);
        const pending = WidgetEditor.pendingKey;
        const keep = pending !== null && pending.id === fc.id
          && typeof pending.width === "number" && typeof pending.height === "number";
        WidgetEditor.pendingKey = keep
          ? { id: fc.id, monitor: base.screen, x: pos.x, y: pos.y, width: pending.width, height: pending.height }
          : { id: fc.id, monitor: base.screen, x: pos.x, y: pos.y };
        WidgetEditor.pokeKeys();
      }

      // Alt+arrows resize the focused card from the right or bottom
      // edge (Left/Up shrink, Right/Down grow); the top-left corner stays
      // fixed and the size flushes through the same batch as moves.
      function resizeFocused(dw: number, dh: number): void {
        const fc = WidgetEditor.focusedCard;
        if (fc === null) {
          return;
        }
        const base = win.focusedBase(fc);
        if (base === null) {
          return;
        }
        const area = win.usableAreaFor(base.screen);
        if (area === null) {
          return;
        }
        const live = win.pendingSizeFor(fc);
        const edge = dw !== 0 ? "right" : "bottom";
        const size = WidgetsLogic.resizeCard(
          { id: fc.id, x: base.x, y: base.y, width: live.width, height: live.height },
          edge, dw, dh, { width: area.areaW, height: area.areaH });
        WidgetEditor.pendingKey = {
          id: fc.id, monitor: base.screen, x: base.x, y: base.y,
          width: size.width, height: size.height
        };
        WidgetEditor.pokeKeys();
      }

      function cycleFocus(dir: number): void {
        const cards = root.placements;
        if (cards.length === 0) {
          return;
        }
        let idx = -1;
        const fc = WidgetEditor.focusedCard;
        if (fc !== null) {
          for (let i = 0; i < cards.length; i++) {
            if (cards[i].id === fc.id) {
              idx = i;
              break;
            }
          }
        }
        const next = cards[(idx + dir + cards.length) % cards.length];
        WidgetEditor.focusedCard = { screen: next.screen, id: next.id };
      }

      // G opens or closes the focused card's popover and moves focus
      // into it; the popover's own Escape closes it first.
      function togglePopoverForFocused(): void {
        const fc = WidgetEditor.focusedCard;
        if (fc === null) {
          return;
        }
        WidgetEditor.togglePopover(fc.screen, fc.id);
      }

      // D docks the focused card into the sidebar, or undocks it back to
      // its saved desktop spot, then moves focus to the next card.
      function toggleDockForFocused(): void {
        const fc = WidgetEditor.focusedCard;
        if (fc === null) {
          return;
        }
        const layout = Config.widgetLayout[fc.id];
        const docked = layout !== undefined && layout.docked === true;
        if (!docked) {
          const order = SidebarLogic.nextDockOrder(root.sidebarAllIds, Config.widgetLayout);
          Config.setKeys([
            { path: ["widgets", "layout", fc.id, "docked"], value: true },
            { path: ["widgets", "layout", fc.id, "dock_order"], value: order }
          ]);
        } else {
          Config.setKey(["widgets", "layout", fc.id, "docked"], false);
        }
        win.cycleFocus(1);
      }

      function moveFocusedToScreen(): void {
        const fc = WidgetEditor.focusedCard;
        if (fc === null) {
          return;
        }
        const screens = Quickshell.screens;
        if (screens.length < 2) {
          return;
        }
        let idx = 0;
        for (let i = 0; i < screens.length; i++) {
          if (screens[i].name === fc.screen) {
            idx = i;
            break;
          }
        }
        const next = screens[(idx + 1) % screens.length].name;
        const base = win.focusedBase(fc);
        if (base === null) {
          return;
        }
        const area = win.usableAreaFor(next);
        if (area === null) {
          return;
        }
        const size = win.pendingSizeFor(fc);
        const pos = WidgetsLogic.clampPosition(base.x, base.y, size.width, size.height, area.areaW, area.areaH);
        const pending = WidgetEditor.pendingKey;
        const keep = pending !== null && pending.id === fc.id
          && typeof pending.width === "number" && typeof pending.height === "number";
        WidgetEditor.pendingKey = keep
          ? { id: fc.id, monitor: next, x: pos.x, y: pos.y, width: pending.width, height: pending.height }
          : { id: fc.id, monitor: next, x: pos.x, y: pos.y };
        WidgetEditor.focusedCard = { screen: next, id: fc.id };
        WidgetEditor.pokeKeys();
      }

      // Keyboard path: Escape ends edit mode; Tab cycles the focused card,
      // arrows nudge it (Shift for 32 px) and M jumps it to the next
      // output. Only the default output holds focus, and a drag blocks
      // key moves. Focus follows click once the compositor grants it.
      Item {
        anchors.fill: parent
        focus: win.editMode && win.isDefaultOutput

        Keys.onPressed: event => {
          if (!win.editMode) {
            return;
          }
          if (event.key === Qt.Key_Escape) {
            WidgetEditor.done();
            event.accepted = true;
            return;
          }
          if (WidgetEditor.dragging) {
            return;
          }
          const big = (event.modifiers & Qt.ShiftModifier) !== 0;
          const step = big ? 32 : 8;
          const alt = (event.modifiers & Qt.AltModifier) !== 0;
          if (event.key === Qt.Key_Tab) {
            win.cycleFocus(big ? -1 : 1);
            event.accepted = true;
          } else if (event.key === Qt.Key_Backtab) {
            win.cycleFocus(-1);
            event.accepted = true;
          } else if (alt && event.key === Qt.Key_Left) {
            win.resizeFocused(-step, 0);
            event.accepted = true;
          } else if (alt && event.key === Qt.Key_Right) {
            win.resizeFocused(step, 0);
            event.accepted = true;
          } else if (alt && event.key === Qt.Key_Up) {
            win.resizeFocused(0, -step);
            event.accepted = true;
          } else if (alt && event.key === Qt.Key_Down) {
            win.resizeFocused(0, step);
            event.accepted = true;
          } else if (event.key === Qt.Key_Left) {
            win.moveFocused(-step, 0);
            event.accepted = true;
          } else if (event.key === Qt.Key_Right) {
            win.moveFocused(step, 0);
            event.accepted = true;
          } else if (event.key === Qt.Key_Up) {
            win.moveFocused(0, -step);
            event.accepted = true;
          } else if (event.key === Qt.Key_Down) {
            win.moveFocused(0, step);
            event.accepted = true;
          } else if (event.key === Qt.Key_M) {
            win.moveFocusedToScreen();
            event.accepted = true;
          } else if (event.key === Qt.Key_G) {
            win.togglePopoverForFocused();
            event.accepted = true;
          } else if (event.key === Qt.Key_D) {
            win.toggleDockForFocused();
            event.accepted = true;
          }
        }
      }

      // Live cross-monitor drag ghost following the pointer on the target output.
      Item {
        id: dragGhostItem

        readonly property var ghost: WidgetEditor.dragGhost
        readonly property bool active: win.editMode && ghost !== null && ghost.targetScreen === win.modelData.name

        visible: active
        x: active ? ghost.x : 0
        y: active ? ghost.y : 0
        width: active ? ghost.width : 0
        height: active ? ghost.height : 0
        z: 10

        Rectangle {
          id: ghostShadowSource

          anchors.fill: parent
          visible: false
          radius: Ui.Tokens.radiusCard
          color: Theme.elevated
        }

        MultiEffect {
          anchors.fill: parent
          source: ghostShadowSource
          autoPaddingEnabled: true
          shadowEnabled: true
          shadowColor: "black"
          shadowOpacity: 0.6
          shadowBlur: 1.0
          shadowVerticalOffset: 20
        }

        Loader {
          anchors.fill: parent
          sourceComponent: dragGhostItem.active ? root.componentForCard(dragGhostItem.ghost.cardId) : null
        }

        Shape {
          id: ghostOutline

          anchors.fill: parent
          anchors.margins: -3
          z: 1

          ShapePath {
            strokeColor: Theme.primary
            strokeWidth: 2
            strokeStyle: ShapePath.DashLine
            dashPattern: [5, 4]
            fillColor: "transparent"
            startX: 1 + 18
            startY: 1

            PathLine { x: ghostOutline.width - 1 - 18; y: 1 }
            PathArc { x: ghostOutline.width - 1; y: 1 + 18; radiusX: 18; radiusY: 18 }
            PathLine { x: ghostOutline.width - 1; y: ghostOutline.height - 1 - 18 }
            PathArc { x: ghostOutline.width - 1 - 18; y: ghostOutline.height - 1; radiusX: 18; radiusY: 18 }
            PathLine { x: 1 + 18; y: ghostOutline.height - 1 }
            PathArc { x: 1; y: ghostOutline.height - 1 - 18; radiusX: 18; radiusY: 18 }
            PathLine { x: 1; y: 1 + 18 }
            PathArc { x: 1 + 18; y: 1; radiusX: 18; radiusY: 18 }
          }
        }

        Rectangle {
          x: 16
          y: -11
          width: 32
          height: 16
          radius: 8
          z: 2
          color: Theme.primary

          Grid {
            anchors.centerIn: parent
            columns: 3
            rows: 2
            rowSpacing: 3
            columnSpacing: 3

            Repeater {
              model: 6

              Rectangle {
                width: 4
                height: 4
                radius: 2
                color: Theme.onPrimary
              }
            }
          }
        }
      }

      // Alignment guides for the pointer drag or resize in flight on
      // this output: solid 1 px Theme.primary lines, visual only, outside
      // the input mask and never saved.
      readonly property var myGuides: WidgetEditor.guides[win.modelData.name] || []

      Repeater {
        model: win.myGuides

        delegate: Rectangle {
          required property var modelData

          color: Theme.primary
          x: modelData.orientation === "v" ? modelData.pos : modelData.from
          y: modelData.orientation === "v" ? modelData.from : modelData.pos
          width: modelData.orientation === "v" ? 1 : modelData.to - modelData.from
          height: modelData.orientation === "v" ? modelData.to - modelData.from : 1
          z: 20
        }
      }

      // Toolbar pill on the default widget output while editing.
      Item {
        id: toolbar

        visible: win.editMode && win.surfaceConfigured && win.isDefaultOutput
        anchors.top: parent.top
        anchors.topMargin: 16
        anchors.horizontalCenter: parent.horizontalCenter
        width: toolbarRow.implicitWidth + 32
        height: 44

        Rectangle {
          anchors.fill: parent
          radius: 22
          color: Theme.elevated
          border.width: 1
          border.color: Theme.border
        }

        Row {
          id: toolbarRow

          anchors.centerIn: parent
          spacing: 12

          Text {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            text: qsTr("Editing widgets")
          }

          Ui.PanelPill {
            anchors.verticalCenter: parent.verticalCenter
            iconName: "refresh-cw"
            label: qsTr("Reset")
            Accessible.name: qsTr("Reset widget layout")
            onClicked: WidgetEditor.reset()
          }

          Ui.PanelPill {
            anchors.verticalCenter: parent.verticalCenter
            iconName: "check"
            label: qsTr("Done")
            accentBorder: true
            Accessible.name: qsTr("Done editing widgets")
            onClicked: WidgetEditor.done()
          }
        }
      }

      // Sidebar drop zone in edit mode: a 96 px strip on the sidebar
      // edge of the output that hosts the sidebar. Visual only; the card
      // drag already running carries the input. Releasing a card with its
      // center inside docks it instead of saving a position.
      Item {
        id: sidebarDropZone

        visible: win.editMode && win.surfaceConfigured && win.isSidebarHost
        x: win.dropZoneRect.x
        y: win.dropZoneRect.y
        width: win.dropZoneRect.width
        height: win.dropZoneRect.height
        z: 5

        Accessible.role: Accessible.Grouping
        Accessible.name: qsTr("Sidebar drop zone")
        Accessible.description: qsTr("Drop here to dock the widget")

        Shape {
          anchors.fill: parent

          ShapePath {
            strokeColor: win.zoneActive ? Theme.primary : Theme.outline
            strokeWidth: 2
            strokeStyle: win.zoneActive ? ShapePath.SolidLine : ShapePath.DashLine
            dashPattern: win.zoneActive ? [] : [1, 3]
            fillColor: win.zoneActive ? Qt.alpha(Theme.primary, 0.12) : "transparent"
            startX: 1 + 16
            startY: 1

            PathLine { x: sidebarDropZone.width - 1 - 16; y: 1 }
            PathArc { x: sidebarDropZone.width - 1; y: 1 + 16; radiusX: 16; radiusY: 16 }
            PathLine { x: sidebarDropZone.width - 1; y: sidebarDropZone.height - 1 - 16 }
            PathArc { x: sidebarDropZone.width - 1 - 16; y: sidebarDropZone.height - 1; radiusX: 16; radiusY: 16 }
            PathLine { x: 1 + 16; y: sidebarDropZone.height - 1 }
            PathArc { x: 1; y: sidebarDropZone.height - 1 - 16; radiusX: 16; radiusY: 16 }
            PathLine { x: 1; y: 1 + 16 }
            PathArc { x: 1 + 16; y: 1; radiusX: 16; radiusY: 16 }
          }
        }

        Column {
          anchors.centerIn: parent
          spacing: 4

          Ui.Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 20
            height: 20
            name: "layout-grid"
            tint: win.zoneActive ? Theme.primary : Theme.mutedForeground
          }

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: win.zoneActive ? Theme.primary : Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 13
            font.weight: Font.DemiBold
            textFormat: Text.PlainText
            text: qsTr("Sidebar")
          }

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: win.zoneActive ? Theme.primary : Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            textFormat: Text.PlainText
            text: win.zoneActive ? qsTr("Drop to dock") : qsTr("%1 docked").arg(root.dockedCount)
          }
        }
      }

      Repeater {
        id: cardsRepeater

        model: win.group ? win.group.cards : []

        delegate: WidgetFrame {
          required property var modelData

          cardId: modelData.id
          screenName: win.modelData.name
          screenX: win.modelData.x
          screenY: win.modelData.y
          insetLeft: win.frameGeom.insets.left
          insetTop: win.frameGeom.insets.top
          areaW: win.areaWidth
          areaH: win.areaHeight
          savedX: modelData.x
          savedY: modelData.y
          normalOffsetX: win.group.bounds.x
          normalOffsetY: win.group.bounds.y
          cardW: modelData.width
          cardH: modelData.height
          style: Config.widgetStyle[modelData.id]
          editMode: win.editMode
          surfaceConfigured: win.surfaceConfigured
          fadeMs: win.animMs
          risePx: win.risePx
          content: modelData.id === "clock" ? clockComponent
            : modelData.id === "system" ? systemComponent
            : modelData.id === "weather" ? weatherComponent
            : modelData.id === "calendar" ? calendarComponent : musicComponent
        }
      }
    }
  }

  // One tight Bottom-layer window per plugin widget card. The card is
  // click-through outside edit mode unless the service opts into clicks
  // with widgetInteractive === true; in edit mode the mask covers the
  // card plus the chips row, whatever the flag. Drops, chips and keys
  // run through WidgetFrame.
  Variants {
    model: root.pluginCards

    PanelWindow {
      id: pluginWin

      required property var modelData

      readonly property bool editMode: WidgetEditor.active
      readonly property var service: PluginHost.nativeFor(pluginWin.modelData.id)
      readonly property bool serviceOk: pluginWin.service !== null && pluginWin.service !== undefined
        && pluginWin.service.widgetComponent !== undefined
      // Widget plugins that opt into the spectrum get one demand token
      // while the card is visible; the host feeds them the shared frame
      // and Cava stops when the last placement drops out.
      readonly property bool wantsSpectrum: pluginWin.serviceOk
        && pluginWin.service.wantsSpectrum === true
      readonly property var widgetToken: pluginWin

      function syncWidgetDemand(): void {
        if (pluginWin.wantsSpectrum && pluginWin.visible) {
          CavaSpectrum.addWidgetConsumer(pluginWin.widgetToken);
        } else {
          CavaSpectrum.removeWidgetConsumer(pluginWin.widgetToken);
        }
      }

      Component.onCompleted: pluginWin.syncWidgetDemand()
      Component.onDestruction: CavaSpectrum.removeWidgetConsumer(pluginWin.widgetToken)
      onWantsSpectrumChanged: pluginWin.syncWidgetDemand()
      onVisibleChanged: pluginWin.syncWidgetDemand()

      Binding {
        target: pluginWin.service
        property: "spectrum"
        value: CavaSpectrum.widgetEligible ? CavaSpectrum.frame : []
        when: pluginWin.wantsSpectrum
      }
      readonly property var frameGeom: root.frameGeometry(pluginWin.modelData.screen)
      readonly property int areaWidth: pluginWin.modelData.screen.width - pluginWin.frameGeom.insets.left - pluginWin.frameGeom.insets.right
      readonly property int areaHeight: pluginWin.modelData.screen.height - pluginWin.frameGeom.insets.top - pluginWin.frameGeom.insets.bottom
      readonly property bool surfaceConfigured: pluginWin.width === pluginWin.implicitWidth && pluginWin.height === pluginWin.implicitHeight
      readonly property bool useEditLayout: pluginWin.editMode ? pluginWin.surfaceConfigured : !pluginWin.surfaceConfigured
      readonly property real animMs: Motion.speed("panel") === 0 ? 0 : Motion.duration(Motion.fadeMs, "panel")
      readonly property real risePx: Motion.speed("panel") === 0 ? 0 : Motion.riseDistance

      screen: pluginWin.modelData.screen
      visible: pluginWin.serviceOk && GameMode.active !== true
      anchors {
        top: true
        left: true
      }
      margins {
        top: pluginWin.frameGeom.insets.top + (pluginWin.useEditLayout ? 0 : pluginWin.modelData.y)
        left: pluginWin.frameGeom.insets.left + (pluginWin.useEditLayout ? 0 : pluginWin.modelData.x)
      }
      implicitWidth: pluginWin.editMode ? pluginWin.areaWidth : pluginWin.modelData.width
      implicitHeight: pluginWin.editMode ? pluginWin.areaHeight : pluginWin.modelData.height
      exclusionMode: ExclusionMode.Ignore
      color: "transparent"
      // Cards whose service sets widgetTyping while a text field has
      // focus rise to Top when on-demand focus reaches no Bottom-layer
      // surface; every other card stays on Bottom as today.
      WlrLayershell.layer: pluginWin.serviceOk && pluginWin.service.widgetTyping === true
        ? WlrLayer.Top : WlrLayer.Bottom
      WlrLayershell.namespace: "noir-shell-widgets"
      // Cards whose service opts in with widgetKeyboard take on-demand
      // focus so their fields receive typing; edit mode keeps its rule.
      WlrLayershell.keyboardFocus: WidgetsLogic.pluginKeyboardFocus(
        pluginWin.editMode,
        pluginWin.serviceOk ? pluginWin.service.widgetKeyboard : false) === "ondemand"
        ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

      // Mask rectangles come from the pure helper, not inline
      // arithmetic: a zero-size rect stands for the empty mask, the same
      // encoding the built-in window uses for its idle card slots.
      readonly property var pluginMask: WidgetsLogic.pluginMaskRects(
        pluginWin.editMode,
        pluginWin.serviceOk ? pluginWin.service.widgetInteractive : undefined,
        pluginCard.liveRect)
      readonly property var pluginMaskRect: pluginWin.pluginMask.length > 0
        ? pluginWin.pluginMask[0]
        : { x: 0, y: 0, width: 0, height: 0 }

      mask: Region {
        Region {
          x: pluginWin.pluginMaskRect.x
          y: pluginWin.pluginMaskRect.y
          width: pluginWin.pluginMaskRect.width
          height: pluginWin.pluginMaskRect.height
        }
      }

      // Same alignment guides as the built-in window, for drags and
      // resizes of this card.
      readonly property var pluginGuides: WidgetEditor.guides[pluginWin.modelData.screen.name] || []

      Repeater {
        model: pluginWin.pluginGuides

        delegate: Rectangle {
          required property var modelData

          color: Theme.primary
          x: modelData.orientation === "v" ? modelData.pos : modelData.from
          y: modelData.orientation === "v" ? modelData.from : modelData.pos
          width: modelData.orientation === "v" ? 1 : modelData.to - modelData.from
          height: modelData.orientation === "v" ? modelData.to - modelData.from : 1
          z: 20
        }
      }

      Component {
        id: pluginCardWrapper

        WidgetCard {
          title: pluginWin.modelData.name
          iconName: pluginWin.modelData.icon

          Loader {
            anchors.fill: parent
            sourceComponent: pluginWin.serviceOk ? pluginWin.service.widgetComponent : null
          }
        }
      }

      WidgetFrame {
        id: pluginCard

        cardId: pluginWin.modelData.id
        screenName: pluginWin.modelData.screen.name
        screenX: pluginWin.modelData.screen.x
        screenY: pluginWin.modelData.screen.y
        insetLeft: pluginWin.frameGeom.insets.left
        insetTop: pluginWin.frameGeom.insets.top
        areaW: pluginWin.areaWidth
        areaH: pluginWin.areaHeight
        savedX: pluginWin.modelData.x
        savedY: pluginWin.modelData.y
        normalOffsetX: pluginWin.modelData.x
        normalOffsetY: pluginWin.modelData.y
        cardW: pluginWin.modelData.width
        cardH: pluginWin.modelData.height
        style: Config.widgetStyle[pluginWin.modelData.id]
        editMode: pluginWin.editMode
        surfaceConfigured: pluginWin.surfaceConfigured
        fadeMs: pluginWin.animMs
        risePx: pluginWin.risePx
        content: pluginWin.serviceOk ? pluginCardWrapper : null
      }
    }
  }

  // Per-card settings popover in its own Top-layer window so it always
  // sits above both built-in and plugin widget windows.
  PanelWindow {
    id: popoverWin

    readonly property var target: WidgetEditor.popoverFor
    readonly property var targetScreen: {
      if (target === null) {
        return null;
      }
      const list = Quickshell.screens;
      for (let i = 0; i < list.length; i++) {
        if (list[i].name === target.screen) {
          return list[i];
        }
      }
      return null;
    }
    readonly property var targetArea: target !== null
      ? FrameLogic.usableAreaFor(Quickshell.screens, target.screen, {
        style: Config.frameStyle,
        layout: Config.barLayout,
        singleEdge: FrameLogic.EDGES.indexOf(Quickshell.env("NOIR_SHELL_BAR_EDGE")) !== -1
          ? Quickshell.env("NOIR_SHELL_BAR_EDGE")
          : "bottom",
        barHeight: Config.barHeight,
        barHeightExplicit: Config.barHeightExplicit,
        frameBorder: Config.frameBorder,
        frameRadius: Config.frameRadius
      })
      : null
    readonly property var targetRect: target !== null ? WidgetEditor.cardRects[target.id] : undefined
    readonly property var popPlace: (targetRect !== undefined && targetArea !== null)
      ? WidgetsLogic.popoverPlacement(
        targetRect,
        { width: popoverItem.width, height: popoverItem.height },
        { width: targetArea.areaW, height: targetArea.areaH })
      : { x: 0, y: 0, above: false }

    visible: WidgetEditor.active && target !== null && targetScreen !== null
      && targetArea !== null && targetRect !== undefined && GameMode.active !== true
    screen: targetScreen
    anchors {
      top: true
      bottom: true
      left: true
      right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "noir-shell-widgets-popover"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    onVisibleChanged: {
      if (visible) {
        popoverItem.forceActiveFocus();
      }
    }

    Connections {
      target: WidgetEditor

      function onPopoverForChanged(): void {
        if (popoverWin.visible) {
          popoverItem.forceActiveFocus();
        }
      }
    }

    WidgetPopoverDismissArea {
      anchors.fill: parent
      excludedItem: popoverItem
      onDismissed: WidgetEditor.closePopover()
    }

    WidgetPopover {
      id: popoverItem

      x: popoverWin.targetArea !== null ? popoverWin.targetArea.insets.left + popoverWin.popPlace.x : 0
      y: popoverWin.targetArea !== null ? popoverWin.targetArea.insets.top + popoverWin.popPlace.y : 0

      cardId: popoverWin.target !== null ? popoverWin.target.id : ""
      liveW: popoverWin.targetRect !== undefined ? popoverWin.targetRect.width : 320
      liveH: popoverWin.targetRect !== undefined ? popoverWin.targetRect.height : 200
      savedX: popoverWin.targetRect !== undefined ? popoverWin.targetRect.x : 0
      savedY: popoverWin.targetRect !== undefined ? popoverWin.targetRect.y : 0
      areaW: popoverWin.targetArea !== null ? popoverWin.targetArea.areaW : 1920
      areaH: popoverWin.targetArea !== null ? popoverWin.targetArea.areaH : 1080
    }
  }
  // Catch outside clicks on other outputs while the popover is open.
  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: dismissWin

      required property ShellScreen modelData

      screen: dismissWin.modelData
      visible: popoverWin.visible && dismissWin.modelData !== popoverWin.targetScreen
      anchors {
        top: true
        bottom: true
        left: true
        right: true
      }
      exclusionMode: ExclusionMode.Ignore
      color: "transparent"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "noir-shell-widgets-popover-dismiss"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

      WidgetPopoverDismissArea {
        anchors.fill: parent
        onDismissed: WidgetEditor.closePopover()
      }
    }
  }
}
