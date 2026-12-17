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

  property bool confirming: false
  property int confirmLeft: 0
  property bool applying: false
  property var previousPositions: ({})
  property string applyError: ""
  property var applyQueue: []
  property bool applyIsRevert: false
  property bool pendingSync: false

  function handleLine(line: string): void {
    const parsed = DisplaysLogic.parseOutputs(line);
    if (parsed.length === 0) {
      return;
    }
    root.available = true;
    root.snapshotSinceStart = true;
    root.outputs = parsed;
    if (root.editorOpen) {
      if (root.pendingSync) {
        root.pendingSync = false;
        root.draft = DisplaysLogic.buildDraft(root.outputs);
        if (!root.hasEntry(root.selectedName)) {
          root.selectedName = root.draft.length > 0 ? root.draft[0].name : "";
        }
      } else {
        refreshDraft();
      }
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
    if (root.selectedName === "" || root.confirming) {
      return;
    }
    root.draft = DisplaysLogic.moveEntry(root.draft, root.selectedName, dx, dy);
  }

  function setDraftPos(name: string, x: real, y: real): void {
    if (root.confirming) {
      return;
    }
    root.draft = DisplaysLogic.setEntryPos(root.draft, name, x, y);
  }

  readonly property bool canApply: !root.applying && !root.confirming
    && root.draft.length > 0 && root.validation.ok

  // Applies every drafted position with `umbriel config set`, then waits
  // CONFIRM_SECONDS for an explicit keep before reverting.
  function applyLayout(): void {
    if (!root.canApply) {
      return;
    }
    const commands = DisplaysLogic.applyCommands(root.draft);
    if (commands.length === 0) {
      root.applyError = qsTr("No display position to apply.");
      return;
    }
    root.previousPositions = DisplaysLogic.snapshotPositions(
      DisplaysLogic.buildDraft(root.outputs));
    root.applyError = "";
    root.applyQueue = commands;
    root.applyIsRevert = false;
    root.applying = true;
    root.pendingSync = true;
    runNextApply();
  }

  function keepLayout(): void {
    root.confirming = false;
  }

  // Restores the positions from before the apply and shows them again.
  function revertLayout(): void {
    if (root.applying || !root.confirming) {
      return;
    }
    const restored = DisplaysLogic.restorePositions(root.draft, root.previousPositions);
    const commands = DisplaysLogic.applyCommands(restored);
    root.draft = restored;
    if (commands.length === 0) {
      root.confirming = false;
      return;
    }
    root.applyError = "";
    root.applyQueue = commands;
    root.applyIsRevert = true;
    root.applying = true;
    root.pendingSync = true;
    runNextApply();
  }

  function runNextApply(): void {
    if (root.applyQueue.length === 0) {
      root.applying = false;
      if (root.applyIsRevert) {
        root.applyIsRevert = false;
        root.confirming = false;
      } else {
        root.confirmLeft = DisplaysLogic.CONFIRM_SECONDS;
        root.confirming = true;
      }
      return;
    }
    const next = root.applyQueue[0];
    root.applyQueue = root.applyQueue.slice(1);
    const child = applyComponent.createObject(root, { command: next });
    child.done = code => root.handleApplyExit(code);
    child.running = true;
  }

  function handleApplyExit(code: int): void {
    if (code !== 0) {
      console.warn("noir-shell: display position apply failed");
      root.applyQueue = [];
      root.applying = false;
      root.confirming = false;
      root.applyIsRevert = false;
      root.applyError = qsTr("Umbriel rejected the new layout.");
      return;
    }
    runNextApply();
  }

  // Drops every edit and shows the live positions again.
  function resetDraft(): void {
    if (root.confirming || root.applying) {
      return;
    }
    root.draft = DisplaysLogic.buildDraft(root.outputs);
    if (!root.hasEntry(root.selectedName)) {
      root.selectedName = root.draft.length > 0 ? root.draft[0].name : "";
    }
    root.applyError = "";
  }

  function openEditor(outputName: string): void {
    root.editorOutputName = typeof outputName === "string" ? outputName : "";
    root.start();
    root.draft = DisplaysLogic.buildDraft(root.outputs);
    root.selectedName = root.draft.length > 0 ? root.draft[0].name : "";
    root.pendingSync = false;
    root.applyError = "";
    root.confirming = false;
    root.editorOpen = true;
  }

  // Closing during the preview reverts: an unconfirmed layout never stays.
  function closeEditor(): void {
    if (root.confirming) {
      root.revertLayout();
    }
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

  Timer {
    id: confirmTimer

    interval: 1000
    repeat: true
    running: root.confirming
    onTriggered: {
      if (root.confirmLeft <= 1) {
        root.revertLayout();
      } else {
        root.confirmLeft = root.confirmLeft - 1;
      }
    }
  }

  Component {
    id: applyComponent

    Process {
      property var done: null

      stdout: StdioCollector {
      }

      onExited: exitCode => {
        const callback = done;
        done = null;
        if (callback) {
          callback(exitCode);
        }
        destroy();
      }
    }
  }
}
