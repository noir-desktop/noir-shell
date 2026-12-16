pragma Singleton

import QtQuick
import Quickshell
import "lib/frames.js" as Frames

// Opt-in frame-time probe behind NOIR_SHELL_FRAME_LOG=1.
Singleton {
  id: root

  readonly property bool enabled: Quickshell.env("NOIR_SHELL_FRAME_LOG") === "1"

  property string _label: ""
  property var _deltas: []
  property bool _graphicsLogged: false

  function begin(label: string): void {
    if (!enabled) {
      return;
    }
    if (_label !== "") {
      end();
    }
    _label = label;
    _deltas = [];
    frameAnim.running = true;
    windowTimer.restart();
  }

  function end(): void {
    if (!enabled || _label === "") {
      return;
    }
    frameAnim.running = false;
    windowTimer.stop();
    const summary = Frames.summarize(_deltas);
    console.log(Frames.formatLine(_label, summary));
    _label = "";
    _deltas = [];
  }

  function reportGraphics(apiCode: int): void {
    if (!enabled || _graphicsLogged) {
      return;
    }
    _graphicsLogged = true;
    const loop = Quickshell.env("QSG_RENDER_LOOP");
    console.log(
      "noir-shell: frames graphics api=" + Frames.apiName(apiCode) +
      "(" + apiCode + ") renderLoop=" + (loop !== "" ? loop : "default")
    );
  }

  FrameAnimation {
    id: frameAnim
    running: false
    onTriggered: root._deltas.push(frameTime * 1000)
  }

  Timer {
    id: windowTimer
    interval: Frames.WINDOW_MS
    repeat: false
    onTriggered: root.end()
  }
}
