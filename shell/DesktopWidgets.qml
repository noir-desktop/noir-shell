pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "lib/blur.js" as BlurLogic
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
  // One placement list for the merged per-output window: native cards
  // plus plugin cards with a live service. cardsForScreen splits it per
  // screen, native first, with kind set; plugin name and icon survive for
  // the card chrome.
  readonly property var mergedPlacements: root.placements.concat(root.pluginCards)
  // Plugin cards whose service takes clicks outside edit mode.
  readonly property var interactivePluginIds: {
    const out = [];
    for (let i = 0; i < root.pluginCards.length; i++) {
      const service = PluginHost.nativeFor(root.pluginCards[i].id);
      if (service !== null && service !== undefined && service.widgetInteractive === true) {
        out.push(root.pluginCards[i].id);
      }
    }
    return out;
  }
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

      // Native cards first, then plugin cards with a live service, in
      // placement order; kind marks which is which.
      readonly property var screenCards: WidgetsLogic.cardsForScreen(root.mergedPlacements, win.modelData.name)
      readonly property var mergedBounds: WidgetsLogic.groupBounds(win.screenCards)
      readonly property bool editMode: WidgetEditor.active
      // A service typing into a text field lifts this window to Top with
      // focus; a service that only wants keys takes focus on Bottom.
      readonly property bool anyTyping: {
        for (let i = 0; i < win.screenCards.length; i++) {
          const card = win.screenCards[i];
          if (card.kind !== "plugin") {
            continue;
          }
          const service = PluginHost.nativeFor(card.id);
          if (service !== null && service !== undefined && service.widgetTyping === true) {
            return true;
          }
        }
        return false;
      }
      readonly property bool anyKeyboard: {
        for (let i = 0; i < win.screenCards.length; i++) {
          const card = win.screenCards[i];
          if (card.kind !== "plugin") {
            continue;
          }
          const service = PluginHost.nativeFor(card.id);
          if (service !== null && service !== undefined && service.widgetKeyboard === true) {
            return true;
          }
        }
        return false;
      }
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
      readonly property bool surfaceConfigured: win.width === win.implicitWidth && win.height === win.implicitHeight
      readonly property bool useEditLayout: win.editMode ? win.surfaceConfigured : !win.surfaceConfigured

      screen: win.modelData
      visible: Config.widgetsEnabled && (win.screenCards.length > 0 || win.editMode) && GameMode.active !== true
      anchors {
        top: true
        left: true
      }
      margins {
        top: win.frameGeom.insets.top + (win.useEditLayout || win.mergedBounds === null ? 0 : win.mergedBounds.y)
        left: win.frameGeom.insets.left + (win.useEditLayout || win.mergedBounds === null ? 0 : win.mergedBounds.x)
      }
      implicitWidth: win.editMode ? win.areaWidth : (win.mergedBounds !== null ? win.mergedBounds.width : 0)
      implicitHeight: win.editMode ? win.areaHeight : (win.mergedBounds !== null ? win.mergedBounds.height : 0)
      exclusionMode: ExclusionMode.Ignore
      color: "transparent"
      // Cards whose service sets widgetTyping while a text field has
      // focus rise to Top when on-demand focus reaches no Bottom-layer
      // surface; every other card stays on Bottom as before.
      WlrLayershell.layer: win.anyTyping ? WlrLayer.Top : WlrLayer.Bottom
      WlrLayershell.namespace: "noir-shell-widgets"
      // Edit mode and plugin cards whose service opts into keyboard take
      // on-demand focus so their fields receive typing; native cards keep
      // the click-through behavior of before.
      WlrLayershell.keyboardFocus: win.editMode || win.anyTyping || win.anyKeyboard
        ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

      // The mask stays empty outside edit mode except for native card
      // controls (music buttons/seek and calendar month buttons) and
      // interactive plugin cards, so every other click reaches the
      // desktop. In edit mode every card is masked with its edit chrome.
      // Quickshell Regions take only Region children, so the mask uses
      // fixed slots driven by maskList; idle slots are zero-size.
      function maskRectAt(index: int): var {
        return index < win.maskList.length
          ? win.maskList[index]
          : { x: 0, y: 0, width: 0, height: 0 };
      }
      // Translucent cards blur the wallpaper behind them when blur is on
      // and the backend is the compositor region. The rectangles are plain
      // window coordinates, not item regions: a card moves between the edit
      // layout and the merged-bounds layout, and an item region kept the
      // old position. One slot per mask slot; a solid or none card, or an
      // idle slot, is zero-size.
      function blurRectAt(index: int): var {
        const none = { x: 0, y: 0, width: 0, height: 0 };
        if (index >= cardsRepeater.count || !win.surfaceConfigured || win.editMode) {
          return none;
        }
        const frame = cardsRepeater.itemAt(index);
        const content = frame ? frame.contentItem : null;
        const plate = content && content.blurPlate ? content.blurPlate : null;
        if (!plate || !frame.visible || plate.width <= 0 || plate.height <= 0) {
          return none;
        }
        // Reading these makes the binding follow every move and resize.
        void (frame.x + frame.y + frame.width + frame.height + frame.opacity + frame.scale + win.width + win.height);
        const origin = plate.mapToItem(null, 0, 0);
        return { x: Math.round(origin.x), y: Math.round(origin.y), width: Math.round(plate.width), height: Math.round(plate.height) };
      }
      BackgroundEffect.blurRegion: BlurLogic.usesRegion(Config.barBlur, Config.barBlurBackend)
        ? widgetBlurRegion
        : null

      Region {
        id: widgetBlurRegion

        Region { x: win.blurRectAt(0).x; y: win.blurRectAt(0).y; width: win.blurRectAt(0).width; height: win.blurRectAt(0).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(1).x; y: win.blurRectAt(1).y; width: win.blurRectAt(1).width; height: win.blurRectAt(1).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(2).x; y: win.blurRectAt(2).y; width: win.blurRectAt(2).width; height: win.blurRectAt(2).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(3).x; y: win.blurRectAt(3).y; width: win.blurRectAt(3).width; height: win.blurRectAt(3).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(4).x; y: win.blurRectAt(4).y; width: win.blurRectAt(4).width; height: win.blurRectAt(4).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(5).x; y: win.blurRectAt(5).y; width: win.blurRectAt(5).width; height: win.blurRectAt(5).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(6).x; y: win.blurRectAt(6).y; width: win.blurRectAt(6).width; height: win.blurRectAt(6).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(7).x; y: win.blurRectAt(7).y; width: win.blurRectAt(7).width; height: win.blurRectAt(7).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(8).x; y: win.blurRectAt(8).y; width: win.blurRectAt(8).width; height: win.blurRectAt(8).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(9).x; y: win.blurRectAt(9).y; width: win.blurRectAt(9).width; height: win.blurRectAt(9).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(10).x; y: win.blurRectAt(10).y; width: win.blurRectAt(10).width; height: win.blurRectAt(10).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(11).x; y: win.blurRectAt(11).y; width: win.blurRectAt(11).width; height: win.blurRectAt(11).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(12).x; y: win.blurRectAt(12).y; width: win.blurRectAt(12).width; height: win.blurRectAt(12).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(13).x; y: win.blurRectAt(13).y; width: win.blurRectAt(13).width; height: win.blurRectAt(13).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(14).x; y: win.blurRectAt(14).y; width: win.blurRectAt(14).width; height: win.blurRectAt(14).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(15).x; y: win.blurRectAt(15).y; width: win.blurRectAt(15).width; height: win.blurRectAt(15).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(16).x; y: win.blurRectAt(16).y; width: win.blurRectAt(16).width; height: win.blurRectAt(16).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(17).x; y: win.blurRectAt(17).y; width: win.blurRectAt(17).width; height: win.blurRectAt(17).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(18).x; y: win.blurRectAt(18).y; width: win.blurRectAt(18).width; height: win.blurRectAt(18).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(19).x; y: win.blurRectAt(19).y; width: win.blurRectAt(19).width; height: win.blurRectAt(19).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(20).x; y: win.blurRectAt(20).y; width: win.blurRectAt(20).width; height: win.blurRectAt(20).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(21).x; y: win.blurRectAt(21).y; width: win.blurRectAt(21).width; height: win.blurRectAt(21).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(22).x; y: win.blurRectAt(22).y; width: win.blurRectAt(22).width; height: win.blurRectAt(22).height; radius: Ui.Tokens.radiusCard }
        Region { x: win.blurRectAt(23).x; y: win.blurRectAt(23).y; width: win.blurRectAt(23).width; height: win.blurRectAt(23).height; radius: Ui.Tokens.radiusCard }
      }

      mask: Region {
        Region { x: win.maskRectAt(0).x; y: win.maskRectAt(0).y; width: win.maskRectAt(0).width; height: win.maskRectAt(0).height }
        Region { x: win.maskRectAt(1).x; y: win.maskRectAt(1).y; width: win.maskRectAt(1).width; height: win.maskRectAt(1).height }
        Region { x: win.maskRectAt(2).x; y: win.maskRectAt(2).y; width: win.maskRectAt(2).width; height: win.maskRectAt(2).height }
        Region { x: win.maskRectAt(3).x; y: win.maskRectAt(3).y; width: win.maskRectAt(3).width; height: win.maskRectAt(3).height }
        Region { x: win.maskRectAt(4).x; y: win.maskRectAt(4).y; width: win.maskRectAt(4).width; height: win.maskRectAt(4).height }
        Region { x: win.maskRectAt(5).x; y: win.maskRectAt(5).y; width: win.maskRectAt(5).width; height: win.maskRectAt(5).height }
        Region { x: win.maskRectAt(6).x; y: win.maskRectAt(6).y; width: win.maskRectAt(6).width; height: win.maskRectAt(6).height }
        Region { x: win.maskRectAt(7).x; y: win.maskRectAt(7).y; width: win.maskRectAt(7).width; height: win.maskRectAt(7).height }
        Region { x: win.maskRectAt(8).x; y: win.maskRectAt(8).y; width: win.maskRectAt(8).width; height: win.maskRectAt(8).height }
        Region { x: win.maskRectAt(9).x; y: win.maskRectAt(9).y; width: win.maskRectAt(9).width; height: win.maskRectAt(9).height }
        Region { x: win.maskRectAt(10).x; y: win.maskRectAt(10).y; width: win.maskRectAt(10).width; height: win.maskRectAt(10).height }
        Region { x: win.maskRectAt(11).x; y: win.maskRectAt(11).y; width: win.maskRectAt(11).width; height: win.maskRectAt(11).height }
        Region { x: win.maskRectAt(12).x; y: win.maskRectAt(12).y; width: win.maskRectAt(12).width; height: win.maskRectAt(12).height }
        Region { x: win.maskRectAt(13).x; y: win.maskRectAt(13).y; width: win.maskRectAt(13).width; height: win.maskRectAt(13).height }
        Region { x: win.maskRectAt(14).x; y: win.maskRectAt(14).y; width: win.maskRectAt(14).width; height: win.maskRectAt(14).height }
        Region { x: win.maskRectAt(15).x; y: win.maskRectAt(15).y; width: win.maskRectAt(15).width; height: win.maskRectAt(15).height }
        Region { x: win.maskRectAt(16).x; y: win.maskRectAt(16).y; width: win.maskRectAt(16).width; height: win.maskRectAt(16).height }
        Region { x: win.maskRectAt(17).x; y: win.maskRectAt(17).y; width: win.maskRectAt(17).width; height: win.maskRectAt(17).height }
        Region { x: win.maskRectAt(18).x; y: win.maskRectAt(18).y; width: win.maskRectAt(18).width; height: win.maskRectAt(18).height }
        Region { x: win.maskRectAt(19).x; y: win.maskRectAt(19).y; width: win.maskRectAt(19).width; height: win.maskRectAt(19).height }
        Region { x: win.maskRectAt(20).x; y: win.maskRectAt(20).y; width: win.maskRectAt(20).width; height: win.maskRectAt(20).height }
        Region { x: win.maskRectAt(21).x; y: win.maskRectAt(21).y; width: win.maskRectAt(21).width; height: win.maskRectAt(21).height }
        Region { x: win.maskRectAt(22).x; y: win.maskRectAt(22).y; width: win.maskRectAt(22).width; height: win.maskRectAt(22).height }
        Region { x: win.maskRectAt(23).x; y: win.maskRectAt(23).y; width: win.maskRectAt(23).width; height: win.maskRectAt(23).height }
      }

      // The calendar's Today button shows only off the current month, so
      // its mask follows the live CalendarWidget monthOffset.
      function calendarOffset(): int {
        if (win.screenCards.length === 0 || cardsRepeater.count <= 0) {
          return 0;
        }
        let index = -1;
        for (let i = 0; i < win.screenCards.length; i++) {
          if (win.screenCards[i].id === "calendar") {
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
      // Native control rectangles in window coordinates, with the live
      // size, scale and calendar offset applied by the caller.
      function nativeControls(card: var): var {
        if (card.kind !== "native" || (card.id !== "music" && card.id !== "calendar")) {
          return [];
        }
        const fitted = WidgetsLogic.clampSize(card.id, card.width, card.height,
          card.x, card.y, win.areaWidth, win.areaHeight);
        const sty = Config.widgetStyle[card.id];
        const sc = sty && typeof sty.scale === "number" ? sty.scale : 1;
        return WidgetsLogic.interactiveRects(card.id,
          { x: card.x - win.mergedBounds.x, y: card.y - win.mergedBounds.y },
          fitted, sc, card.id === "calendar" ? win.calendarOffset() : 0);
      }
      // Mask input in window coordinates: placement shifted by the merged
      // bounds, with the live rectangle while a card drags.
      readonly property var maskInput: {
        if (win.mergedBounds === null) {
          return [];
        }
        const out = [];
        for (let i = 0; i < win.screenCards.length; i++) {
          const card = win.screenCards[i];
          const live = cardsRepeater.itemAt(i);
          out.push({
            id: card.id,
            kind: card.kind,
            x: card.x - win.mergedBounds.x,
            y: card.y - win.mergedBounds.y,
            width: card.width,
            height: card.height,
            interactiveRects: win.nativeControls(card),
            liveRect: live !== null ? live.liveRect : null
          });
        }
        return out;
      }
      // The edit buttons row above each card is 14 px tall, as the old
      // per-card mask used.
      readonly property var maskList: WidgetsLogic.maskRects(win.maskInput, root.interactivePluginIds, win.editMode, 14)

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
        const cards = root.mergedPlacements;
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
        const cards = root.mergedPlacements;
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

      // G opens the focused card's config window.
      function togglePopoverForFocused(): void {
        const fc = WidgetEditor.focusedCard;
        if (fc === null) {
          return;
        }
        ConfigState.show("widget", fc.id);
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

      Repeater {
        id: cardsRepeater

        model: win.screenCards

        delegate: WidgetFrame {
          id: frame

          required property var modelData

          // Plugin cards render their service component inside the shared
          // WidgetCard chrome; each card item is its own Cava demand
          // token, as the per-card window was before.
          readonly property var cardService: modelData.kind === "plugin"
            ? PluginHost.nativeFor(modelData.id) : null
          readonly property bool cardServiceOk: modelData.kind !== "plugin"
            || (frame.cardService !== null && frame.cardService !== undefined
              && frame.cardService.widgetComponent !== undefined)
          readonly property bool cardWantsSpectrum: modelData.kind === "plugin"
            && frame.cardServiceOk && frame.cardService.wantsSpectrum === true

          function syncCardDemand(): void {
            if (frame.cardWantsSpectrum && frame.visible) {
              CavaSpectrum.addWidgetConsumer(frame);
            } else {
              CavaSpectrum.removeWidgetConsumer(frame);
            }
          }

          Component.onCompleted: frame.syncCardDemand()
          Component.onDestruction: CavaSpectrum.removeWidgetConsumer(frame)
          onCardWantsSpectrumChanged: frame.syncCardDemand()
          onVisibleChanged: frame.syncCardDemand()

          Binding {
            target: frame.cardService
            property: "spectrum"
            value: CavaSpectrum.widgetEligible ? CavaSpectrum.frame : []
            when: frame.cardWantsSpectrum
          }

          Component {
            id: pluginContent

            WidgetCard {
              title: frame.modelData.name
              iconName: frame.modelData.icon

              Loader {
                anchors.fill: parent
                sourceComponent: frame.cardServiceOk ? frame.cardService.widgetComponent : null
              }
            }
          }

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
          normalOffsetX: win.mergedBounds !== null ? win.mergedBounds.x : 0
          normalOffsetY: win.mergedBounds !== null ? win.mergedBounds.y : 0
          cardW: modelData.width
          cardH: modelData.height
          style: Config.widgetStyle[modelData.id]
          editMode: win.editMode
          surfaceConfigured: win.surfaceConfigured
          fadeMs: win.animMs
          risePx: win.risePx
          content: modelData.kind === "plugin"
            ? (frame.cardServiceOk ? pluginContent : null)
            : (modelData.id === "clock" ? clockComponent
              : modelData.id === "system" ? systemComponent
              : modelData.id === "weather" ? weatherComponent
              : modelData.id === "calendar" ? calendarComponent : musicComponent)
        }
      }
    }
  }

  // Top-centered Reset / Done pill while editing widgets (outside the sidebar).
  PanelWindow {
    id: editBarWin

    readonly property var targetScreen: WidgetsLogic.widgetScreen(Quickshell.screens, Config.barMonitor)
    readonly property var area: targetScreen ? FrameLogic.usableAreaFor(Quickshell.screens, targetScreen.name, {
      style: Config.frameStyle,
      layout: Config.barLayout,
      singleEdge: Config.barEdge,
      barHeight: Config.barHeight,
      barHeightExplicit: Config.barHeightExplicit,
      frameBorder: Config.frameBorder,
      frameRadius: Config.frameRadius
    }) : null

    screen: targetScreen
    visible: WidgetEditor.active && targetScreen !== null
    anchors.top: true
    margins.top: area ? area.insets.top + 12 : 12
    implicitWidth: editBarPill.implicitWidth
    implicitHeight: editBarPill.implicitHeight
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "noir-shell-widgets-editbar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Rectangle {
      id: editBarPill

      implicitWidth: editBarRow.implicitWidth + 16
      implicitHeight: editBarRow.implicitHeight + 12
      radius: Ui.Tokens.radiusPill
      color: Theme.elevated
      border.width: 1
      border.color: Theme.border

      Row {
        id: editBarRow

        anchors.centerIn: parent
        spacing: 8

        Ui.Button {
          anchors.verticalCenter: parent.verticalCenter
          iconName: "refresh-cw"
          label: qsTr("Reset")
          Accessible.name: qsTr("Reset widget layout")
          onClicked: WidgetEditor.reset()
        }

        Ui.Button {
          anchors.verticalCenter: parent.verticalCenter
          iconName: "check"
          label: qsTr("Done")
          Accessible.name: qsTr("Done editing widgets")
          onClicked: WidgetEditor.done()
        }
      }
    }
  }
}
