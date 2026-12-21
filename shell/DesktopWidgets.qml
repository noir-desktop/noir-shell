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
          return { x: live.dragPos.x, y: live.dragPos.y, width: card.width, height: card.height };
        }
        return { x: card.x, y: card.y, width: card.width, height: card.height };
      }

      function cardSavedRect(card: var): var {
        if (win.editMode || !win.group) {
          return { x: card.x, y: card.y };
        }
        return { x: card.x - win.group.bounds.x, y: card.y - win.group.bounds.y };
      }

      // Focus scope so Escape ends edit mode once the compositor
      // grants this surface keyboard focus (focus follows click).
      Item {
        anchors.fill: parent
        focus: win.editMode

        Keys.onEscapePressed: {
          if (win.editMode) {
            WidgetEditor.done();
          }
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
          x: dragPos !== null ? dragPos.x : baseX
          y: dragPos !== null ? dragPos.y : baseY
          width: model.width
          height: model.height
          wanted: true

          // Dashed outline with a six-dot grip while editing.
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

          MouseArea {
            anchors.fill: parent
            enabled: WidgetEditor.active
            hoverEnabled: true
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

            property real grabDX: 0
            property real grabDY: 0

            onPressed: mouse => {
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
            }
            onReleased: {
              if (parent.dragPos === null) {
                return;
              }
              const pos = parent.dragPos;
              parent.dragPos = null;
              Config.setKeys([
                { path: ["widgets", "layout", model.id, "monitor"], value: win.modelData.name },
                { path: ["widgets", "layout", model.id, "x"], value: pos.x },
                { path: ["widgets", "layout", model.id, "y"], value: pos.y }
              ]);
            }
          }
        }
      }
    }
  }
}
