pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/displays.js" as DisplaysLogic

// Owns the single `umbriel subscribe outputs` process and the editable
// draft for the floating display-arrangement editor. Applies live positions
// in one `wlr-randr` transaction with a 15-second keep-or-revert window.
Singleton {
  id: root

  property var outputs: []
  property var draft: []
  property bool editorOpen: false
  property string editorOutputName: ""
  property string selectedName: ""
  property bool available: false
  property bool snapshotSinceStart: false
  property bool snapshotTimedOut: false
  property bool wlrRandrChecked: false
  property bool wlrRandrAvailable: false
  property string draftNotice: ""
  property int focusRequestNonce: 0

  property bool confirming: false
  property int confirmLeft: 0
  property bool applying: false
  property bool waitingReadback: false
  property var previousPositions: ({})
  property var previewSnapshot: []
  property var expectedTargets: null
  property var everAbsentNames: ({})
  property string applyError: ""
  property bool pendingDryRun: false
  property var pendingArgs: []
  property bool pendingIsRevert: false

  readonly property var validation: DisplaysLogic.validate(root.draft)
  readonly property bool busy: root.applying || root.waitingReadback
  readonly property bool canApply: !root.busy && !root.confirming
    && root.wlrRandrAvailable && root.draft.length >= 2 && root.validation.ok

  function start(): void {
    if (!proc.running) {
      root.snapshotSinceStart = false;
      proc.running = true;
    }
    checkWlrRandr();
  }

  function checkWlrRandr(): void {
    if (depProc.running) {
      return;
    }
    depProc.running = true;
  }

  function retrySnapshot(): void {
    root.snapshotTimedOut = false;
    root.applyError = "";
    if (!proc.running) {
      proc.running = true;
    }
    snapshotTimer.restart();
    checkWlrRandr();
  }

  function handleLine(line: string): void {
    const parsed = DisplaysLogic.parseOutputs(line);
    if (parsed.length === 0) {
      return;
    }
    const hadOutputs = root.outputs.length > 0;
    const changed = !hadOutputs || !DisplaysLogic.snapshotsEquivalent(root.outputs, parsed);
    root.available = true;
    root.snapshotSinceStart = true;
    root.snapshotTimedOut = false;
    snapshotTimer.stop();
    root.outputs = parsed;

    if (root.confirming || root.waitingReadback) {
      trackAbsentNames(parsed);
    }

    if (root.waitingReadback && matchesExpectedTargets(parsed)) {
      finishReadback();
      return;
    }

    if (root.editorOpen && changed && !root.busy) {
      root.draft = DisplaysLogic.buildDraft(root.outputs);
      if (!root.hasEntry(root.selectedName)) {
        root.selectedName = root.draft.length > 0 ? root.draft[0].name : "";
      }
      if (hadOutputs && !root.confirming) {
        root.draftNotice = qsTr("Display configuration changed. Draft reset to live layout.");
      }
    }
  }

  function trackAbsentNames(parsed: var): void {
    const present = {};
    for (let i = 0; i < parsed.length; i++) {
      present[parsed[i].name] = true;
    }
    const nextAbsent = Object.assign({}, root.everAbsentNames);
    for (let j = 0; j < root.previewSnapshot.length; j++) {
      const name = root.previewSnapshot[j].name;
      if (!present[name]) {
        nextAbsent[name] = true;
      }
    }
    root.everAbsentNames = nextAbsent;
  }

  function matchesExpectedTargets(parsed: var): bool {
    if (!root.expectedTargets) {
      return true;
    }
    const map = {};
    for (let i = 0; i < parsed.length; i++) {
      map[parsed[i].name] = parsed[i];
    }
    const keys = Object.keys(root.expectedTargets);
    for (let k = 0; k < keys.length; k++) {
      const name = keys[k];
      const live = map[name];
      const exp = root.expectedTargets[name];
      if (!live || live.x !== exp.x || live.y !== exp.y) {
        return false;
      }
    }
    return true;
  }

  function hasEntry(name: string): bool {
    for (let i = 0; i < root.draft.length; i++) {
      if (root.draft[i].name === name) {
        return true;
      }
    }
    return false;
  }

  function select(name: string): void {
    if (typeof name === "string" && name !== "" && root.hasEntry(name)) {
      root.selectedName = name;
    }
  }

  function moveSelected(dx: real, dy: real): void {
    if (root.selectedName === "" || root.confirming || root.busy) {
      return;
    }
    root.draftNotice = "";
    root.draft = DisplaysLogic.moveEntry(root.draft, root.selectedName, dx, dy);
  }

  function dropDraftPos(name: string, x: real, y: real, scale: real): void {
    if (root.confirming || root.busy) {
      return;
    }
    root.draftNotice = "";
    root.draft = DisplaysLogic.dropEntryPos(root.draft, name, x, y, scale);
  }

  function applyLayout(): void {
    if (!root.canApply) {
      return;
    }
    const liveDraft = DisplaysLogic.buildDraft(root.outputs);
    const changed = DisplaysLogic.changedEntries(root.draft, liveDraft);
    if (changed.length === 0) {
      root.applyError = qsTr("No display position changed.");
      return;
    }
    for (let i = 0; i < changed.length; i++) {
      if (changed[i].powered === false) {
        root.applyError = qsTr("Display %1 is powered off. Power it on before applying.").arg(changed[i].name);
        return;
      }
    }
    const dryArgs = DisplaysLogic.wlrRandrArgs(changed, true);
    const liveArgs = DisplaysLogic.wlrRandrArgs(changed, false);
    if (dryArgs.length === 0 || liveArgs.length === 0) {
      root.applyError = qsTr("Invalid display connector name.");
      return;
    }
    root.previousPositions = DisplaysLogic.snapshotPositions(liveDraft);
    root.previewSnapshot = DisplaysLogic.buildDraft(root.draft);
    root.everAbsentNames = ({});
    root.expectedTargets = DisplaysLogic.snapshotPositions(changed);
    root.applyError = "";
    root.draftNotice = "";
    root.pendingDryRun = true;
    root.pendingArgs = liveArgs;
    root.pendingIsRevert = false;
    runWlrRandr(dryArgs);
  }

  function keepLayout(): void {
    root.confirming = false;
    root.expectedTargets = null;
    root.editorOpen = false;
  }

  function revertLayout(): void {
    if (root.busy || !root.confirming) {
      return;
    }
    const rb = DisplaysLogic.computeRollback(
      root.previewSnapshot, root.outputs, root.previousPositions, root.everAbsentNames);
    if (!rb.ok) {
      root.confirming = false;
      root.applyError = qsTr("Skipped rollback: restoring prior positions would create an invalid layout (%1).").arg(rb.reason);
      root.draft = DisplaysLogic.buildDraft(root.outputs);
      return;
    }
    if (rb.entriesToRevert.length === 0) {
      root.confirming = false;
      root.draft = DisplaysLogic.buildDraft(root.outputs);
      if (rb.skippedNames.length > 0) {
        root.applyError = qsTr("Skipped restoring %1 because it was unplugged or moved externally.").arg(rb.skippedNames.join(", "));
      }
      return;
    }
    const liveArgs = DisplaysLogic.wlrRandrArgs(rb.entriesToRevert, false);
    if (liveArgs.length === 0) {
      root.confirming = false;
      root.applyError = qsTr("Invalid rollback connector name.");
      return;
    }
    root.expectedTargets = DisplaysLogic.snapshotPositions(rb.entriesToRevert);
    root.applyError = rb.skippedNames.length > 0
      ? qsTr("Skipped restoring %1 (changed externally).").arg(rb.skippedNames.join(", "))
      : "";
    root.pendingDryRun = false;
    root.pendingArgs = liveArgs;
    root.pendingIsRevert = true;
    runWlrRandr(liveArgs);
  }

  function runWlrRandr(args: var): void {
    root.applying = true;
    txProc.command = args;
    txProc.running = true;
    txTimer.restart();
  }

  function finishReadback(): void {
    readbackTimer.stop();
    root.waitingReadback = false;
    root.expectedTargets = null;
    if (root.pendingIsRevert) {
      root.pendingIsRevert = false;
      root.confirming = false;
      root.draft = DisplaysLogic.buildDraft(root.outputs);
    } else {
      root.confirmLeft = DisplaysLogic.CONFIRM_SECONDS;
      root.confirming = true;
    }
  }

  function resetDraft(): void {
    if (root.confirming || root.busy) {
      return;
    }
    root.draft = DisplaysLogic.buildDraft(root.outputs);
    if (!root.hasEntry(root.selectedName)) {
      root.selectedName = root.draft.length > 0 ? root.draft[0].name : "";
    }
    root.applyError = "";
    root.draftNotice = "";
  }

  function openEditor(outputName: string): void {
    root.start();
    if (root.editorOpen) {
      if (typeof outputName === "string" && outputName !== "") {
        root.editorOutputName = outputName;
      }
      root.focusRequestNonce = root.focusRequestNonce + 1;
      return;
    }
    root.editorOutputName = typeof outputName === "string" ? outputName : "";
    root.draft = DisplaysLogic.buildDraft(root.outputs);
    root.selectedName = root.draft.length > 0 ? root.draft[0].name : "";
    root.applyError = "";
    root.draftNotice = "";
    root.confirming = false;
    root.snapshotTimedOut = false;
    root.editorOpen = true;
    if (root.outputs.length === 0) {
      snapshotTimer.restart();
    }
  }

  function closeEditor(): void {
    if (root.busy) {
      return;
    }
    if (root.confirming) {
      root.revertLayout();
      return;
    }
    snapshotTimer.stop();
    root.editorOpen = false;
  }

  function editorScreen(): var {
    const screens = Quickshell.screens;
    if (screens.length === 0) {
      return null;
    }
    for (let i = 0; i < screens.length; i++) {
      if (screens[i].name === root.editorOutputName) {
        return screens[i];
      }
    }
    for (let j = 0; j < root.outputs.length; j++) {
      if (root.outputs[j].focused) {
        for (let k = 0; k < screens.length; k++) {
          if (screens[k].name === root.outputs[j].name) {
            return screens[k];
          }
        }
      }
    }
    return screens[0];
  }

  function liveOutputForScreen(name: string): var {
    for (let i = 0; i < root.outputs.length; i++) {
      if (root.outputs[i].name === name) {
        return root.outputs[i];
      }
    }
    return null;
  }

  IpcHandler {
    target: "displays"

    function open(): void {
      root.openEditor("");
    }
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

  Process {
    id: depProc

    running: false
    command: ["wlr-randr", "--version"]

    onExited: exitCode => {
      root.wlrRandrChecked = true;
      root.wlrRandrAvailable = exitCode === 0;
    }
  }

  Process {
    id: txProc

    running: false

    stdout: StdioCollector {}
    stderr: StdioCollector { id: txStderr }

    onExited: exitCode => {
      txTimer.stop();
      root.applying = false;
      if (exitCode !== 0) {
        const err = (txStderr.text || "").trim();
        root.applyError = err !== "" ? err : qsTr("wlr-randr rejected the layout change.");
        root.pendingDryRun = false;
        root.waitingReadback = false;
        root.confirming = false;
        root.draft = DisplaysLogic.buildDraft(root.outputs);
        return;
      }
      if (root.pendingDryRun) {
        root.pendingDryRun = false;
        runWlrRandr(root.pendingArgs);
        return;
      }
      root.waitingReadback = true;
      readbackTimer.restart();
      if (matchesExpectedTargets(root.outputs)) {
        finishReadback();
      }
    }
  }

  Timer {
    id: txTimer

    interval: 5000
    repeat: false
    onTriggered: {
      if (txProc.running) {
        txProc.running = false;
      }
      root.applying = false;
      root.pendingDryRun = false;
      root.waitingReadback = false;
      root.applyError = qsTr("Display transaction timed out after 5 seconds.");
      root.draft = DisplaysLogic.buildDraft(root.outputs);
    }
  }

  Timer {
    id: readbackTimer

    interval: 3000
    repeat: false
    onTriggered: {
      if (!root.waitingReadback) {
        return;
      }
      root.waitingReadback = false;
      root.expectedTargets = null;
      root.applyError = qsTr("Timed out waiting for Umbriel to confirm the new positions.");
      root.draft = DisplaysLogic.buildDraft(root.outputs);
    }
  }

  Timer {
    id: snapshotTimer

    interval: 5000
    repeat: false
    onTriggered: {
      if (root.editorOpen && root.outputs.length === 0) {
        root.snapshotTimedOut = true;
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
}
