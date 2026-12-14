import QtQuick
import QtTest
import "../shell/lib/motion.js" as MotionLogic

// Unit tests for shared motion rules (no compositor needed).
TestCase {
  name: "MotionRules"

  function test_default_speed_is_one() {
    var motion = { reduce: false, speed: 1, surfaces: { bar: 1, panel: 1, popover: 1, notification: 1, osd: 1 } };
    compare(MotionLogic.effectiveSpeed(motion, "panel"), 1);
  }

  function test_combined_speed() {
    var motion = { reduce: false, speed: 2, surfaces: { panel: 0.5 } };
    compare(MotionLogic.effectiveSpeed(motion, "panel"), 1);
  }

  function test_reduce_is_zero() {
    var motion = { reduce: true, speed: 2, surfaces: { panel: 1 } };
    compare(MotionLogic.effectiveSpeed(motion, "panel"), 0);
    compare(MotionLogic.effectiveSpeed(motion, "bar"), 0);
  }

  function test_clamps_range() {
    var high = { reduce: false, speed: 3, surfaces: { panel: 3 } };
    compare(MotionLogic.effectiveSpeed(high, "panel"), 3);
    var low = { reduce: false, speed: 0, surfaces: { panel: 1 } };
    compare(MotionLogic.effectiveSpeed(low, "panel"), 0);
  }

  function test_unknown_surface_is_one() {
    var motion = { reduce: false, speed: 1, surfaces: {} };
    compare(MotionLogic.effectiveSpeed(motion, "unknown-surface"), 1);
    var fast = { reduce: false, speed: 2, surfaces: {} };
    compare(MotionLogic.effectiveSpeed(fast, "unknown-surface"), 2);
  }

  function test_duration() {
    compare(MotionLogic.durationMs(200, 0), 0);
    compare(MotionLogic.durationMs(200, 2), 100);
  }

  function test_stagger() {
    compare(MotionLogic.staggerDelayMs(3, 40, 1), 120);
    compare(MotionLogic.staggerDelayMs(3, 40, 2), 60);
    compare(MotionLogic.staggerDelayMs(3, 40, 0), 0);
  }
}
