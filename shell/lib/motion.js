.pragma library

// Shared motion rules. Pure logic, tested without a compositor.
// Speed 0 means instant. reduce makes every transition instant.

var SURFACES = ["bar", "panel", "popover", "notification", "osd"];
var DEFAULT_SPEED = 1;

function clampSpeed(value) {
  if (typeof value !== "number" || !isFinite(value)) {
    return DEFAULT_SPEED;
  }
  return Math.min(3, Math.max(0, value));
}

function effectiveSpeed(motion, surface) {
  if (motion && motion.reduce === true) {
    return 0;
  }
  var speed = (motion && typeof motion.speed === "number") ? motion.speed : DEFAULT_SPEED;
  var surfaces = (motion && motion.surfaces) || {};
  var surfaceSpeed = (typeof surfaces[surface] === "number") ? surfaces[surface] : DEFAULT_SPEED;
  return clampSpeed(speed * surfaceSpeed);
}

function durationMs(baseMs, speed) {
  if (speed === 0) {
    return 0;
  }
  return Math.round(baseMs / speed);
}

function staggerDelayMs(index, stepMs, speed) {
  if (speed === 0) {
    return 0;
  }
  return Math.round(index * stepMs / speed);
}
