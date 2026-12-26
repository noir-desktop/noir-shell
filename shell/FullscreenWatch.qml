pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland
import "lib/barvisibility.js" as BarVisibility

// Tracks fullscreen windows per output without reading titles or app ids.
// ToplevelManager.toplevels can arrive late, so the entries bind to the
// model with an Instantiator instead of a one-shot read.
Singleton {
  id: root

  // Array of { fullscreen, minimized, screens } with screens an array of
  // output names, for BarVisibility.outputHasFullscreen.
  property var entries: []

  function isFullscreen(outputName: string): bool {
    return BarVisibility.outputHasFullscreen(root.entries, outputName);
  }

  // Output names that have a fullscreen window; the log line below reports changes.
  readonly property var fullscreenNames: BarVisibility.fullscreenOutputs(root.entries)
  property string lastLog: ""

  onFullscreenNamesChanged: {
    const line = "noir-shell: fullscreen windows on [" + root.fullscreenNames.join(", ") + "]";
    if (line !== root.lastLog) {
      root.lastLog = line;
      console.log(line);
    }
  }

  // `skip` is a holder that is going away: Instantiator still lists it while
  // objectRemoved runs, so counting it kept a closed game's fullscreen forever.
  function refresh(skip: var): void {
    const out = [];
    for (let i = 0; i < follow.count; i++) {
      const holder = follow.objectAt(i);
      if (!holder || !holder.top || holder === skip) {
        continue;
      }
      out.push({
        fullscreen: holder.top.fullscreen === true,
        minimized: holder.top.minimized === true,
        screens: holder.screenNames
      });
    }
    root.entries = out;
  }

  Instantiator {
    id: follow

    model: ToplevelManager.toplevels

    delegate: QtObject {
      id: holder

      required property var modelData
      readonly property var top: modelData
      readonly property var screenNames: {
        const names = [];
        const list = holder.top && holder.top.screens ? holder.top.screens : [];
        for (let i = 0; i < list.length; i++) {
          if (list[i] && list[i].name) {
            names.push(list[i].name);
          }
        }
        return names;
      }

      readonly property var follow: Connections {
        target: holder.top
        function onFullscreenChanged(): void {
          root.refresh(null);
        }
        function onMinimizedChanged(): void {
          root.refresh(null);
        }
        function onScreensChanged(): void {
          root.refresh(null);
        }
      }
    }

    onObjectAdded: (index, object) => root.refresh(null)
    onObjectRemoved: (index, object) => {
      root.refresh(object);
      Qt.callLater(() => root.refresh(null));
    }
  }

  // Safety net while a bar is hidden by fullscreen: re-read the live window
  // states every second, so a state change whose signal never came (a game
  // that leaves fullscreen through XWayland, say) cannot keep the bars away.
  Timer {
    interval: 1000
    repeat: true
    running: root.fullscreenNames.length > 0
    onTriggered: root.refresh(null)
  }

  Component.onCompleted: refresh(null)
}
