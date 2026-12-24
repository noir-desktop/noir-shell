import QtQuick
import QtTest
import "../shell/lib/keybind.js" as KeybindLogic

TestCase {
  name: "KeybindLogic"

  function test_format_key_chord_with_modifiers() {
    compare(KeybindLogic.formatKeyChord(Qt.Key_Space, Qt.MetaModifier), "Super+Space");
    compare(KeybindLogic.formatKeyChord(Qt.Key_W, Qt.MetaModifier | Qt.ShiftModifier), "Super+Shift+W");
    compare(KeybindLogic.formatKeyChord(Qt.Key_Return, Qt.ControlModifier | Qt.AltModifier), "Ctrl+Alt+Return");
    compare(KeybindLogic.formatKeyChord(Qt.Key_Backslash, Qt.MetaModifier), "Super+backslash");
    compare(KeybindLogic.formatKeyChord(Qt.Key_Slash, Qt.MetaModifier | Qt.ShiftModifier), "Super+Shift+slash");
    compare(KeybindLogic.formatKeyChord(Qt.Key_F5, Qt.NoModifier), "F5");
  }

  function test_format_key_chord_ignores_bare_modifiers() {
    compare(KeybindLogic.formatKeyChord(Qt.Key_Super_L, Qt.MetaModifier), "");
    compare(KeybindLogic.formatKeyChord(Qt.Key_Shift, Qt.ShiftModifier), "");
    compare(KeybindLogic.formatKeyChord(Qt.Key_Control, Qt.ControlModifier), "");
    compare(KeybindLogic.formatKeyChord(Qt.Key_Alt, Qt.AltModifier), "");
    compare(KeybindLogic.formatKeyChord(Qt.Key_Meta, Qt.MetaModifier), "");
  }

  function test_is_valid_keybind() {
    verify(KeybindLogic.isValidKeybind(""));
    verify(KeybindLogic.isValidKeybind("Super+Space"));
    verify(KeybindLogic.isValidKeybind("Ctrl+Alt+T"));
    verify(!KeybindLogic.isValidKeybind(42));
    verify(!KeybindLogic.isValidKeybind(null));
    verify(!KeybindLogic.isValidKeybind("Super\nSpace"));
    verify(!KeybindLogic.isValidKeybind("x".repeat(65)));
  }

  function test_to_umbriel_chord() {
    compare(KeybindLogic.toUmbrielChord("Super+Space"), "Mod+Space");
    compare(KeybindLogic.toUmbrielChord("super+shift+w"), "Mod+shift+w");
    compare(KeybindLogic.toUmbrielChord("Super+\\"), "Mod+backslash");
    compare(KeybindLogic.toUmbrielChord("Super+Backslash"), "Mod+backslash");
    compare(KeybindLogic.toUmbrielChord("Mod+D"), "Mod+D");
    compare(KeybindLogic.toUmbrielChord("Ctrl+Alt+T"), "Ctrl+Alt+T");
    compare(KeybindLogic.toUmbrielChord(""), "");
  }

  function test_canonical_chord() {
    compare(KeybindLogic.canonicalChord("Super+Space"), "MOD+SPACE");
    compare(KeybindLogic.canonicalChord("Mod+T"), "MOD+T");
    compare(KeybindLogic.canonicalChord("SUPER+Space"), "MOD+SPACE");
    compare(KeybindLogic.canonicalChord("shift+super+q"), "SHIFT+MOD+Q");
    compare(KeybindLogic.canonicalChord("Super+backslash"), "MOD+BACKSLASH");
    compare(KeybindLogic.canonicalChord(""), "");
  }

  function test_find_keybind_conflict_in_list() {
    const list = [
      { chord: "Mod+D", action: "spawn $HOME/.local/bin/noir-launcher-toggle" },
      { chord: "SUPER+T", action: "exec foot" }
    ];

    const hitObj = KeybindLogic.findKeybindConflictInList(list, "Super+D", ["spawn qs -c noir-shell ipc call sidebar toggle"]);
    verify(hitObj !== null);
    compare(hitObj.chord, "Mod+D");
    compare(hitObj.action, "spawn $HOME/.local/bin/noir-launcher-toggle");

    // Hyprland-style chords canonicalize to the same form.
    const hitHypr = KeybindLogic.findKeybindConflictInList(list, "Super+T", []);
    verify(hitHypr !== null);
    compare(hitHypr.chord, "SUPER+T");

    // Own action is not treated as a conflict.
    const own = KeybindLogic.findKeybindConflictInList(list, "Super+D", ["spawn $HOME/.local/bin/noir-launcher-toggle"]);
    compare(own, null);

    // Unbound chord has no conflict.
    const free = KeybindLogic.findKeybindConflictInList(list, "Super+Alt+Z", []);
    compare(free, null);

    // Bad input safely returns null.
    compare(KeybindLogic.findKeybindConflictInList("not json", "Super+D", []), null);
    compare(KeybindLogic.findKeybindConflictInList([], "", []), null);
    compare(KeybindLogic.findKeybindConflictInList(null, "Super+D", []), null);
  }
}
