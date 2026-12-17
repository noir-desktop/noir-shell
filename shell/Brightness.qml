pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/brightness.js" as BrightnessLogic

// Owns backlight reads through sysfs, writes through logind busctl,
// external displays through ddcutil, and the night light wlsunset process.
Singleton {
  id: root

  property int openPanels: 0
  property string backlightDevice: ""
  property bool lookupPending: false
  property bool lookupDone: false
  property bool ddcPending: false
  property bool ddcDone: false
  property var ddcDisplays: []
  property var displays: []
  property var stateByName: ({})
  property string draggingName: ""
  property var warned: ({})
  property var loggedDisplays: ({})
  property var writeState: ({})
  property var inFlightJob: ({})
  property var debouncedJob: ({})
  property bool nightLightOn: false
  property bool nightLightFailed: false
  property bool nightStopping: false
  property string backlightError: ""
  property bool ddcMissing: false

  readonly property string headerPercent: {
    const list = [];
    for (let i = 0; i < displays.length; i++) {
      list.push({percent: stateFor(displays[i].name).percent});
    }
    return BrightnessLogic.headerPercent(list);
  }

  function stateFor(name: string): var {
    const entry = stateByName[name];
    return entry ? entry : {percent: null, error: "", loading: false, max: 100};
  }

  function setDragging(name: string, active: bool): void {
    if (active) {
      draggingName = name;
    } else if (draggingName === name) {
      draggingName = "";
    }
  }

  function cloneStates(): var {
    const copy = {};
    for (const key in stateByName) {
      copy[key] = stateByName[key];
    }
    return copy;
  }

  function currentOutputNames(): var {
    const selected = Quickshell.screens;
    const names = [];
    for (let i = 0; i < selected.length; i++) {
      names.push(selected[i].name);
    }
    return names;
  }

  function track(open: bool): void {
    if (open) {
      openPanels++;
      if (openPanels === 1) {
        refreshTimer.start();
      }
      refreshOutputs();
    } else if (openPanels > 0) {
      openPanels--;
      if (openPanels === 0) {
        refreshTimer.stop();
      }
    }
  }

  function warnOnce(source: string): void {
    if (warned[source]) {
      return;
    }
    var next = {};
    for (var key in warned) {
      next[key] = warned[key];
    }
    next[source] = true;
    warned = next;
    console.warn("noir-shell: brightness " + source);
  }

  function refreshOutputs(): void {
    if (!lookupDone && !lookupPending) {
      lookupBacklight();
    }
    if (!ddcDone && !ddcPending) {
      runDetect();
    }
    rebuildDisplays();
    if (lookupDone) {
      readBacklight();
    }
    if (ddcDone) {
      readMissingDdc();
    }
  }

  function rebuildDisplays(): void {
    const names = currentOutputNames();
    if (names.length === 0) {
      warnOnce("no-outputs");
    }
    const rows = BrightnessLogic.buildDisplays(names, backlightDevice !== "" ? backlightDevice : null, ddcDone ? ddcDisplays : null);
    const nextStates = cloneStates();
    for (let i = 0; i < rows.length; i++) {
      const r = rows[i];
      const prev = stateFor(r.name);
      const isLoading = r.kind === "pending" || (r.kind === "ddc" && prev.percent === null && prev.error === "");
      nextStates[r.name] = {
        percent: prev.percent,
        error: prev.error,
        loading: isLoading,
        max: prev.max
      };
    }
    stateByName = nextStates;

    let changed = rows.length !== displays.length;
    if (!changed) {
      for (let i = 0; i < rows.length; i++) {
        if (rows[i].name !== displays[i].name || rows[i].kind !== displays[i].kind || rows[i].device !== displays[i].device || rows[i].bus !== displays[i].bus) {
          changed = true;
          break;
        }
      }
    }
    if (changed) {
      displays = rows;
    }
    for (let j = 0; j < rows.length; j++) {
      maybeLogDisplay(rows[j]);
    }
  }

  function findDisplay(name: string): var {
    for (let i = 0; i < displays.length; i++) {
      if (displays[i].name === name) {
        return displays[i];
      }
    }
    return null;
  }

  function maybeLogDisplay(row: var): void {
    if (loggedDisplays[row.name]) {
      return;
    }
    if (row.kind === "pending") {
      return;
    }
    if (row.kind === "ddc" && !ddcDone) {
      return;
    }
    var next = {};
    for (var key in loggedDisplays) {
      next[key] = loggedDisplays[key];
    }
    next[row.name] = true;
    loggedDisplays = next;
    console.log("noir-shell: brightness display " + row.name + " kind=" + row.kind);
  }

  function lookupBacklight(): void {
    lookupPending = true;
    lookupProcess.running = true;
  }

  function runDetect(): void {
    ddcPending = true;
    rebuildDisplays();
    detectProcess.running = true;
  }

  function readBacklight(): void {
    if (backlightDevice === "") {
      return;
    }
    brightnessView.reload();
    maxView.reload();
  }

  function readMissingDdc(): void {
    for (let i = 0; i < displays.length; i++) {
      const st = stateFor(displays[i].name);
      if (displays[i].kind === "ddc" && st.percent === null && !st.error) {
        runDdcGet(displays[i]);
      }
    }
  }

  function setPercent(name: string, percent: int): void {
    updatePercent(name, percent, "");
    const row = findDisplay(name);
    if (!row) {
      return;
    }
    console.log("noir-shell: brightness set " + name + " " + percent);
    if (row.kind === "backlight") {
      scheduleWrite("backlight", {name: name, percent: percent}, backlightDebounce);
    } else if (row.kind === "ddc") {
      scheduleWrite("ddc-" + row.bus, {name: row.name, percent: percent, bus: row.bus}, ddcDebounce);
    }
  }

  function scheduleWrite(key: string, job: var, timer: var): void {
    debouncedJob[key] = job;
    timer.pendingKey = key;
    timer.restart();
  }

  function queueWrite(key: string, job: var): void {
    const current = writeState[key] || {running: false, pending: null};
    const planned = BrightnessLogic.planWrite(current, job);
    writeState[key] = planned.state;
    if (planned.start !== null) {
      startWrite(key, planned.start);
    }
  }

  function startWrite(key: string, job: var): void {
    inFlightJob[key] = job;
    if (key === "backlight") {
      runBacklightWrite(job);
    } else {
      runDdcSet(job);
    }
  }

  function finishWrite(key: string): void {
    delete inFlightJob[key];
    const current = writeState[key] || {running: false, pending: null};
    const done = BrightnessLogic.finishWrite(current);
    writeState[key] = done.state;
    if (done.start !== null) {
      startWrite(key, done.start);
    }
    if (keyBatch && !keyBatch.settled && key === keyWriteKey()) {
      keyIdleTimer.restart();
    }
  }

  function updatePercent(name: string, percent: var, error: string): void {
    const next = cloneStates();
    const prev = stateFor(name);
    next[name] = {
      percent: percent,
      error: error,
      loading: false,
      max: prev.max
    };
    stateByName = next;
  }

  function updateDdcValue(name: string, percent: var, max: int): void {
    const next = cloneStates();
    next[name] = {
      percent: percent,
      error: "",
      loading: false,
      max: max
    };
    stateByName = next;
  }

  function runBacklightWrite(job: var): void {
    const max = parseInt(maxView.text().trim(), 10);
    const raw = BrightnessLogic.rawFromPercent(job.percent, isFinite(max) ? max : 0);
    if (raw === null) {
      finishWrite("backlight");
      return;
    }
    const cmd = BrightnessLogic.backlightWriteCommand(backlightDevice, raw);
    if (cmd === null) {
      updatePercent(job.name, job.percent, "Could not set brightness");
      finishWrite("backlight");
      return;
    }
    writeProcess.command = ["setsid"].concat(cmd);
    writeProcess.running = true;
  }

  function runDdcGet(row: var): void {
    const cmd = BrightnessLogic.ddcGetCommand(row.bus);
    if (cmd === null) {
      return;
    }
    const child = ddcGetComponent.createObject(root, {command: ["setsid"].concat(cmd), target: row.name, bus: row.bus});
    child.running = true;
  }

  function runDdcSet(job: var): void {
    const st = stateFor(job.name);
    const maxGuess = st.max ? st.max : 100;
    const raw = Math.round(job.percent * maxGuess / 100);
    const cmd = BrightnessLogic.ddcSetCommand(job.bus, raw);
    if (cmd === null) {
      finishWrite("ddc-" + job.bus);
      return;
    }
    const child = ddcSetComponent.createObject(root, {command: ["setsid"].concat(cmd), target: job.name, bus: job.bus, key: "ddc-" + job.bus});
    child.running = true;
  }

  function retryDisplay(name: string): void {
    const row = findDisplay(name);
    if (!row) {
      return;
    }
    updatePercent(name, stateFor(name).percent, "");
    if (row.kind === "ddc") {
      runDdcGet(row);
    } else {
      readBacklight();
    }
  }

  function refreshAll(): void {
    console.log("noir-shell: brightness refresh");
    lookupDone = false;
    ddcDone = false;
    ddcDisplays = [];
    lookupPending = false;
    ddcPending = false;
    refreshOutputs();
  }

  // Hardware key batches. One batch accumulates the signed step count of
  // a quick series of key presses and writes the latest requested level
  // to a single display. A fresh batch re-resolves the target and level
  // after the last write settles and the keys stay idle for one second.
  property int keyGeneration: 0
  property var keyBatch: null

  function keyWriteKey(): string {
    if (!keyBatch || keyBatch.targetKind !== "ddc") {
      return "backlight";
    }
    return "ddc-" + keyBatch.bus;
  }

  function keyTopologyChanged(): bool {
    if (!keyBatch || !Array.isArray(keyBatch.outputs)) {
      return true;
    }
    const current = currentOutputNames().slice().sort();
    const pinned = keyBatch.outputs.slice().sort();
    if (current.length !== pinned.length) {
      return true;
    }
    for (let i = 0; i < current.length; i++) {
      if (current[i] !== pinned[i]) {
        return true;
      }
    }
    return false;
  }

  function keyHolds(name: string): bool {
    return !!keyBatch && !keyBatch.settled && keyBatch.requested && keyBatch.targetName === name;
  }

  function keyWriteRunning(): bool {
    if (!keyBatch || keyBatch.settled || !keyBatch.resolved) {
      return false;
    }
    const key = keyWriteKey();
    const tracked = writeState[key];
    if (tracked && tracked.running) {
      return true;
    }
    return !!inFlightJob[key];
  }

  function discardKeyBatch(): void {
    keyBatch = null;
    keyBatchTimer.stop();
    keyIdleTimer.stop();
  }

  function settleKeyBatch(): void {
    if (keyBatch) {
      const next = Object.assign({}, keyBatch);
      next.settled = true;
      keyBatch = next;
    }
    keyBatchTimer.stop();
    keyIdleTimer.stop();
  }

  function startKeyBatch(direction: int): void {
    keyGeneration++;
    keyBatch = {
      generation: keyGeneration,
      steps: BrightnessLogic.clampKeySteps(direction),
      targetName: null,
      targetKind: null,
      device: null,
      bus: null,
      baseLevel: null,
      outputs: currentOutputNames(),
      resolved: false,
      requested: false,
      settled: false
    };
    if (lookupDone && backlightDevice === "") {
      lookupDone = false;
      lookupPending = false;
      const next = cloneStates();
      for (let i = 0; i < displays.length; i++) {
        if (displays[i].kind === "ddc" && stateFor(displays[i].name).error) {
          next[displays[i].name] = {
            percent: stateFor(displays[i].name).percent,
            error: "",
            loading: true,
            max: stateFor(displays[i].name).max
          };
        }
      }
      stateByName = next;
    }
    refreshOutputs();
    keyBatchTimer.restart();
    keyIdleTimer.restart();
    tryResolveKeyBatch();
    tryWriteKeyBatch();
    console.log("noir-shell: brightness key batch " + keyGeneration);
  }

  function keyStep(direction: int): void {
    if (keyBatch && !keyBatch.settled && keyTopologyChanged()) {
      discardKeyBatch();
    }
    if (!keyBatch || keyBatch.settled) {
      startKeyBatch(direction);
      return;
    }
    keyBatch.steps = BrightnessLogic.clampKeySteps(keyBatch.steps + direction);
    keyBatchTimer.restart();
    keyIdleTimer.restart();
    tryResolveKeyBatch();
    tryWriteKeyBatch();
  }

  function keyUp(): void {
    keyStep(1);
  }

  function keyDown(): void {
    keyStep(-1);
  }

  function tryResolveKeyBatch(): void {
    if (!keyBatch || keyBatch.resolved || keyBatch.settled) {
      return;
    }
    if (!lookupDone) {
      return;
    }
    if (keyTopologyChanged()) {
      discardKeyBatch();
      return;
    }
    if (backlightDevice !== "") {
      const internal = findDisplayKind("backlight");
      if (internal) {
        keyBatch.targetName = internal.name;
        keyBatch.targetKind = "backlight";
        keyBatch.device = backlightDevice;
        keyBatch.bus = null;
        keyBatch.baseLevel = stateFor(internal.name).percent;
        keyBatch.resolved = true;
        return;
      }
    }
    if (!ddcDone) {
      return;
    }
    const names = [];
    for (let i = 0; i < displays.length; i++) {
      if (displays[i].kind === "ddc") {
        names.push(displays[i].name);
      }
    }
    names.sort();
    let pending = false;
    for (let j = 0; j < names.length; j++) {
      const st = stateFor(names[j]);
      if (st.percent !== null && st.percent !== undefined && !st.error) {
        const row = findDisplay(names[j]);
        keyBatch.targetName = names[j];
        keyBatch.targetKind = "ddc";
        keyBatch.device = null;
        keyBatch.bus = row ? row.bus : null;
        keyBatch.baseLevel = st.percent;
        keyBatch.resolved = true;
        return;
      }
      if ((st.percent === null || st.percent === undefined) && !st.error) {
        pending = true;
      }
    }
    if (!pending) {
      discardKeyBatch();
    }
  }

  function findDisplayKind(kind: string): var {
    for (let i = 0; i < displays.length; i++) {
      if (displays[i].kind === kind) {
        return displays[i];
      }
    }
    return null;
  }

  function tryWriteKeyBatch(): void {
    if (!keyBatch || !keyBatch.resolved || keyBatch.settled) {
      return;
    }
    if (keyTopologyChanged()) {
      discardKeyBatch();
      return;
    }
    const row = findDisplay(keyBatch.targetName);
    if (!row || row.kind !== keyBatch.targetKind) {
      discardKeyBatch();
      return;
    }
    if (keyBatch.targetKind === "backlight") {
      if (backlightDevice === "" || backlightDevice !== keyBatch.device) {
        discardKeyBatch();
        return;
      }
    } else if (row.bus !== keyBatch.bus) {
      discardKeyBatch();
      return;
    }
    if (keyBatch.baseLevel === null || keyBatch.baseLevel === undefined) {
      keyBatch.baseLevel = stateFor(keyBatch.targetName).percent;
    }
    if (keyBatch.baseLevel === null || keyBatch.baseLevel === undefined) {
      return;
    }
    const level = BrightnessLogic.stepPercent(keyBatch.baseLevel, keyBatch.steps);
    if (level === null) {
      return;
    }
    const current = stateFor(keyBatch.targetName).percent;
    if (keyBatch.requested && current === level) {
      return;
    }
    setPercent(keyBatch.targetName, level);
    Osd.show("brightness", level);
    keyBatch.requested = true;
  }

  IpcHandler {
    target: "brightness"

    function up(): void {
      root.keyUp();
    }

    function down(): void {
      root.keyDown();
    }
  }

  function toggleNightLight(on: bool): void {
    if (on) {
      const cmd = BrightnessLogic.nightLightImmediateCommand(Config.nightLightTemperature);
      if (cmd === null) {
        nightLightFailed = true;
        return;
      }
      nightLightFailed = false;
      nightStopping = false;
      nightProcess.command = ["setsid"].concat(cmd);
      nightProcess.running = true;
      nightLightOn = true;
      console.log("noir-shell: night light on");
    } else {
      nightStopping = true;
      nightProcess.running = false;
      nightLightOn = false;
      console.log("noir-shell: night light off");
    }
  }

  Process {
    id: lookupProcess
    property bool exited: false
    property int lastExitCode: -1
    property bool streamDone: false

    function maybeFinish(): void {
      if (!exited || !streamDone) {
        return;
      }
      root.lookupPending = false;
      if (lastExitCode !== 0) {
        root.lookupDone = true;
        root.rebuildDisplays();
        return;
      }
      const names = lookupStdout.text.split("\n");
      for (let i = 0; i < names.length; i++) {
        const candidate = names[i].trim();
        if (BrightnessLogic.isDeviceName(candidate)) {
          root.backlightDevice = candidate;
          break;
        }
      }
      root.lookupDone = true;
      root.rebuildDisplays();
      root.readBacklight();
    }

    command: ["setsid", "ls", "-1", "/sys/class/backlight"]
    running: false
    stdout: StdioCollector {
      id: lookupStdout
      onStreamFinished: {
        lookupProcess.streamDone = true;
        lookupProcess.maybeFinish();
      }
    }
    onStarted: {
      exited = false;
      lastExitCode = -1;
      streamDone = false;
    }
    onExited: (exitCode) => {
      exited = true;
      lastExitCode = exitCode;
      maybeFinish();
    }
  }

  Process {
    id: detectProcess
    property bool exited: false
    property int lastExitCode: -1
    property bool streamDone: false

    function maybeFinish(): void {
      if (!exited || !streamDone) {
        return;
      }
      root.ddcPending = false;
      if (lastExitCode === 127) {
        root.ddcMissing = true;
        root.ddcDisplays = [];
        root.ddcDone = true;
        console.warn("noir-shell: brightness ddcutil not found");
        root.rebuildDisplays();
        return;
      }
      root.ddcDisplays = BrightnessLogic.parseDdcDetect(detectStdout.text);
      root.ddcDone = true;
      root.rebuildDisplays();
      root.readMissingDdc();
    }

    command: ["setsid", "ddcutil", "detect", "--brief"]
    running: false
    stdout: StdioCollector {
      id: detectStdout
      onStreamFinished: {
        detectProcess.streamDone = true;
        detectProcess.maybeFinish();
      }
    }
    stderr: StdioCollector {}
    onStarted: {
      exited = false;
      lastExitCode = -1;
      streamDone = false;
    }
    onExited: (exitCode) => {
      exited = true;
      lastExitCode = exitCode;
      maybeFinish();
    }
  }

  Process {
    id: writeProcess
    running: false
    onExited: (exitCode) => {
      const key = "backlight";
      if (exitCode === 127) {
        warnOnce("busctl not found");
      } else if (exitCode !== 0) {
        const active = inFlightJob[key];
        if (active) {
          updatePercent(active.name, active.percent, "Could not set brightness");
        }
      }
      finishWrite(key);
    }
  }

  Component {
    id: ddcGetComponent
    Process {
      id: ddcGetProc
      property string target: ""
      property int bus: -1
      property bool exited: false
      property int lastExitCode: -1
      property bool streamDone: false

      function maybeFinish(): void {
        if (!exited || !streamDone) {
          return;
        }
        if (lastExitCode === 127) {
          root.ddcMissing = true;
          console.warn("noir-shell: brightness ddcutil not found");
          root.updatePercent(target, null, "DDC/CI is not available");
        } else if (lastExitCode !== 0) {
          root.updatePercent(target, null, "Brightness unavailable");
        } else {
          const parsed = BrightnessLogic.parseVcp(ddcGetStdout.text);
          if (parsed === null || !parsed.max) {
            root.updatePercent(target, null, "Brightness unavailable");
          } else {
            const pct = BrightnessLogic.percentFromRaw(parsed.value, parsed.max);
            const row = root.findDisplay(target);
            if (row && !root.keyHolds(target)) {
              root.updateDdcValue(target, pct, parsed.max);
              root.maybeLogDisplay(row);
            }
          }
        }
        destroy();
      }

      running: false
      stdout: StdioCollector {
        id: ddcGetStdout
        onStreamFinished: {
          ddcGetProc.streamDone = true;
          ddcGetProc.maybeFinish();
        }
      }
      onExited: (exitCode) => {
        exited = true;
        lastExitCode = exitCode;
        maybeFinish();
      }
    }
  }

  Component {
    id: ddcSetComponent
    Process {
      property string target: ""
      property int bus: -1
      property string key: ""
      running: false
      onExited: (exitCode) => {
        if (exitCode !== 0) {
          const active = root.inFlightJob[key];
          if (active) {
            root.updatePercent(active.name, active.percent, "Could not set brightness");
          }
        }
        root.finishWrite(key);
        destroy();
      }
    }
  }

  Process {
    id: nightProcess
    running: false
    stderr: SplitParser {
      onRead: data => {
        if (data.indexOf("gamma control") !== -1 && data.indexOf("failed") !== -1) {
          if (root.nightLightOn && !root.nightStopping) {
            root.nightStopping = true;
            nightProcess.running = false;
            root.nightLightOn = false;
            root.nightLightFailed = true;
            console.warn("noir-shell: night light failed wlsunset");
          }
        }
      }
    }
    onExited: (exitCode) => {
      if (nightStopping) {
        nightStopping = false;
        return;
      }
      nightLightOn = false;
      nightLightFailed = true;
      console.warn("noir-shell: night light failed wlsunset");
    }
  }

  FileView {
    id: brightnessView
    path: backlightDevice !== "" ? "/sys/class/backlight/" + backlightDevice + "/brightness" : ""
    blockAllReads: true
    onFileChanged: updateFromSysfs()
    onLoaded: updateFromSysfs()
    function updateFromSysfs() {
      const max = parseInt(maxView.text().trim(), 10);
      const raw = parseInt(text().trim(), 10);
      if (!isFinite(raw) || !isFinite(max) || max <= 0) {
        return;
      }
      const pct = BrightnessLogic.percentFromRaw(raw, max);
      for (let i = 0; i < displays.length; i++) {
        if (displays[i].kind === "backlight" && displays[i].name !== draggingName && !keyHolds(displays[i].name)) {
          updatePercent(displays[i].name, pct, backlightError);
        }
      }
    }
  }

  FileView {
    id: maxView
    path: backlightDevice !== "" ? "/sys/class/backlight/" + backlightDevice + "/max_brightness" : ""
    blockAllReads: true
  }

  Timer {
    id: refreshTimer
    interval: 2000
    repeat: true
    onTriggered: {
      if (root.openPanels > 0 && root.backlightDevice !== "") {
        brightnessView.reload();
        maxView.reload();
      }
    }
  }

  onDisplaysChanged: {
    tryResolveKeyBatch();
    tryWriteKeyBatch();
  }

  onStateByNameChanged: {
    tryResolveKeyBatch();
    tryWriteKeyBatch();
  }

  onLookupDoneChanged: {
    tryResolveKeyBatch();
    tryWriteKeyBatch();
  }

  onDdcDoneChanged: {
    tryResolveKeyBatch();
    tryWriteKeyBatch();
  }

  Timer {
    id: keyBatchTimer
    interval: 5000
    repeat: false
    onTriggered: root.discardKeyBatch()
  }

  Timer {
    id: keyIdleTimer
    interval: 1000
    repeat: false
    onTriggered: {
      if (root.keyWriteRunning()) {
        keyIdleTimer.restart();
      } else {
        root.settleKeyBatch();
      }
    }
  }

  Timer {
    id: backlightDebounce
    property string pendingKey: "backlight"
    interval: 100
    repeat: false
    onTriggered: {
      const job = root.debouncedJob[pendingKey];
      if (job) {
        delete root.debouncedJob[pendingKey];
        root.queueWrite(pendingKey, job);
      }
    }
  }

  Timer {
    id: ddcDebounce
    property string pendingKey: ""
    interval: 300
    repeat: false
    onTriggered: {
      const job = root.debouncedJob[pendingKey];
      if (job) {
        delete root.debouncedJob[pendingKey];
        root.queueWrite(pendingKey, job);
      }
    }
  }
}
