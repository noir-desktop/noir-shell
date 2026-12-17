pragma Singleton

import QtQuick
import Quickshell
import "lib/osd.js" as OsdLogic

// OSD indicator state for hardware key presses. The overlay card in
// OsdOverlay.qml reads kind, percent and active from here.
Singleton {
  id: root

  property string kind: ""
  property int percent: 0
  property bool active: false
  property real shownAt: 0

  signal shown(string showKind)

  function show(showKind: string, value: int): void {
    const state = OsdLogic.showState(showKind, value, Date.now());
    if (!state) {
      return;
    }
    kind = state.kind;
    percent = state.percent;
    shownAt = Date.now();
    active = true;
    hideTimer.restart();
    shown(state.kind);
    console.log("noir-shell: osd " + kind + " " + percent);
  }

  function hide(): void {
    active = false;
    kind = "";
    hideTimer.stop();
  }

  Timer {
    id: hideTimer
    interval: OsdLogic.HIDE_MS
    repeat: false
    onTriggered: root.hide()
  }
}
