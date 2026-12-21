pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/metrics.js" as MetricsLogic

// Owns the 2 s sampling timer and exposes CPU, memory, network, temperature,
// uptime, disk and top-process values to the bar group and the System panel.
// File sources are read with FileView (reload on every tick, never
// watchChanges); disk mounts come from one df scan and process snapshots
// come from the bundled process-snapshot helper, both with fixed argument
// lists and no shell. A source that cannot be read leaves only its own
// value null and logs one warning.
Singleton {
  id: root

  property bool started: false
  property int tickCount: 0
  property int openPanels: 0

  property var cpu: null
  property var memory: null
  property var network: null
  property var temperature: null
  property var uptime: null
  property var disk: null
  property var topProcesses: []
  property var diskEntries: []
  property var diskMounts: []

  property string prevStatLine: ""
  property string prevNetText: ""
  property real prevNetTime: 0
  property var warned: ({})
  property bool firstLogDone: false
  property int lastLogTick: 0

  property int sensorIndex: -2
  property var hwmonNames: ["", "", "", "", "", "", "", ""]
  property int hwmonReported: 0

  property bool diskPending: false
  property bool topPending: false

  property var prevProcessSnapshot: null
  property var currProcessSnapshot: null
  property var readers: []
  property int readerCount: 0
  property var processConsumers: []
  property int processSession: 0
  property int topSession: -1
  property bool processReady: false
  property bool processError: false
  property int clkTck: 0
  property int pageSize: 0
  property string processSort: "cpu"

  function start(): void {
    if (started) {
      return;
    }
    started = true;
    clkTckProcess.running = true;
    pageSizeProcess.running = true;
    tick();
  }

  // Bar items, desktop cards and panels register here while they show the
  // values. The sample timer stops when none is left. The first reader gets
  // fresh values at once instead of waiting for the next interval.
  function addReader(reader: var): void {
    if (reader === null || reader === undefined || readers.indexOf(reader) !== -1) {
      return;
    }
    const wasIdle = !MetricsLogic.shouldSample(readerCount + processConsumers.length);
    readers.push(reader);
    readerCount = readers.length;
    if (started && wasIdle) {
      tick();
    }
  }

  function removeReader(reader: var): void {
    const index = readers.indexOf(reader);
    if (index === -1) {
      return;
    }
    readers.splice(index, 1);
    readerCount = readers.length;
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
    console.warn("noir-shell: metrics " + source + " unavailable");
  }

  function maybeLog(): void {
    if (cpu === null || memory === null) {
      return;
    }
    if (!firstLogDone && network === null && tickCount < 3) {
      return;
    }
    if (!firstLogDone) {
      firstLogDone = true;
      lastLogTick = tickCount;
      logLine();
    } else if (tickCount - lastLogTick >= 10) {
      lastLogTick = tickCount;
      logLine();
    }
  }

  function logLine(): void {
    const net = network ? network.down + "/" + network.up : "n/a/n/a";
    console.log("noir-shell: metrics cpu=" + cpu + " mem=" + memory.percent + " net=" + net);
  }

  function tick(): void {
    tickCount++;
    statView.reload();
    memView.reload();
    netView.reload();
    uptimeView.reload();
    if (sensorIndex === -2 && hwmonReported >= 8) {
      pickSensor();
    }
    if (sensorIndex >= 0) {
      tempViews.objectAt(sensorIndex).reload();
    }
    if (tickCount % 15 === 1) {
      runDisk();
    }
    if (processConsumers.length > 0) {
      runTop();
    }
  }

  function addProcessConsumer(consumer: var): void {
    if (processConsumers.indexOf(consumer) !== -1) {
      return;
    }
    const wasIdle = !MetricsLogic.shouldSample(readerCount + processConsumers.length);
    processConsumers.push(consumer);
    openPanels = processConsumers.length;
    if (started && wasIdle) {
      tick();
    }
    runTop();
  }

  function removeProcessConsumer(consumer: var): void {
    const index = processConsumers.indexOf(consumer);
    if (index === -1) {
      return;
    }
    processConsumers.splice(index, 1);
    openPanels = processConsumers.length;
    if (processConsumers.length === 0) {
      processSession++;
      if (topPending) {
        topPending = false;
        topWatchdog.stop();
        topProcess.running = false;
      }
    }
  }

  function pickSensor(): void {
    sensorIndex = MetricsLogic.pickCpuSensor(hwmonNames);
    if (sensorIndex < 0) {
      warnOnce("temperature");
    }
  }

  function runDisk(): void {
    if (diskProcess.running || diskPending) {
      return;
    }
    diskPending = true;
    diskProcess.running = true;
    diskWatchdog.restart();
  }

  function reselectDisk(): void {
    disk = MetricsLogic.selectDisk(diskEntries, Config.systemDiskMount);
  }

  function handleDiskOutput(text: string): void {
    if (!diskPending) {
      return;
    }
    diskPending = false;
    const parsed = MetricsLogic.parseDisks(text);
    if (parsed) {
      diskEntries = parsed;
      diskMounts = MetricsLogic.selectableMounts(parsed).map(entry => entry.target);
      reselectDisk();
    } else {
      diskEntries = [];
      diskMounts = [];
      disk = null;
      warnOnce("disk");
    }
  }

  function handleDiskError(): void {
    if (!diskPending) {
      return;
    }
    diskPending = false;
    diskEntries = [];
    diskMounts = [];
    disk = null;
    warnOnce("disk");
  }

  function runTop(): void {
    if (topProcess.running || topPending) {
      return;
    }
    if (processConsumers.length === 0) {
      return;
    }
    topPending = true;
    topSession = processSession;
    topProcess.running = true;
    topWatchdog.restart();
  }

  function setProcessSort(sort: string): void {
    if (sort !== "cpu" && sort !== "rss") {
      return;
    }
    if (processSort === sort) {
      return;
    }
    processSort = sort;
    if (currProcessSnapshot) {
      topProcesses = MetricsLogic.rankProcesses(prevProcessSnapshot, currProcessSnapshot, clkTck, pageSize, 5, processSort);
    }
  }

  function handleTopOutput(text: string): void {
    if (!topPending || topSession !== processSession) {
      return;
    }
    topPending = false;
    topWatchdog.stop();
    const curr = MetricsLogic.parseProcessSnapshot(text);
    if (!curr) {
      prevProcessSnapshot = null;
      currProcessSnapshot = null;
      processReady = false;
      processError = true;
      topProcesses = [];
      warnOnce("top");
      return;
    }
    if (currProcessSnapshot && curr.time <= currProcessSnapshot.time) {
      prevProcessSnapshot = null;
    } else {
      prevProcessSnapshot = currProcessSnapshot;
    }
    currProcessSnapshot = curr;
    processReady = true;
    processError = false;
    topProcesses = MetricsLogic.rankProcesses(prevProcessSnapshot, currProcessSnapshot, clkTck, pageSize, 5, processSort);
  }

  function handleTopError(): void {
    if (!topPending || topSession !== processSession) {
      return;
    }
    topPending = false;
    topWatchdog.stop();
    topProcess.running = false;
    prevProcessSnapshot = null;
    currProcessSnapshot = null;
    processReady = false;
    processError = true;
    topProcesses = [];
    warnOnce("top");
  }

  FileView {
    id: statView

    path: "/proc/stat"
    printErrors: false
    onLoaded: {
      const line = statView.text().split("\n")[0] || "";
      if (line === "") {
        root.cpu = null;
        root.warnOnce("stat");
      } else if (root.prevStatLine !== "") {
        const percent = MetricsLogic.cpuPercent(root.prevStatLine, line);
        if (percent === null) {
          root.cpu = null;
          root.warnOnce("stat");
        } else {
          root.cpu = percent;
        }
        root.prevStatLine = line;
      } else {
        root.prevStatLine = line;
      }
      root.maybeLog();
    }
    onLoadFailed: {
      root.cpu = null;
      root.warnOnce("stat");
    }
  }

  FileView {
    id: memView

    path: "/proc/meminfo"
    printErrors: false
    onLoaded: {
      const parsed = MetricsLogic.parseMemory(memView.text());
      if (parsed) {
        root.memory = parsed;
      } else {
        root.memory = null;
        root.warnOnce("meminfo");
      }
      root.maybeLog();
    }
    onLoadFailed: {
      root.memory = null;
      root.warnOnce("meminfo");
    }
  }

  FileView {
    id: netView

    path: "/proc/net/dev"
    printErrors: false
    onLoaded: {
      const text = netView.text();
      const now = Date.now();
      if (root.prevNetText !== "" && root.prevNetTime > 0) {
        const rates = MetricsLogic.netRates(root.prevNetText, text, (now - root.prevNetTime) / 1000);
        if (rates) {
          root.network = rates;
        } else {
          root.network = null;
          root.warnOnce("netdev");
        }
      }
      if (text !== "") {
        root.prevNetText = text;
        root.prevNetTime = now;
      } else {
        root.network = null;
        root.warnOnce("netdev");
      }
      root.maybeLog();
    }
    onLoadFailed: {
      root.network = null;
      root.warnOnce("netdev");
    }
  }

  FileView {
    id: uptimeView

    path: "/proc/uptime"
    printErrors: false
    onLoaded: {
      const parsed = MetricsLogic.parseUptime(uptimeView.text());
      if (parsed === null) {
        root.uptime = null;
        root.warnOnce("uptime");
      } else {
        root.uptime = parsed;
      }
      root.maybeLog();
    }
    onLoadFailed: {
      root.uptime = null;
      root.warnOnce("uptime");
    }
  }

  Timer {
    id: sampleTimer

    interval: 2000
    repeat: true
    running: root.started && MetricsLogic.shouldSample(root.readerCount + root.openPanels)
    onTriggered: root.tick()
  }

  Timer {
    id: diskWatchdog

    interval: 3000
    repeat: false
    onTriggered: {
      if (root.diskPending) {
        root.handleDiskError();
      }
    }
  }

  Timer {
    id: topWatchdog

    interval: 3000
    repeat: false
    onTriggered: {
      if (root.topPending) {
        root.handleTopError();
      }
    }
  }

  StdioCollector {
    id: diskOut

    onStreamFinished: root.handleDiskOutput(diskOut.text)
  }

  Process {
    id: diskProcess

    command: ["df", "-B1", "--output=target,fstype,used,size"]
    stdout: diskOut
    onExited: exitCode => {
      // df exits non-zero when a single mount is unreadable (stale gvfs).
      // Stdout rows that did arrive are still usable, so only fail when
      // nothing parseable came back.
      if (exitCode !== 0 && !MetricsLogic.parseDisks(diskOut.text)) {
        root.handleDiskError();
      }
    }
  }

  Connections {
    target: Config
    function onSystemDiskMountChanged(): void {
      root.reselectDisk();
    }
  }

  StdioCollector {
    id: topOut

    onStreamFinished: root.handleTopOutput(topOut.text)
  }

  Process {
    id: topProcess

    command: [Quickshell.shellPath("scripts/process-snapshot.bash")]
    stdout: topOut
    onExited: exitCode => {
      if (exitCode !== 0) {
        root.handleTopError();
      }
    }
  }

  StdioCollector {
    id: clkTckOut

    onStreamFinished: {
      const value = Number(clkTckOut.text.trim());
      if (isFinite(value) && value > 0) {
        root.clkTck = Math.floor(value);
      } else {
        root.warnOnce("clktck");
      }
    }
  }

  Process {
    id: clkTckProcess

    command: ["getconf", "CLK_TCK"]
    stdout: clkTckOut
    onExited: exitCode => {
      if (exitCode !== 0) {
        root.warnOnce("clktck");
      }
    }
  }

  StdioCollector {
    id: pageSizeOut

    onStreamFinished: {
      const value = Number(pageSizeOut.text.trim());
      if (isFinite(value) && value > 0) {
        root.pageSize = Math.floor(value);
      } else {
        root.warnOnce("pagesize");
      }
    }
  }

  Process {
    id: pageSizeProcess

    command: ["getconf", "PAGESIZE"]
    stdout: pageSizeOut
    onExited: exitCode => {
      if (exitCode !== 0) {
        root.warnOnce("pagesize");
      }
    }
  }

  property list<QtObject> _internals: [
    Instantiator {
      id: nameViews

      model: 8
      delegate: FileView {
        required property int index

        path: "/sys/class/hwmon/hwmon" + index + "/name"
        printErrors: false
        onLoaded: {
          const names = root.hwmonNames.slice();
          names[index] = text().trim();
          root.hwmonNames = names;
          root.hwmonReported++;
          if (root.hwmonReported === 8 && root.sensorIndex === -2) {
            root.pickSensor();
          }
        }
        onLoadFailed: {
          root.hwmonReported++;
          if (root.hwmonReported === 8 && root.sensorIndex === -2) {
            root.pickSensor();
          }
        }
      }
    },

    Instantiator {
      id: tempViews

      model: 8
      delegate: FileView {
        required property int index

        path: "/sys/class/hwmon/hwmon" + index + "/temp1_input"
        printErrors: false
        onLoaded: {
          if (index !== root.sensorIndex) {
            return;
          }
          const parsed = MetricsLogic.parseTemperature(text());
          if (parsed === null) {
            root.temperature = null;
            root.warnOnce("temperature");
          } else {
            root.temperature = parsed;
          }
        }
        onLoadFailed: {
          if (index === root.sensorIndex) {
            root.temperature = null;
            root.warnOnce("temperature");
          }
        }
      }
    }
  ]
}
