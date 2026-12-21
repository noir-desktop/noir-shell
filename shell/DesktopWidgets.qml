pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "lib/frame.js" as FrameLogic
import "lib/widgets.js" as WidgetsLogic

// Desktop widget surfaces: one Bottom-layer window per output that holds
// cards, above the wallpaper Background layer and below windows. An output
// without cards gets no surface at all. Every click and scroll passes
// through the empty input mask to the desktop, so the wallpaper context
// menu keeps working. Cards fade and rise in with the panel motion tokens.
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

      screen: win.modelData
      visible: win.group !== undefined && GameMode.active !== true
      anchors {
        top: true
        left: true
      }
      margins {
        top: win.frameGeom.insets.top + (win.group ? win.group.bounds.y : 0)
        left: win.frameGeom.insets.left + (win.group ? win.group.bounds.x : 0)
      }
      implicitWidth: win.group ? win.group.bounds.width : 0
      implicitHeight: win.group ? win.group.bounds.height : 0
      exclusionMode: ExclusionMode.Ignore
      color: "transparent"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.namespace: "noir-shell-widgets"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

      mask: Region {}

      Repeater {
        model: win.group ? win.group.cards : []

        delegate: FadeSlot {
          x: model.x - (win.group ? win.group.bounds.x : 0)
          y: model.y - (win.group ? win.group.bounds.y : 0)
          width: model.width
          height: model.height
          wanted: true

          CardLoader {
            cardId: model.id
          }
        }
      }
    }
  }
}
