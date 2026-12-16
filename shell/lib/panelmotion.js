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
