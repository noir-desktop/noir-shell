pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/displays.js" as DisplaysLogic

// Owns the single `umbriel subscribe outputs` process and the editable
// draft for the floating display-arrangement editor. The stream prints a
// full snapshot per line, so every line replaces the whole output list.
// While the editor is open, a new snapshot refreshes the draft, keeping
// positions the user already edited for outputs that are still present.
Singleton {
  id: root

  property var outputs: []
  property var draft: []
  property bool editorOpen: false
  property string editorOutputName: ""
  property string selectedName: ""
  property bool available: false
  property bool snapshotSinceStart: false

  function start(): void {
    if (proc.running) {
      return;
    }
    console.log("noir-shell: displays start");
    root.snapshotSinceStart = false;
    proc.running = true;
  }

  function handleLine(line: string): void {
    const parsed = DisplaysLogic.parseOutputs(line);
    if (parsed.length === 0) {
      return;
    }
    root.available = true;
    root.snapshotSinceStart = true;
    root.outputs = parsed;
    if (root.editorOpen) {
      refreshDraft();
    }
  }

  function hasEntry(name: string): bool {
    for (let i = 0; i < root.draft.length; i++) {
      if (root.draft[i].name === name) {
        return true;
      }
    }
    return false;
  }

  // Merges live outputs into the draft: edited positions survive for
  // outputs that are still present, newcomers adopt live positions.
  function refreshDraft(): void {
    const positions = {};
    for (let i = 0; i < root.draft.length; i++) {
      const entry = root.draft[i];
      positions[entry.name] = { x: entry.x, y: entry.y };
    }
    const next = DisplaysLogic.buildDraft(root.outputs);
    for (let i = 0; i < next.length; i++) {
      const kept = positions[next[i].name];
      if (kept) {
        next[i].x = kept.x;
        next[i].y = kept.y;
      }
    }
    root.draft = next;
    if (!root.hasEntry(root.selectedName)) {
      root.selectedName = next.length > 0 ? next[0].name : "";
    }
  }

  readonly property var validation: DisplaysLogic.validate(root.draft)

  function select(name: string): void {
    if (typeof name === "string" && name !== "" && root.hasEntry(name)) {
      root.selectedName = name;
    }
  }

  function moveSelected(dx: real, dy: real): void {
    if (root.selectedName === "") {
      return;
    }
    root.draft = DisplaysLogic.moveEntry(root.draft, root.selectedName, dx, dy);
  }

  function setDraftPos(name: string, x: real, y: real): void {
    root.draft = DisplaysLogic.setEntryPos(root.draft, name, x, y);
  }

  function openEditor(outputName: string): void {
    root.editorOutputName = typeof outputName === "string" ? outputName : "";
    root.start();
    root.draft = DisplaysLogic.buildDraft(root.outputs);
    root.selectedName = root.draft.length > 0 ? root.draft[0].name : "";
    root.editorOpen = true;
  }

  function closeEditor(): void {
    root.editorOpen = false;
  }

  function editorScreen(): var {
    const screens = Quickshell.screens;
    for (let i = 0; i < screens.length; i++) {
      if (screens[i].name === root.editorOutputName) {
        return screens[i];
      }
    }
    return screens.length > 0 ? screens[0] : null;
  }

  Process {
    id: proc

    running: false
    command: ["umbriel", "subscribe", "outputs"]

    stdout: SplitParser {
      onRead: line => root.handleLine(line)
    }

    onRunningChanged: {
      if (!running) {
        root.available = false;
        if (root.snapshotSinceStart) {
          root.snapshotSinceStart = false;
          console.warn("noir-shell: outputs stream ended umbriel");
        }
      }
    }
  }

  Timer {
    id: retryTimer

    interval: 5000
    repeat: true
    running: !proc.running
    onTriggered: proc.running = true
  }
}
