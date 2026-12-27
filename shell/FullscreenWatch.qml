pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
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

  // Under Umbriel, output names with a fullscreen window on a workspace that
  // is on screen (null elsewhere, or until the first snapshot). The Wayland
  // toplevels above cannot tell workspaces apart: a fullscreen window left on
  // another workspace would keep the bars hidden on the one in use.
  property var umbrielNames: null
  // Same, counting fullscreen windows on workspaces that are not shown.
  property var umbrielAnyNames: null

  function isFullscreen(outputName: string): bool {
    if (root.umbrielNames !== null) {
      return root.umbrielNames.indexOf(outputName) !== -1;
    }
    return BarVisibility.outputHasFullscreen(root.entries, outputName);
  }

  // True while a fullscreen window still exists on the output, even one on
  // a workspace that is not shown. Tells a window that left from one that
  // only went out of sight.
  function hasFullscreenWindow(outputName: string): bool {
    if (root.umbrielAnyNames !== null) {
      return root.umbrielAnyNames.indexOf(outputName) !== -1;
    }
    return BarVisibility.outputHasFullscreen(root.entries, outputName);
  }

  // Output names that have a fullscreen window; the log line below reports changes.
  readonly property var fullscreenNames: root.umbrielNames !== null
    ? root.umbrielNames
    : BarVisibility.fullscreenOutputs(root.entries)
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

  Process {
    id: umbrielWindows

    command: ["umbriel", "subscribe", "windows"]
    running: Quickshell.env("UMBRIEL_SOCKET") !== ""

    stdout: SplitParser {
      onRead: line => {
        const names = BarVisibility.umbrielFullscreenOutputs(line);
        if (names !== null) {
          root.umbrielAnyNames = BarVisibility.umbrielFullscreenOutputs(line, true);
          root.umbrielNames = names;
        }
      }
    }

    // A dead stream must not freeze the last answer: fall back to the
    // toplevels and try again shortly.
    onExited: {
      root.umbrielAnyNames = null;
      root.umbrielNames = null;
      umbrielRetry.restart();
    }
  }

  Timer {
    id: umbrielRetry

    interval: 2000
    repeat: false
    onTriggered: umbrielWindows.running = Quickshell.env("UMBRIEL_SOCKET") !== ""
  }

  Component.onCompleted: refresh(null)
}
