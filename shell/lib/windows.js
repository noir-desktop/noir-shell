.pragma library

// Pure helpers for windows that exist only while they are in use. A window
// stays loaded while it is open, closing, or lingering after a close (the
// linger covers exit animations and callbacks still in flight). Tested by
// tst_windows.qml.

// Only real booleans count: a missing or stringly-typed state never keeps a
// window alive by accident.
function shouldKeepWindow(open, closing, lingering) {
  return open === true || closing === true || lingering === true;
}

// Clamps a linger time to whole milliseconds between 0 and 5000.
function lingerMs(ms) {
  if (typeof ms !== "number" || !isFinite(ms) || ms <= 0) {
    return 0;
  }
  return Math.min(5000, Math.round(ms));
}
