.pragma library

function mode(speed, animators, busy) {
  if (speed === 0) {
    return "instant";
  }
  if (!animators || busy) {
    return "gui";
  }
  return "animators";
}

function switchDelayMs(speed, exitMs, hoverMs) {
  if (speed === 0) {
    return 0;
  }
  return Math.max(0, exitMs - hoverMs);
}
