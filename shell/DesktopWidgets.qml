pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "lib/frame.js" as FrameLogic
import "lib/gamemode.js" as GameModeLogic
import "lib/widgets.js" as WidgetsLogic

// Desktop widget surface: one Bottom-layer window on the widget output,
// above the wallpaper Background layer and below windows. Every click
// and scroll passes through the empty input mask to the desktop, so the
// wallpaper context menu keeps working. Cards fade and rise in and out
// with the panel motion tokens.
PanelWindow {
  id: root

  readonly property var screenEntries: {
    const list = [];
    for (let i = 0; i < Quickshell.screens.length; i++) {
      const s = Quickshell.screens[i];
      list.push({ name: s.name, x: s.x, y: s.y, ref: s });
    }
    return list;
  }
  readonly property var picked: WidgetsLogic.widgetScreen(root.screenEntries, Config.barMonitor)
  readonly property var targetScreen: root.picked !== null && root.picked !== undefined ? root.picked.ref : null
  // Config exposes the card flags as widgetClock/Weather/System; the
  // flags object keeps the key names the pure helper expects.
  readonly property var cardFlags: ({
    enabled: Config.widgetsEnabled,
    clock: Config.widgetClock,
    system: Config.widgetSystem,
    weather: Config.widgetWeather
  })
  readonly property var visibleIds: WidgetsLogic.visibleCards(root.cardFlags)
  readonly property bool anyVisible: root.visibleIds.length > 0
  readonly property var frameGeom: FrameLogic.computeInsets({
    screenWidth: root.targetScreen ? root.targetScreen.width : 1920,
    screenHeight: root.targetScreen ? root.targetScreen.height : 1080,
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

  screen: root.targetScreen
  visible: root.targetScreen !== null && GameModeLogic.widgetsShown(root.anyVisible, GameMode.active)
  anchors {
    top: true
    left: true
  }
  margins {
    top: root.frameGeom.insets.top
    left: root.frameGeom.insets.left
  }
  implicitWidth: 744
  implicitHeight: 464
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  WlrLayershell.layer: WlrLayer.Bottom
  WlrLayershell.namespace: "noir-shell-widgets"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  mask: Region {}

  Component.onCompleted: {
    if (root.anyVisible) {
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

  FadeSlot {
    id: clockSlot

    x: 32
    y: 86
    width: 320
    height: 172
    wanted: root.visibleIds.indexOf("clock") !== -1

    ClockWidget {
      anchors.fill: parent
    }
  }

  FadeSlot {
    id: systemSlot

    x: 376
    y: 86
    width: 336
    height: 180
    wanted: root.visibleIds.indexOf("system") !== -1

    SystemWidget {
      anchors.fill: parent
      visible: systemSlot.wanted || systemSlot.opacity > 0.01
    }
  }

  FadeSlot {
    id: weatherSlot

    x: 32
    y: 282
    width: 320
    height: 150
    wanted: root.visibleIds.indexOf("weather") !== -1

    WeatherWidget {
      anchors.fill: parent
      visible: weatherSlot.wanted || weatherSlot.opacity > 0.01
    }
  }
}
