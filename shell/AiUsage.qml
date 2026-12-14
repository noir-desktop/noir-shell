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
    property double nextAllowedMs: 0
  }

  property Provider claude: Provider {
    providerId: "claude"
  }
  property Provider codex: Provider {
    providerId: "codex"
    enabled: Config.aiUsageShowCodex
    onEnabledChanged: if (enabled) root.fetchCodex()
  }

  property Provider agy: Provider {
    providerId: "agy"
    enabled: Config.aiUsageShowAgy
    onEnabledChanged: if (enabled) root.fetchCli(agy)
  }
  property Provider muse: Provider {
    providerId: "muse"
    enabled: Config.aiUsageShowMuse
    onEnabledChanged: if (enabled) root.fetchCli(muse)
  }

  readonly property var providers: ({ claude: claude, codex: codex, agy: agy, muse: muse })
  readonly property var enabledProviders: Object.keys(providers).filter(id => providers[id].enabled)
  property string barProvider: "claude"
  readonly property string state: claude.state
  readonly property var snapshot: claude.snapshot
  readonly property string plan: claude.plan
  readonly property double fetchedAtMs: claude.fetchedAtMs
  readonly property bool busy: Object.values(providers).some(provider => provider.enabled && provider.busy)
  property double nowMs: Date.now()
  property bool started: false

  function start(): void {
    if (started) {
      return;
    }
    const configured = Config.aiUsageBarProvider;
    barProvider = enabledProviders.includes(configured) ? configured : "claude";
    started = true;
    console.log("noir-shell: ai-usage bar " + barProvider);
    nowTimer.start();
    pollTimer.start();
    refresh();
  }

  onBarProviderChanged: {
    if (started) {
      console.log("noir-shell: ai-usage bar " + barProvider);
    }
  }

  onEnabledProvidersChanged: {
    if (started && !enabledProviders.includes(barProvider)) {
      barProvider = "claude";
    }
  }

  function selectProvider(id: string): void {
    if (enabledProviders.includes(id)) {
      barProvider = id;
    }
  }

  function refresh(): void {
    fetchClaude();
    fetchCodex();
    fetchCli(agy);
    fetchCli(muse);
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
    const planName = token.plan;
    runFetch(claude, "https://api.anthropic.com/api/oauth/usage",
      UsageLogic.buildCurlConfig(token.token, Config.aiUsageClaudeUserAgent),
      (data, now) => UsageLogic.parseClaudeUsage(data, planName, now));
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

  function fetchCli(provider: Provider): void {
    if (!started || !provider.enabled || provider.busy || !UsageLogic.agyBackoffOk(Date.now(), provider.nextAllowedMs)) {
      return;
    }
    const args = provider === agy ? ["agy", "-p", "/quota", "--output-format", "json"] : ["muse", "usage", "--json"];
    const child = cliFetcher.createObject(root, { source: provider, command: args });
    provider.busy = true;
    child.running = true;
  }

  function finishCli(provider: Provider, outcome: string, snapshot: var): void {
    provider.busy = false;
    if (provider === agy) {
      provider.nextAllowedMs = outcome === "ok" ? 0 : Date.now() + 300000;
    }
    if (!provider.enabled) {
      return;
    }
    applyOutcome(provider, outcome, snapshot);
  }

  function applyOutcome(provider: Provider, outcome: string, result: var): void {
    const id = provider.providerId;
    const next = UsageLogic.nextState(provider.state, {
      kind: outcome === "timeout" ? "offline" : outcome, hasSnapshot: provider.snapshot !== null
    });
    nowMs = Date.now();
    provider.outcome = outcome;
    if (outcome === "ok") {
      provider.snapshot = result;
    } else if (!next.keepSnapshot) {
      provider.snapshot = null;
    }
    provider.state = outcome === "not-installed" ? "not-installed" : next.state;
    const prefix = "noir-shell: ai-usage " + id + " ";
    if (outcome === "ok") {
      const percent = Math.round(UsageLogic.primaryWindow(result).percent);
      console.log(prefix + (id === "claude" ? "ok session=" : "ok primary=") + percent);
    } else if (outcome === "parse" && (provider === agy || provider === muse)) {
      console.log(prefix + "parse-error");
    } else {
      console.log(prefix + (outcome === "timeout" ? "timeout" : provider.state));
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
  Component {
    id: cliFetcher

    Process {
      id: child

      required property Provider source
      property bool didStart: false
      property bool timedOut: false

      stdout: StdioCollector {
        id: cliOutput
      }

      property Timer deadline: Timer {

        interval: 30000
        onTriggered: {
          child.timedOut = true;
          child.signal(9);
        }
      }

      onStarted: {
        didStart = true;
        deadline.start();
      }

      // A failed exec emits runningChanged(false), but neither started nor exited.
      onRunningChanged: {
        if (!running && !didStart) {
          root.finishCli(source, "not-installed", null);
          destroy();
        }
      }

      onExited: exitCode => {
        deadline.stop();
        if (timedOut) {
          root.finishCli(source, "timeout", null);
        } else {
          const result = UsageLogic.cliOutcome(source.providerId, exitCode, cliOutput.text, Date.now());
          root.finishCli(source, result.kind, result.snapshot);
        }
        destroy();
      }
    }
  }

}
