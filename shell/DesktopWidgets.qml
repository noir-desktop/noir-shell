pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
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
  readonly property var screenGeoms: Quickshell.screens.map(s => ({ name: s.name, x: s.x, y: s.y, width: s.width, height: s.height }))

  Component.onCompleted: {
    if (root.visibleIds.length > 0) {
      console.log("noir-shell: widgets on " + root.visibleIds.length);
    }
  }

  component FadeSlot: Item {
    id: slot

    property bool wanted: false

    visible: slot.opacity > 0.01
    opacity: slot.wanted ? 1 : 0

    Behavior on opacity {
      NumberAnimation {
        duration: root.animMs
        easing.type: Easing.OutCubic
      }
    }

    transform: Translate {
      y: (1 - slot.opacity) * root.risePx
    }
  }

  component CardLoader: Loader {
    id: cardLoader

    required property string cardId

    anchors.fill: parent
    sourceComponent: cardLoader.cardId === "clock" ? clockComponent
      : cardLoader.cardId === "system" ? systemComponent : weatherComponent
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
        const live = cardsRepeater.itemAt(index);
        if (live !== null && live.dragPos !== null) {
          return { x: live.dragPos.x, y: live.dragPos.y, width: card.width, height: card.height + 32 };
        }
        const pending = WidgetEditor.pendingKey;
        if (pending !== null && pending.id === card.id && pending.monitor === win.modelData.name) {
          return { x: pending.x, y: pending.y, width: card.width, height: card.height + 32 };
        }
        return { x: card.x, y: card.y, width: card.width, height: card.height + 32 };
      }

      function cardSavedRect(card: var): var {
        if (win.editMode || !win.group) {
          return { x: card.x, y: card.y };
        }
        return { x: card.x - win.group.bounds.x, y: card.y - win.group.bounds.y };
      }

      // Usable area of any output: global geometry plus usable size, so
      // drops, chips and key moves clamp against the target output.
      function usableAreaFor(screenName: string): var {
        let target = null;
        const screens = Quickshell.screens;
        for (let i = 0; i < screens.length; i++) {
          if (screens[i].name === screenName) {
            target = screens[i];
            break;
          }
        }
        if (target === null) {
          return null;
        }
        const geom = FrameLogic.computeInsets({
          screenWidth: target.width,
          screenHeight: target.height,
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
        return {
          x: target.x,
          y: target.y,
          width: target.width,
          height: target.height,
          insets: geom.insets,
          areaW: target.width - geom.insets.left - geom.insets.right,
          areaH: target.height - geom.insets.top - geom.insets.bottom
        };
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

      function assignCard(cardId: string, targetName: string): void {
        WidgetEditor.flushKeys();
        if (!win.group) {
          return;
        }
        let found = null;
        for (let i = 0; i < win.group.cards.length; i++) {
          if (win.group.cards[i].id === cardId) {
            found = win.group.cards[i];
            break;
          }
        }
        if (found === null) {
          return;
        }
        const area = win.usableAreaFor(targetName);
        if (area === null) {
          return;
        }
        const pos = WidgetsLogic.clampPosition(found.x, found.y, area.areaW, area.areaH, found.width, found.height);
        Config.setKeys([
          { path: ["widgets", "layout", cardId, "monitor"], value: targetName },
          { path: ["widgets", "layout", cardId, "x"], value: pos.x },
          { path: ["widgets", "layout", cardId, "y"], value: pos.y }
        ]);
        WidgetEditor.focusedCard = { screen: targetName, id: cardId };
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

        delegate: FadeSlot {
          property var dragPos: null

          readonly property real baseX: model.x - (WidgetEditor.active || !win.group ? 0 : win.group.bounds.x)
          readonly property real baseY: model.y - (WidgetEditor.active || !win.group ? 0 : win.group.bounds.y)
          readonly property var pendingPos: (WidgetEditor.pendingKey !== null && WidgetEditor.pendingKey.id === model.id && WidgetEditor.pendingKey.monitor === win.modelData.name)
            ? { x: WidgetEditor.pendingKey.x, y: WidgetEditor.pendingKey.y }
            : null
          readonly property string cardId: model.id
          readonly property bool isFocused: WidgetEditor.focusedCard !== null && WidgetEditor.focusedCard.id === model.id && WidgetEditor.focusedCard.screen === win.modelData.name

          x: dragPos !== null ? dragPos.x : (pendingPos !== null ? pendingPos.x : baseX)
          y: dragPos !== null ? dragPos.y : (pendingPos !== null ? pendingPos.y : baseY)
          width: model.width
          height: model.height
          wanted: true

          Accessible.role: Accessible.Grouping
          Accessible.name: model.id + " widget, on " + win.modelData.name + ", position " + model.x + ", " + model.y

          Component.onCompleted: reportSize()

          function reportSize(): void {
            WidgetEditor.cardSizes[model.id] = { width: width, height: height };
          }

          // Dashed outline with a six-dot grip while editing, plus a
          // solid ring on the keyboard-focused card.
          Shape {
            id: outlineShape

            anchors.fill: parent
            anchors.margins: -3
            visible: WidgetEditor.active

            ShapePath {
              strokeColor: Theme.primary
              strokeWidth: 2
              strokeStyle: ShapePath.DashLine
              dashPattern: [6, 4]
              fillColor: "transparent"
              startX: 1
              startY: 1

              PathLine { x: outlineShape.width - 1; y: 1 }
              PathLine { x: outlineShape.width - 1; y: outlineShape.height - 1 }
              PathLine { x: 1; y: outlineShape.height - 1 }
              PathLine { x: 1; y: 1 }
            }

            ShapePath {
              visible: isFocused
              strokeColor: Theme.primary
              strokeWidth: 2
              fillColor: "transparent"
              startX: 4
              startY: 4

              PathLine { x: outlineShape.width - 4; y: 4 }
              PathLine { x: outlineShape.width - 4; y: outlineShape.height - 4 }
              PathLine { x: 4; y: outlineShape.height - 4 }
              PathLine { x: 4; y: 4 }
            }
          }

          Grid {
            visible: WidgetEditor.active
            x: 10
            y: 10
            columns: 2
            rows: 3
            rowSpacing: 3
            columnSpacing: 3

            Repeater {
              model: 6

              Rectangle {
                width: 4
                height: 4
                radius: 2
                color: Theme.mutedForeground
              }
            }
          }

          CardLoader {
            cardId: model.id
          }

          // Output chips: one pill per connected output, the active one
          // filled. Clicking jumps the card there and follows it.
          Row {
            visible: WidgetEditor.active
            x: 0
            y: parent.height + 8
            width: parent.width
            clip: true
            spacing: 4

            Repeater {
              model: Quickshell.screens

              delegate: Controls.AbstractButton {
                required property ShellScreen modelData

                readonly property bool chipActive: modelData.name === win.modelData.name

                width: chipText.implicitWidth + 20
                height: 24
                hoverEnabled: true
                Accessible.name: "Move " + cardId + " widget to " + modelData.name

                background: Rectangle {
                  radius: 12
                  color: chipActive ? Theme.primary : Theme.elevated
                  border.width: 1
                  border.color: chipActive ? Theme.primary : Theme.border
                }

                contentItem: Text {
                  id: chipText

                  text: modelData.name
                  color: chipActive ? Theme.onPrimary : Theme.foreground
                  font.family: "Inter"
                  font.pixelSize: 12
                  horizontalAlignment: Text.AlignHCenter
                  verticalAlignment: Text.AlignVCenter
                  elide: Text.ElideRight
                }

                onClicked: win.assignCard(cardId, modelData.name)
              }
            }
          }

          MouseArea {
            anchors.fill: parent
            enabled: WidgetEditor.active
            hoverEnabled: true
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

            property real grabDX: 0
            property real grabDY: 0

            // A drag flushes pending key moves first so the saved layout
            // never goes back to a position the user already left.
            onPressed: mouse => {
              WidgetEditor.flushKeys();
              WidgetEditor.dragging = true;
              WidgetEditor.focusedCard = { screen: win.modelData.name, id: model.id };
              grabDX = mouse.x;
              grabDY = mouse.y;
            }
            onPositionChanged: mouse => {
              if (!pressed) {
                return;
              }
              parent.dragPos = WidgetsLogic.dragCard(
                { x: 0, y: 0, width: model.width, height: model.height },
                grabDX, grabDY,
                parent.x + mouse.x, parent.y + mouse.y,
                win.areaWidth, win.areaHeight);
              const gx = win.screen.x + win.frameGeom.insets.left + parent.x + mouse.x;
              const gy = win.screen.y + win.frameGeom.insets.top + parent.y + mouse.y;
              const target = WidgetsLogic.screenAt(gx, gy, root.screenGeoms);
              WidgetEditor.dropTargetName = target !== null ? target.name : "";
            }
            onReleased: mouse => {
              WidgetEditor.dragging = false;
              WidgetEditor.dropTargetName = "";
              if (parent.dragPos === null) {
                return;
              }
              const gx = win.screen.x + win.frameGeom.insets.left + parent.x + mouse.x;
              const gy = win.screen.y + win.frameGeom.insets.top + parent.y + mouse.y;
              const target = WidgetsLogic.screenAt(gx, gy, root.screenGeoms);
              const targetName = target !== null ? target.name : win.modelData.name;
              parent.dragPos = null;
              const area = win.usableAreaFor(targetName);
              if (area === null) {
                return;
              }
              const pos = WidgetsLogic.usablePosition(gx, gy,
                { x: area.x, y: area.y, width: area.width, height: area.height },
                area.insets, model.width, model.height);
              Config.setKeys([
                { path: ["widgets", "layout", model.id, "monitor"], value: targetName },
                { path: ["widgets", "layout", model.id, "x"], value: pos.x },
                { path: ["widgets", "layout", model.id, "y"], value: pos.y }
              ]);
              if (targetName !== win.modelData.name) {
                WidgetEditor.focusedCard = { screen: targetName, id: model.id };
              }
            }
          }
        }
      }
    }
  }
}
