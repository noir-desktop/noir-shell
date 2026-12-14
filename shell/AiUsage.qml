pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/usage.js" as UsageLogic

// Polls the Claude usage endpoint with the Claude Code login token and
// exposes one snapshot for every bar and panel. All parsing and state rules
// live in lib/usage.js; this singleton only runs curl and the timers.
// The token travels to curl through standard input (never argv), and no log
// line carries a token, a header, a body or a credentials path.
Singleton {
  id: root

  property string state: "loading"
  property var snapshot: null
  property string plan: ""
  property double fetchedAtMs: 0
  property bool busy: false
  property double nowMs: Date.now()

  readonly property string endpoint: "https://api.anthropic.com/api/oauth/usage"

  property bool started: false
  property bool fetchRunning: false

  function start(): void {
    if (started) {
      return;
    }
    started = true;
    nowTimer.start();
    pollTimer.start();
    fetch();
  }

  function refresh(): void {
    fetch();
  }

  function fetch(): void {
    if (!started || fetchRunning) {
      return;
    }
    credentialsView.reload();
    const now = Date.now();
    const raw = credentialsView.text();
    let data = null;
    if (typeof raw === "string" && raw !== "") {
      try {
        data = JSON.parse(raw);
      } catch (error) {
        data = null;
      }
    }
    const token = UsageLogic.claudeToken(data, now);
    if (!token.ok) {
      applyOutcome(token.error === "claude-expired" ? "expired" : "login", now);
      return;
    }
    const configText = UsageLogic.buildCurlConfig(token.token, Config.aiUsageClaudeUserAgent);
    if (configText === null) {
      applyOutcome("login", now);
      return;
    }
    fetchRunning = true;
    busy = true;
    const child = fetchComponent.createObject(root, {
      configText: configText,
      planName: token.plan
    });
    child.running = true;
  }

  function finishFetch(exitCode: int, output: string, planName: string): void {
    const now = Date.now();
    let outcome = "offline";
    if (exitCode === 0) {
      const split = UsageLogic.splitResponse(output);
      if (split.status === 200) {
        let data = null;
        try {
          data = JSON.parse(split.body);
        } catch (error) {
          data = null;
        }
        const parsed = UsageLogic.parseClaudeUsage(data, planName, now);
        if (parsed.ok) {
          snapshot = parsed.snapshot;
          plan = planName;
          fetchedAtMs = now;
          outcome = "ok";
        } else {
          outcome = "parse";
        }
      } else if (split.status === 401 || split.status === 403) {
        outcome = "denied";
      } else if (split.status === 429) {
        outcome = "rate-limited";
      } else {
        outcome = "offline";
      }
    }
    applyOutcome(outcome, now);
    fetchRunning = false;
    busy = false;
  }

  function applyOutcome(outcome: string, now: real): void {
    const hasSnapshot = snapshot !== null;
    const next = UsageLogic.nextState(state, { kind: outcome, hasSnapshot: hasSnapshot });
    state = next.state;
    if (!next.keepSnapshot) {
      snapshot = null;
      plan = "";
    }
    if (state === "ready" && snapshot !== null) {
      const primary = UsageLogic.primaryWindow(snapshot);
      console.log("noir-shell: ai-usage claude ok session=" + Math.round(primary.percent));
    } else {
      console.log("noir-shell: ai-usage claude " + state);
    }
  }

  FileView {
    id: credentialsView

    path: Quickshell.env("HOME") + "/.claude/.credentials.json"
    blockLoading: true
    watchChanges: true
    printErrors: false
    onFileChanged: {
      reload();
      if (root.state === "signed-out" || root.state === "expired") {
        root.fetch();
      }
    }
  }

  Timer {
    id: pollTimer

    interval: Config.aiUsagePollMinutes * 60000
    repeat: true
    onTriggered: root.fetch()
  }

  Timer {
    id: nowTimer

    interval: 30000
    repeat: true
    onTriggered: root.nowMs = Date.now()
  }

  Component {
    id: fetchComponent

    Process {
      property string configText: ""
      property string planName: ""

      command: ["curl", "-sS", "--max-time", "15", "--proto", "=https", "--config", "-", "-w", "\n%{http_code}", root.endpoint]
      stdinEnabled: true
      stdout: StdioCollector {
        id: fetchOut
      }
      // Probe result (cat, 2026-12-14): write() followed by
      // stdinEnabled = false delivers EOF, so curl reads the config
      // from stdin and exits instead of waiting for more input.
      onStarted: {
        write(configText);
        stdinEnabled = false;
      }
      onExited: (exitCode) => {
        root.finishFetch(exitCode, fetchOut.text, planName);
        destroy();
      }
    }
  }
}
