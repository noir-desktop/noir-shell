pragma Singleton

import QtQuick
import Quickshell
import "ui" as Ui

// Forwards motion tokens and rules to the noir-ui Motion singleton.
// Each surface reads its own speed multiplier, where 0 is instant.
Singleton {
  id: root

  readonly property real riseDistance: Ui.Motion.riseDistance
  readonly property int blendMs: Ui.Motion.blendMs
  readonly property int popoverEnterMs: Ui.Motion.popoverEnterMs
  readonly property int tabSlideMs: Ui.Motion.tabSlideMs
  readonly property int fadeMs: Ui.Motion.fadeMs
  readonly property int cascadeStepMs: Ui.Motion.cascadeStepMs
  readonly property int pulseMs: Ui.Motion.pulseMs

  readonly property var curveOut: Ui.Motion.curveOut
  readonly property var curveIn: Ui.Motion.curveIn
  readonly property var curveInOut: Ui.Motion.curveInOut
  readonly property real overshoot: Ui.Motion.overshoot
  readonly property real springStiffness: Ui.Motion.springStiffness
  readonly property real springDamping: Ui.Motion.springDamping
  readonly property real springMass: Ui.Motion.springMass
  // Settle damping for the auto-hide bar slide; the vendor Motion stays unchanged.
  readonly property real settleDamping: 1.0
  readonly property int enterMs: Ui.Motion.enterMs
  readonly property int exitMs: Ui.Motion.exitMs
  readonly property int hoverMs: Ui.Motion.hoverMs

  readonly property bool useAnimators: Config.motion.animators !== false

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
