pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "lib/frame.js" as FrameLogic
import "lib/widgets.js" as WidgetsLogic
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

  // Config exposes the card flags as widgetClock/Weather/System; the
  // flags object keeps the key names the pure helper expects.
  readonly property var cardFlags: ({
    enabled: Config.widgetsEnabled,
    clock: Config.widgetClock,
    system: Config.widgetSystem,
    weather: Config.widgetWeather
  })
  readonly property var visibleIds: WidgetsLogic.visibleCards(root.cardFlags)
  readonly property var placements: {
    const out = [];
    for (let i = 0; i < root.visibleIds.length; i++) {
      const id = root.visibleIds[i];
      const placed = WidgetsLogic.placement(Config.widgetLayout[id], id, Quickshell.screens, Config.barMonitor);
      if (placed !== null) {
        out.push({ id: id, screen: placed.screen, x: placed.x, y: placed.y });
      }
    }
    return out;
  }
  readonly property var grouped: WidgetsLogic.groupByScreen(root.placements)
  readonly property string defaultScreenName: {
    const picked = WidgetsLogic.widgetScreen(Quickshell.screens, Config.barMonitor);
    return picked !== null ? picked.name : "";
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
    const ids = Config.widgetsPlugins;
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
      const size = WidgetsLogic.widgetCardSize(service.widgetWidth, service.widgetHeight);
      const placed = WidgetsLogic.placement(
        raw !== undefined ? raw : { monitor: "", x: 32, y: 86 },
        ids[i], Quickshell.screens, Config.barMonitor);
      if (placed === null) {
        continue;
      }
      out.push({ id: ids[i], name: info.name, screen: placed.screen,
        x: placed.x, y: placed.y, width: size.width, height: size.height });
    }
    return out;
  }

  Component.onCompleted: {
    if (root.visibleIds.length > 0) {
      console.log("noir-shell: widgets on " + root.visibleIds.length);
    }
    console.log("noir-shell: widget-debug valid=" + Config.configValid
      + " enabled=" + Config.widgetsEnabled + " layout=" + JSON.stringify(Config.widgetLayout));
    const fresh = [];
    for (let i = 0; i < root.visibleIds.length; i++) {
      const placed = WidgetsLogic.placement(Config.widgetLayout[root.visibleIds[i]], root.visibleIds[i], Quickshell.screens, Config.barMonitor);
      if (placed !== null) {
        fresh.push(root.visibleIds[i]);
      }
    }
    console.log("noir-shell: widget-debug fresh=" + JSON.stringify(fresh)
      + " screensNow=" + Quickshell.screens.length);
    const scr = Quickshell.screens;
    console.log("noir-shell: widget-debug isArray=" + Array.isArray(scr)
      + " first=" + (scr.length > 0 ? (typeof scr[0].x + ":" + scr[0].x + ":" + scr[0].name) : "none")
      + " pick=" + (WidgetsLogic.widgetScreen(scr, "") === null ? "null" : WidgetsLogic.widgetScreen(scr, "").name));
    console.log("noir-shell: widget-debug screens="
      + Quickshell.screens.map(s => s.name + "@" + s.x + "," + s.y + ":" + s.width + "x" + s.height).join(" ")
      + " placements=" + JSON.stringify(root.placements.map(p => ({ id: p.id, screen: p.screen.name, x: p.x, y: p.y })))
      + " groups=" + JSON.stringify(Object.keys(root.grouped)));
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

      screen: win.modelData
      visible: (win.group !== undefined || win.editMode) && GameMode.active !== true
      anchors {
        top: true
        left: true
      }
      margins {
        top: win.frameGeom.insets.top + (win.editMode || !win.group ? 0 : win.group.bounds.y)
        left: win.frameGeom.insets.left + (win.editMode || !win.group ? 0 : win.group.bounds.x)
      }
      implicitWidth: win.editMode ? win.areaWidth : (win.group ? win.group.bounds.width : 0)
      implicitHeight: win.editMode ? win.areaHeight : (win.group ? win.group.bounds.height : 0)
      exclusionMode: ExclusionMode.Ignore
      color: "transparent"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.namespace: "noir-shell-widgets"
      WlrLayershell.keyboardFocus: win.editMode ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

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
      }

      readonly property var toolbarRect: (win.editMode && toolbar.visible)
        ? { x: toolbar.x, y: toolbar.y, width: toolbar.width, height: toolbar.height }
        : { x: 0, y: 0, width: 0, height: 0 }
      readonly property var cardRect0: win.editRectFor(0)
      readonly property var cardRect1: win.editRectFor(1)
      readonly property var cardRect2: win.editRectFor(2)

      // Card slots grow 32 px down in edit mode for the output chips row.
      function editRectFor(index: number): var {
        const zero = { x: 0, y: 0, width: 0, height: 0 };
        if (!win.editMode || !win.group) {
          return zero;
        }
        const card = win.group.cards[index];
        if (card === undefined) {
          return zero;
        }
        // The card reports its live rectangle (drag, pending key move or
        // saved position); the slot grows 32 px down for the chips row.
        const live = cardsRepeater.itemAt(index);
        if (live === null) {
          return zero;
        }
        return { x: live.liveRect.x, y: live.liveRect.y, width: card.width, height: card.height + 32 };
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
        const size = WidgetEditor.cardSizes[fc.id] || { width: 320, height: 200 };
        const pos = WidgetsLogic.clampPosition(base.x + dx, base.y + dy, area.areaW, area.areaH, size.width, size.height);
        WidgetEditor.pendingKey = { id: fc.id, monitor: base.screen, x: pos.x, y: pos.y };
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
        const size = WidgetEditor.cardSizes[fc.id] || { width: 320, height: 200 };
        const pos = WidgetsLogic.clampPosition(base.x, base.y, area.areaW, area.areaH, size.width, size.height);
        WidgetEditor.pendingKey = { id: fc.id, monitor: next, x: pos.x, y: pos.y };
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
          if (event.key === Qt.Key_Tab) {
            win.cycleFocus(big ? -1 : 1);
            event.accepted = true;
          } else if (event.key === Qt.Key_Backtab) {
            win.cycleFocus(-1);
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
          }
        }
      }

      // Drop outline plus "Drop here" pill on the output under the pointer.
      Shape {
        id: dropShape

        anchors.fill: parent
        anchors.margins: 8
        visible: win.editMode && WidgetEditor.dropTargetName === win.modelData.name

        ShapePath {
          strokeColor: Theme.primary
          strokeWidth: 2
          strokeStyle: ShapePath.DashLine
          dashPattern: [8, 6]
          fillColor: "transparent"
          startX: 1
          startY: 1

          PathLine { x: dropShape.width - 1; y: 1 }
          PathLine { x: dropShape.width - 1; y: dropShape.height - 1 }
          PathLine { x: 1; y: dropShape.height - 1 }
          PathLine { x: 1; y: 1 }
        }
      }

      Rectangle {
        anchors.centerIn: parent
        visible: win.editMode && WidgetEditor.dropTargetName === win.modelData.name
        width: dropLabel.implicitWidth + 32
        height: 36
        radius: 18
        color: Theme.primary

        Text {
          id: dropLabel

          anchors.centerIn: parent
          color: Theme.onPrimary
          font.family: "Inter"
          font.pixelSize: 14
          text: qsTr("Drop here")
        }
      }

      // Toolbar pill on the default widget output while editing.
      Item {
        id: toolbar

        visible: win.editMode && win.isDefaultOutput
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

      Repeater {
        id: cardsRepeater

        model: win.group ? win.group.cards : []

        delegate: WidgetFrame {
          cardId: model.id
          screenName: win.modelData.name
          screenX: win.modelData.x
          screenY: win.modelData.y
          insetLeft: win.frameGeom.insets.left
          insetTop: win.frameGeom.insets.top
          areaW: win.areaWidth
          areaH: win.areaHeight
          savedX: model.x
          savedY: model.y
          normalOffsetX: win.group.bounds.x
          normalOffsetY: win.group.bounds.y
          cardW: model.width
          cardH: model.height
          editMode: win.editMode
          fadeMs: win.animMs
          risePx: win.risePx
          content: model.id === "clock" ? clockComponent
            : model.id === "system" ? systemComponent : weatherComponent
        }
      }
    }
  }

  // One tight Bottom-layer window per plugin widget card. The card is
  // always interactive (its mask covers the card, plus the chips row
  // while editing); drops, chips and keys run through WidgetFrame.
  Variants {
    model: root.pluginCards

    PanelWindow {
      id: pluginWin

      required property var modelData

      readonly property bool editMode: WidgetEditor.active
      readonly property var service: PluginHost.nativeFor(pluginWin.modelData.id)
      readonly property bool serviceOk: pluginWin.service !== null && pluginWin.service !== undefined
        && pluginWin.service.widgetComponent !== undefined
      readonly property var frameGeom: FrameLogic.computeInsets({
        screenWidth: pluginWin.modelData.screen.width,
        screenHeight: pluginWin.modelData.screen.height,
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
      readonly property int areaWidth: pluginWin.modelData.screen.width - pluginWin.frameGeom.insets.left - pluginWin.frameGeom.insets.right
      readonly property int areaHeight: pluginWin.modelData.screen.height - pluginWin.frameGeom.insets.top - pluginWin.frameGeom.insets.bottom
      readonly property real animMs: Motion.speed("panel") === 0 ? 0 : Motion.duration(Motion.fadeMs, "panel")
      readonly property real risePx: Motion.speed("panel") === 0 ? 0 : Motion.riseDistance

      screen: pluginWin.modelData.screen
      visible: pluginWin.serviceOk && GameMode.active !== true
      anchors {
        top: true
        left: true
      }
      margins {
        top: pluginWin.frameGeom.insets.top + (pluginWin.editMode ? 0 : pluginWin.modelData.y)
        left: pluginWin.frameGeom.insets.left + (pluginWin.editMode ? 0 : pluginWin.modelData.x)
      }
      implicitWidth: pluginWin.editMode ? pluginWin.areaWidth : pluginWin.modelData.width
      implicitHeight: pluginWin.editMode ? pluginWin.areaHeight : pluginWin.modelData.height
      exclusionMode: ExclusionMode.Ignore
      color: "transparent"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.namespace: "noir-shell-widgets"

      mask: Region {
        Region {
          x: pluginCard.liveRect.x
          y: pluginCard.liveRect.y
          width: pluginCard.liveRect.width
          height: pluginCard.liveRect.height
        }
        Region {
          x: pluginWin.chipsRect.x
          y: pluginWin.chipsRect.y
          width: pluginWin.chipsRect.width
          height: pluginWin.chipsRect.height
        }
      }

      readonly property var chipsRect: pluginWin.editMode
        ? { x: pluginCard.liveRect.x, y: pluginCard.liveRect.y + pluginWin.modelData.height + 8, width: pluginWin.modelData.width, height: 24 }
        : { x: 0, y: 0, width: 0, height: 0 }

      // Drop outline plus "Drop here" pill on the output under the pointer.
      Shape {
        id: pluginDropShape

        anchors.fill: parent
        anchors.margins: 8
        visible: pluginWin.editMode && WidgetEditor.dropTargetName === pluginWin.modelData.screen.name

        ShapePath {
          strokeColor: Theme.primary
          strokeWidth: 2
          strokeStyle: ShapePath.DashLine
          dashPattern: [8, 6]
          fillColor: "transparent"
          startX: 1
          startY: 1

          PathLine { x: pluginDropShape.width - 1; y: 1 }
          PathLine { x: pluginDropShape.width - 1; y: pluginDropShape.height - 1 }
          PathLine { x: 1; y: pluginDropShape.height - 1 }
          PathLine { x: 1; y: 1 }
        }
      }

      Rectangle {
        anchors.centerIn: parent
        visible: pluginWin.editMode && WidgetEditor.dropTargetName === pluginWin.modelData.screen.name
        width: pluginDropLabel.implicitWidth + 32
        height: 36
        radius: 18
        color: Theme.primary

        Text {
          id: pluginDropLabel

          anchors.centerIn: parent
          color: Theme.onPrimary
          font.family: "Inter"
          font.pixelSize: 14
          text: qsTr("Drop here")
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
        editMode: pluginWin.editMode
        fadeMs: pluginWin.animMs
        risePx: pluginWin.risePx
        content: pluginWin.serviceOk ? pluginWin.service.widgetComponent : null
      }
    }
  }
}
