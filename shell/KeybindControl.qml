import QtQuick
import Quickshell.Io
import "lib/keybind.js" as KeybindLogic
import "ui" as Ui

// Reusable keybind editor: lets the user type a shortcut string directly
// or click Record to capture the next key + modifiers chord with exclusive
// keyboard grab, checking Umbriel's active keybinds for conflicts.
Column {
  id: root

  property string value: ""
  property var ownActions: []
  property bool recording: false
  property var conflict: null
  property string pendingChord: ""
  property string umbrielKeybindsJson: ""
  property bool shortcutsInhibited: false

  signal committed(string newValue)

  spacing: 6

  function refreshKeybinds(): void {
    if (!keybindsProbe.running) {
      keybindsProbe.running = true;
    }
  }

  function tryCommit(chord: string): void {
    if (chord === "") {
      root.conflict = null;
      root.pendingChord = "";
      input.text = "";
      root.committed("");
      return;
    }
    const hit = KeybindLogic.findKeybindConflict(root.umbrielKeybindsJson, chord, root.ownActions);
    if (hit !== null) {
      root.conflict = hit;
      root.pendingChord = chord;
      return;
    }
    root.conflict = null;
    root.pendingChord = "";
    input.text = chord;
    root.committed(chord);
  }

  Component.onCompleted: refreshKeybinds()

  Component.onDestruction: {
    if (root.recording) {
      SettingsPages.keybindRecording = false;
    }
    if (root.shortcutsInhibited) {
      root.shortcutsInhibited = false;
      inhibitToggle.running = true;
    }
    const trimmed = input.text.trim();
    if (trimmed !== root.value && KeybindLogic.isValidKeybind(trimmed) && root.conflict === null) {
      root.tryCommit(trimmed);
    }
  }

  onRecordingChanged: {
    SettingsPages.keybindRecording = root.recording;
    if (root.recording) {
      root.conflict = null;
      root.pendingChord = "";
      root.refreshKeybinds();
      Qt.callLater(() => captureScope.forceActiveFocus(Qt.OtherFocusReason));
      if (!root.shortcutsInhibited) {
        root.shortcutsInhibited = true;
        inhibitToggle.running = true;
      }
    } else if (root.shortcutsInhibited) {
      root.shortcutsInhibited = false;
      inhibitToggle.running = true;
    }
  }

  onValueChanged: {
    if (!input.activeFocus) {
      input.text = root.value;
    }
  }

  Process {
    id: keybindsProbe

    command: ["umbriel", "config", "get", "keybinds"]
    stdout: StdioCollector {
      onStreamFinished: root.umbrielKeybindsJson = text
    }
  }

  Process {
    id: inhibitToggle

    command: ["umbriel", "msg", "shortcuts-inhibit-toggle"]
  }

  Item {
    id: captureScope

    width: 1
    height: 1
    focus: root.recording

    Keys.onPressed: event => {
      if (!root.recording) {
        return;
      }
      event.accepted = true;
      if (event.key === Qt.Key_Escape && event.modifiers === Qt.NoModifier) {
        root.recording = false;
        return;
      }
      const chord = KeybindLogic.formatKeyChord(event.key, event.modifiers);
      if (chord !== "") {
        root.recording = false;
        root.tryCommit(chord);
      }
    }
  }

  Row {
    spacing: 6

    Ui.TextField {
      id: input

      anchors.verticalCenter: parent.verticalCenter
      width: 168
      height: 28
      font.family: "JetBrains Mono"
      font.pixelSize: 12
      placeholderText: root.recording ? qsTr("Press keys...") : qsTr("e.g. Super+Space")
      text: root.value
      enabled: !root.recording
      selectByMouse: true
      Accessible.name: qsTr("Keybind")

      onEditingFinished: {
        const trimmed = text.trim();
        if (trimmed !== root.value && KeybindLogic.isValidKeybind(trimmed)) {
          root.tryCommit(trimmed);
        } else {
          text = root.value;
        }
      }

    }

    Ui.Button {
      anchors.verticalCenter: parent.verticalCenter
      focusPolicy: root.recording ? Qt.NoFocus : Qt.StrongFocus
      label: root.recording ? qsTr("Cancel") : qsTr("Record")
      variant: (root.recording) ? "selected" : "default"
      accessibleName: root.recording ? qsTr("Cancel recording keybind") : qsTr("Record keybind")
      onClicked: root.recording = !root.recording
    }

    Ui.Button {
      visible: !root.recording && root.value !== ""
      anchors.verticalCenter: parent.verticalCenter
      label: qsTr("Clear")
      accessibleName: qsTr("Clear keybind")
      onClicked: root.tryCommit("")
    }
  }

  Row {
    visible: root.conflict !== null
    spacing: 8

    Text {
      anchors.verticalCenter: parent.verticalCenter
      width: 240
      wrapMode: Text.WordWrap
      color: Theme.warning
      font.family: "Inter"
      font.pixelSize: 12
      text: root.conflict
        ? qsTr("%1 is bound to: %2").arg(root.conflict.chord).arg(root.conflict.action)
        : ""
    }

    Ui.Button {
      anchors.verticalCenter: parent.verticalCenter
      variant: "primary"
      label: qsTr("Overwrite")
      accessibleName: qsTr("Overwrite existing keybind")
      onClicked: {
        const chord = root.pendingChord;
        root.conflict = null;
        root.pendingChord = "";
        input.text = chord;
        Config.removeUmbrielKeybind(chord);
        root.committed(chord);
        root.refreshKeybinds();
      }
    }

    Ui.Button {
      anchors.verticalCenter: parent.verticalCenter
      label: qsTr("Cancel")
      accessibleName: qsTr("Cancel keybind overwrite")
      onClicked: {
        root.conflict = null;
        root.pendingChord = "";
        input.text = root.value;
      }
    }
  }

  Row {
    visible: !Config.umbrielKeybindsIncluded
    spacing: 8

    Text {
      anchors.verticalCenter: parent.verticalCenter
      width: 240
      wrapMode: Text.WordWrap
      color: Theme.warning
      font.family: "Inter"
      font.pixelSize: 12
      text: qsTr("keybinds.toml is not included in Umbriel config")
    }

    Ui.Button {
      anchors.verticalCenter: parent.verticalCenter
      variant: "primary"
      label: qsTr("Enable in Umbriel")
      accessibleName: qsTr("Include keybinds.toml in Umbriel config")
      onClicked: Config.enableUmbrielKeybindsInclude()
    }
  }
}
