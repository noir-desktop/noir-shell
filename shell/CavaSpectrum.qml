pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/visualizer.js" as Visualizer

// One shared Cava process for the whole shell. Bar, panel and widget
// placements register demand tokens; capture runs only while at least one
// eligible surface exists during MPRIS playback. The latest valid 24-band
// frame is exposed for every placement. Static media UI stays in place
// while waiting for data, after an error or when motion is disabled.
Singleton {
  id: root

  property var barConsumers: []
  property var panelConsumers: []
  property var widgetConsumers: []
  property var frame: []
  property bool hasFrame: false
  property string error: ""
  property int session: 0
  property bool stopping: false
  property bool didStart: false

  readonly property bool barEligible: eligibleBar()
  readonly property bool panelEligible: eligiblePanel()
  readonly property bool widgetEligible: eligibleWidget()

  function eligibleBar(): bool {
    return Visualizer.placementEligible(Config.visualizerEnabled, Config.visualizerBar,
      barConsumers.length > 0, Motion.speed("bar"), Media.state === "playing");
  }

  function eligiblePanel(): bool {
    return Visualizer.placementEligible(Config.visualizerEnabled, Config.visualizerPanel,
      panelConsumers.length > 0, Motion.speed("popover"), Media.state === "playing");
  }

  function eligibleWidget(): bool {
    return Visualizer.placementEligible(Config.visualizerEnabled, Config.visualizerWidget,
      widgetConsumers.length > 0, Motion.speed("panel"), Media.state === "playing");
  }

  function addConsumer(kind: string, token: var): void {
    if (token === null || token === undefined) {
      return;
    }
    if (kind === "bar" && barConsumers.indexOf(token) === -1) {
      barConsumers = barConsumers.concat([token]);
      scheduleEvaluate();
    } else if (kind === "panel" && panelConsumers.indexOf(token) === -1) {
      panelConsumers = panelConsumers.concat([token]);
      scheduleEvaluate();
    } else if (kind === "widget" && widgetConsumers.indexOf(token) === -1) {
      widgetConsumers = widgetConsumers.concat([token]);
      scheduleEvaluate();
    }
  }

  function removeConsumer(kind: string, token: var): void {
    var list = kind === "bar" ? barConsumers : kind === "panel" ? panelConsumers
      : kind === "widget" ? widgetConsumers : null;
    if (list === null) {
      return;
    }
    const index = list.indexOf(token);
    if (index === -1) {
      return;
    }
    const next = list.slice(0, index).concat(list.slice(index + 1));
    if (kind === "bar") {
      barConsumers = next;
    } else if (kind === "panel") {
      panelConsumers = next;
    } else {
      widgetConsumers = next;
    }
    scheduleEvaluate();
  }

  function addBarConsumer(token: var): void {
    addConsumer("bar", token);
  }

  function removeBarConsumer(token: var): void {
    removeConsumer("bar", token);
  }

  function addPanelConsumer(token: var): void {
    addConsumer("panel", token);
  }

  function removePanelConsumer(token: var): void {
    removeConsumer("panel", token);
  }

  function addWidgetConsumer(token: var): void {
    addConsumer("widget", token);
  }

  function removeWidgetConsumer(token: var): void {
    removeConsumer("widget", token);
  }

  // Defers evaluation to the end of the event-loop turn so synchronous
  // proxy transfers (remove plus add) never restart a surviving process.
  function scheduleEvaluate(): void {
    Qt.callLater(evaluate);
  }

  function evaluate(): void {
    const want = eligibleBar() || eligiblePanel() || eligibleWidget();
    if (!want) {
      if (root.error !== "") {
        root.error = "";
      }
      stop();
      return;
    }
    if (root.error !== "") {
      return;
    }
    start();
  }

  function start(): void {
    if (process.running || root.stopping) {
      return;
    }
    root.session++;
    process.runId = root.session;
    root.didStart = false;
    root.frame = [];
    root.hasFrame = false;
    process.running = true;
    watchdog.restart();
  }

  function stop(): void {
    // A new session invalidates stale stdout from the previous run.
    root.session++;
    watchdog.stop();
    root.frame = [];
    root.hasFrame = false;
    killTimer.stop();
    if (process.running) {
      root.stopping = true;
      process.running = false;
      killTimer.restart();
    } else {
      root.stopping = false;
    }
  }

  function latchError(status: string): void {
    if (root.error !== "") {
      return;
    }
    root.error = status;
    console.warn("noir-shell: visualizer unavailable (" + status + ")");
    stop();
  }

  function handleLine(runId: int, line: string): void {
    if (runId !== root.session || !process.running || root.stopping) {
      return;
    }
    const parsed = Visualizer.parseFrame(line);
    if (parsed === null) {
      return;
    }
    // Valid duplicates keep the watchdog alive without touching the UI.
    watchdog.restart();
    if (!Visualizer.framesEqual(parsed, root.frame)) {
      root.frame = parsed;
      root.hasFrame = true;
    }
  }

  function handleExit(): void {
    killTimer.stop();
    if (root.stopping) {
      root.stopping = false;
      scheduleEvaluate();
      return;
    }
    root.frame = [];
    root.hasFrame = false;
    watchdog.stop();
    latchError("exit");
  }

  Component.onCompleted: scheduleEvaluate()

  Connections {
    target: Config
    function onVisualizerEnabledChanged(): void { root.scheduleEvaluate(); }
    function onVisualizerBarChanged(): void { root.scheduleEvaluate(); }
    function onVisualizerPanelChanged(): void { root.scheduleEvaluate(); }
    function onVisualizerWidgetChanged(): void { root.scheduleEvaluate(); }
    function onMotionChanged(): void { root.scheduleEvaluate(); }
  }

  Connections {
    target: Media
    function onStateChanged(): void { root.scheduleEvaluate(); }
  }

  Timer {
    id: watchdog
    interval: 5000
    repeat: false
    onTriggered: {
      if (process.running && !root.stopping) {
        root.latchError("timeout");
      }
    }
  }

  Timer {
    id: killTimer
    interval: 1000
    repeat: false
    onTriggered: {
      if (process.running) {
        process.signal(9);
      }
    }
  }

  Process {
    id: process

    property int runId: -1

    command: ["cava", "-p", Quickshell.shellPath("cava.conf")]

    stdout: SplitParser {
      onRead: line => root.handleLine(process.runId, line)
    }

    // Drain stderr so the process never blocks on a full pipe.
    stderr: SplitParser {
      onRead: line => {}
    }

    onStarted: {
      root.didStart = true;
    }

    // A failed exec emits runningChanged(false) without started or exited.
    onRunningChanged: {
      if (!process.running && !root.didStart) {
        root.latchError("spawn");
      }
    }

    onExited: {
      root.handleExit();
    }
  }
}
