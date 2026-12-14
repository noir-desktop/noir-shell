pragma Singleton

import QtQuick
import Quickshell
import "lib/motion.js" as MotionLogic

// Shared motion tokens. Stiffness, damping and mass drive the entry
// springs; each surface reads its own speed multiplier, where 0 is instant.
Singleton {
  id: root

  readonly property real stiffness: 3.0
  readonly property real damping: 0.25
  readonly property real mass: 1.0
  readonly property real riseDistance: Tokens.riseDistance
  readonly property int blendMs: Tokens.blendMs
  readonly property int popoverEnterMs: Tokens.popoverEnterMs
  readonly property int tabSlideMs: Tokens.tabSlideMs
  readonly property int fadeMs: Tokens.fadeMs
  readonly property int cascadeStepMs: Tokens.cascadeStepMs
  readonly property int pulseMs: 900

  function speed(surface: string): real {
    return MotionLogic.effectiveSpeed(Config.motion, surface);
  }

  function duration(baseMs: int, surface: string): int {
    return MotionLogic.durationMs(baseMs, speed(surface));
  }

  function stagger(index: int, stepMs: int, surface: string): int {
    return MotionLogic.staggerDelayMs(index, stepMs, speed(surface));
  }
}
