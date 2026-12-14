pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/brightness.js" as BrightnessLogic
import "lib/screens.js" as Screens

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

  function currentOutputNames(): var {
    const monitor = Quickshell.env("NOIR_SHELL_MONITOR");
    const selected = Screens.select(Quickshell.screens, monitor);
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
    const next = [];
    for (let i = 0; i < rows.length; i++) {
      const prev = findDisplay(rows[i].name);
      next.push({
        name: rows[i].name,
        kind: rows[i].kind,
        device: rows[i].device,
        bus: rows[i].bus,
        percent: prev ? prev.percent : null,
        error: prev ? prev.error : "",
        loading: rows[i].kind === "pending" || (rows[i].kind === "ddc" && !(prev && prev.percent !== null))
      });
    }
    displays = next;
    for (let j = 0; j < next.length; j++) {
      maybeLogDisplay(next[j]);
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
      if (displays[i].kind === "ddc" && displays[i].percent === null && !displays[i].error) {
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
  }

  function updatePercent(name: string, percent: var, error: string): void {
    const next = [];
    for (let i = 0; i < displays.length; i++) {
      if (displays[i].name === name) {
        next.push({name: displays[i].name, kind: displays[i].kind, device: displays[i].device, bus: displays[i].bus, percent: percent, error: error, loading: false});
      } else {
        next.push(displays[i]);
      }
    }
    displays = next;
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
    const row = findDisplay(job.name);
    const maxGuess = row && row.max ? row.max : 100;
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
    updatePercent(name, row.percent, "");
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

  function toggleNightLight(on: bool): void {
    if (on) {
      const cmd = BrightnessLogic.nightLightCommand(Config.nightLightTemperature, Config.nightLightSunrise, Config.nightLightSunset);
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
    command: ["setsid", "ls", "-1", "/sys/class/backlight"]
    running: false
    stdout: StdioCollector {}
    onExited: (exitCode) => {
      lookupPending = false;
      if (exitCode !== 0) {
        lookupDone = true;
        rebuildDisplays();
        return;
      }
      const names = stdout.text.split("\n");
      for (let i = 0; i < names.length; i++) {
        const candidate = names[i].trim();
        if (BrightnessLogic.isDeviceName(candidate)) {
          backlightDevice = candidate;
          break;
        }
      }
      lookupDone = true;
      rebuildDisplays();
      readBacklight();
    }
  }

  Process {
    id: detectProcess
    command: ["setsid", "ddcutil", "detect", "--brief"]
    running: false
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (exitCode) => {
      ddcPending = false;
      if (exitCode === 127) {
        ddcMissing = true;
        ddcDisplays = [];
        ddcDone = true;
        console.warn("noir-shell: brightness ddcutil not found");
        rebuildDisplays();
        return;
      }
      ddcDisplays = BrightnessLogic.parseDdcDetect(stdout.text);
      ddcDone = true;
      rebuildDisplays();
      readMissingDdc();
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
      property string target: ""
      property int bus: -1
      running: false
      stdout: StdioCollector {}
      onExited: (exitCode) => {
        if (exitCode === 127) {
          root.ddcMissing = true;
          console.warn("noir-shell: brightness ddcutil not found");
          root.updatePercent(target, null, "DDC/CI is not available");
        } else if (exitCode !== 0) {
          root.updatePercent(target, null, "Brightness unavailable");
        } else {
          const parsed = BrightnessLogic.parseVcp(stdout.text);
          if (parsed === null || !parsed.max) {
            root.updatePercent(target, null, "Brightness unavailable");
          } else {
            const pct = BrightnessLogic.percentFromRaw(parsed.value, parsed.max);
            const row = root.findDisplay(target);
            if (row) {
              const next = [];
              for (let i = 0; i < root.displays.length; i++) {
                if (root.displays[i].name === target) {
                  next.push({name: row.name, kind: row.kind, device: row.device, bus: row.bus, percent: pct, max: parsed.max, error: "", loading: false});
                } else {
                  next.push(root.displays[i]);
                }
              }
              root.displays = next;
              root.maybeLogDisplay(row);
            }
          }
        }
        destroy();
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
        if (displays[i].kind === "backlight") {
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
