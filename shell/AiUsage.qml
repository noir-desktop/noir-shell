pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/usage.js" as UsageLogic

Singleton {
  id: root

  component Provider: QtObject {
    required property string providerId
    property bool enabled: true
    property string state: "loading"
    property var snapshot: null
    readonly property string plan: snapshot ? snapshot.plan : ""
    readonly property double fetchedAtMs: snapshot ? snapshot.fetchedAt : 0
    property bool busy: false
    property string outcome: ""
  }

  property Provider claude: Provider {
    providerId: "claude"
  }
  property Provider codex: Provider {
    providerId: "codex"
    enabled: Config.aiUsageShowCodex
    onEnabledChanged: if (enabled) root.fetchCodex()
  }

  readonly property var providers: ({ claude: claude, codex: codex })
  readonly property string state: claude.state
  readonly property var snapshot: claude.snapshot
  readonly property string plan: claude.plan
  readonly property double fetchedAtMs: claude.fetchedAtMs
  readonly property bool busy: claude.busy || (codex.enabled && codex.busy)
  property double nowMs: Date.now()
  property bool started: false

  function start(): void {
    if (started) {
      return;
    }
    started = true;
    nowTimer.start();
    pollTimer.start();
    refresh();
  }

  function refresh(): void {
    fetchClaude();
    fetchCodex();
  }

  function fetchClaude(): void {
    if (!started || claude.busy) {
      return;
    }
    claudeCredentials.reload();
    const token = UsageLogic.claudeToken(UsageLogic.decodeJson(claudeCredentials.text()), Date.now());
    if (!token.ok) {
      applyOutcome(claude, token.error === "claude-expired" ? "expired" : "login", null);
      return;
    }
    runFetch(claude, "https://api.anthropic.com/api/oauth/usage",
      UsageLogic.buildCurlConfig(token.token, Config.aiUsageClaudeUserAgent),
      (data, now) => UsageLogic.parseClaudeUsage(data, token.plan, now));
  }

  function fetchCodex(): void {
    if (!started || !codex.enabled || codex.busy) {
      return;
    }
    codexCredentials.reload();
    const token = UsageLogic.codexToken(UsageLogic.decodeJson(codexCredentials.text()));
    if (!token.ok) {
      applyOutcome(codex, "login", null);
      return;
    }
    runFetch(codex, "https://chatgpt.com/backend-api/wham/usage",
      UsageLogic.buildCodexConfig(token.token, token.accountId),
      UsageLogic.parseCodexUsage);
  }

  function runFetch(provider: Provider, url: string, config: var, parser: var): void {
    if (config === null) {
      applyOutcome(provider, "login", null);
      return;
    }
    const child = fetcher.createObject(root, { url: url, configText: config, parseUsage: parser });
    child.completed.connect((outcome, result) => {
      provider.busy = false;
      if (provider.enabled) {
        applyOutcome(provider, outcome, result);
      }
    });
    provider.busy = true;
    child.running = true;
  }

  function applyOutcome(provider: Provider, outcome: string, result: var): void {
    const id = provider.providerId;
    const next = UsageLogic.nextState(provider.state, {
      kind: outcome, hasSnapshot: provider.snapshot !== null
    });
    nowMs = Date.now();
    provider.outcome = outcome;
    if (outcome === "ok") {
      provider.snapshot = result;
    } else if (!next.keepSnapshot) {
      provider.snapshot = null;
    }
    provider.state = next.state;
    const prefix = "noir-shell: ai-usage " + id + " ";
    if (outcome === "ok") {
      const percent = Math.round(UsageLogic.primaryWindow(result).percent);
      console.log(prefix + (id === "claude" ? "ok session=" : "ok primary=") + percent);
    } else {
      console.log(prefix + next.state);
    }
  }

  FileView {
    id: claudeCredentials

    path: Quickshell.env("HOME") + "/.claude/.credentials.json"
    blockAllReads: true
    watchChanges: true
    printErrors: false
    onFileChanged: {
      if (root.claude.state === "signed-out" || root.claude.state === "expired") {
        root.fetchClaude();
      }
    }
  }

  FileView {
    id: codexCredentials

    path: root.codex.enabled ? Quickshell.env("HOME") + "/.codex/auth.json" : ""
    blockAllReads: true
    watchChanges: root.codex.enabled
    printErrors: false
    onFileChanged: {
      if (root.codex.state === "signed-out" || root.codex.state === "expired") {
        root.fetchCodex();
      }
    }
  }

  Timer {
    id: pollTimer

    interval: Config.aiUsagePollMinutes * 60000
    repeat: true
    onTriggered: root.refresh()
  }

  Timer {
    id: nowTimer

    interval: 30000
    repeat: true
    onTriggered: root.nowMs = Date.now()
  }

  Component {
    id: fetcher

    UsageFetcher {}
  }
}
