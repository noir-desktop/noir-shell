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

  function refresh(): void {
    const out = [];
    for (let i = 0; i < follow.count; i++) {
      const holder = follow.objectAt(i);
      if (!holder || !holder.top) {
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
          root.refresh();
        }
        function onMinimizedChanged(): void {
          root.refresh();
        }
        function onScreensChanged(): void {
          root.refresh();
        }
      }
    }

    onObjectAdded: (index, object) => root.refresh()
    onObjectRemoved: (index, object) => root.refresh()
  }

  Component.onCompleted: refresh()
}
