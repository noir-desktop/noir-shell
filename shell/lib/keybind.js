.pragma library

var MAX_KEYBIND_LENGTH = 64;

function isValidKeybind(value) {
  return typeof value === "string"
    && value.length <= MAX_KEYBIND_LENGTH
    && !/[\0-\x1f\x7f]/.test(value);
}

function keyName(key) {
  if (key === Qt.Key_Shift || key === Qt.Key_Control || key === Qt.Key_Alt
      || key === Qt.Key_Meta || key === Qt.Key_Super_L || key === Qt.Key_Super_R
      || key === Qt.Key_AltGr || key === Qt.Key_CapsLock || key === 0) {
    return "";
  }
  switch (key) {
  case Qt.Key_Space:
    return "Space";
  case Qt.Key_Return:
    return "Return";
  case Qt.Key_Enter:
    return "Return";
  case Qt.Key_Tab:
    return "Tab";
  case Qt.Key_Backtab:
    return "Tab";
  case Qt.Key_Backspace:
    return "BackSpace";
  case Qt.Key_Escape:
    return "Escape";
  case Qt.Key_Delete:
    return "Delete";
  case Qt.Key_Insert:
    return "Insert";
  case Qt.Key_Home:
    return "Home";
  case Qt.Key_End:
    return "End";
  case Qt.Key_PageUp:
    return "Page_Up";
  case Qt.Key_PageDown:
    return "Page_Down";
  case Qt.Key_Left:
    return "Left";
  case Qt.Key_Right:
    return "Right";
  case Qt.Key_Up:
    return "Up";
  case Qt.Key_Down:
    return "Down";
  case Qt.Key_Backslash:
    return "backslash";
  case Qt.Key_Slash:
    return "slash";
  case Qt.Key_Minus:
    return "minus";
  case Qt.Key_Equal:
    return "equal";
  case Qt.Key_Comma:
    return "comma";
  case Qt.Key_Period:
    return "period";
  case Qt.Key_Semicolon:
    return "semicolon";
  case Qt.Key_Apostrophe:
    return "apostrophe";
  case Qt.Key_BracketLeft:
    return "bracketleft";
  case Qt.Key_BracketRight:
    return "bracketright";
  case Qt.Key_QuoteLeft:
    return "grave";
  default:
    break;
  }
  if (key >= Qt.Key_F1 && key <= Qt.Key_F35) {
    return "F" + (key - Qt.Key_F1 + 1);
  }
  if (key >= Qt.Key_A && key <= Qt.Key_Z) {
    return String.fromCharCode(key);
  }
  if (key >= Qt.Key_0 && key <= Qt.Key_9) {
    return String.fromCharCode(key);
  }
  if (key >= 33 && key <= 126) {
    return String.fromCharCode(key);
  }
  return "";
}

// Formats a Qt key + modifiers into a shortcut chord string (e.g. "Super+Shift+W").
// Returns "" when only modifier keys are held.
function formatKeyChord(key, modifiers) {
  const name = keyName(key);
  if (name === "") {
    return "";
  }
  const parts = [];
  if (modifiers & Qt.MetaModifier) {
    parts.push("Super");
  }
  if (modifiers & Qt.ControlModifier) {
    parts.push("Ctrl");
  }
  if (modifiers & Qt.AltModifier) {
    parts.push("Alt");
  }
  if (modifiers & Qt.ShiftModifier) {
    parts.push("Shift");
  }
  parts.push(name);
  return parts.join("+");
}

function toUmbrielChord(chord) {
  if (typeof chord !== "string") {
    return "";
  }
  const trimmed = chord.trim();
  if (trimmed === "") {
    return "";
  }
  const parts = trimmed.split("+");
  const out = [];
  for (let i = 0; i < parts.length; i++) {
    const part = parts[i].trim();
    if (part === "") {
      continue;
    }
    if (/^super$/i.test(part)) {
      out.push("Mod");
    } else if (part === "\\" || /^backslash$/i.test(part)) {
      out.push("backslash");
    } else if (part === "/" || /^slash$/i.test(part)) {
      out.push("slash");
    } else if (part === "-" || /^minus$/i.test(part)) {
      out.push("minus");
    } else if (part === "=" || /^equal$/i.test(part)) {
      out.push("equal");
    } else {
      out.push(part);
    }
  }
  return out.join("+");
}

function canonicalChord(chord) {
  const converted = toUmbrielChord(chord);
  if (converted === "") {
    return "";
  }
  const parts = converted.split("+");
  const out = [];
  for (let i = 0; i < parts.length; i++) {
    const upper = parts[i].trim().toUpperCase();
    out.push(upper === "SUPER" ? "MOD" : upper);
  }
  return out.join("+");
}

function findKeybindConflictInList(keybinds, chord, ownActions) {
  const wanted = canonicalChord(chord);
  if (wanted === "" || !Array.isArray(keybinds)) {
    return null;
  }
  for (let i = 0; i < keybinds.length; i++) {
    const entry = keybinds[i];
    if (!entry || typeof entry !== "object") {
      continue;
    }
    const native = typeof entry.chord === "string" ? entry.chord : "";
    if (canonicalChord(native) !== wanted) {
      continue;
    }
    const action = typeof entry.action === "string" ? entry.action : "";
    if (Array.isArray(ownActions) && ownActions.indexOf(action) !== -1) {
      return null;
    }
    return { chord: native, action: action };
  }
  return null;
}
