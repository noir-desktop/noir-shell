pragma Singleton

import QtQuick
import Quickshell
import "ui" as Ui

// Forwards motion tokens and rules to the noir-ui Motion singleton.
// Stiffness, damping and mass drive the entry springs; each surface reads
// its own speed multiplier, where 0 is instant.

Singleton {
  id: root

  readonly property real stiffness: 3.0
  readonly property real damping: 0.25
  readonly property real mass: 1.0
  readonly property real riseDistance: Ui.Motion.riseDistance
  readonly property int blendMs: Ui.Motion.blendMs
  readonly property int popoverEnterMs: Ui.Motion.popoverEnterMs
  readonly property int tabSlideMs: Ui.Motion.tabSlideMs
  readonly property int fadeMs: Ui.Motion.fadeMs
  readonly property int cascadeStepMs: Ui.Motion.cascadeStepMs
  readonly property int pulseMs: Ui.Motion.pulseMs

  Component.onCompleted: {
    Ui.Motion.configure(Config.motion);
  }

  Connections {
    target: Config
    function onMotionChanged(): void {
      Ui.Motion.configure(Config.motion);
    }
  }

  function speed(surface: string): real {
    return Ui.Motion.speed(surface);
  }

  function duration(baseMs: int, surface: string): int {
    return Ui.Motion.duration(baseMs, surface);
  }

  function stagger(index: int, stepMs: int, surface: string): int {
    return Ui.Motion.stagger(index, stepMs, surface);
  }
}
