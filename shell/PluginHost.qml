pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/plugins.js" as Plugins
import "lib/barlayout.js" as BarLayout
import "lib/pluginsettings.js" as PluginSettingsLogic

// Registry and lifecycle for plugins. One entry per plugin ID, one service
// state per plugin across all outputs. Weather and Updates register as
// first-party entries; installed adapters live under
// $XDG_CONFIG_HOME/noir-shell/plugins as local.<slug>.
Singleton {
  id: root

  property bool started: false
  property string localDir: Config.configDir + "/plugins"
  property var entries: []
  property var localPlugins: []
  property var pending: ({})
  property bool busy: false
  property bool saveError: false
  property string folderError: ""
  property int generation: 0
  property int openPanels: 0
  property bool effectiveWeather: true
  property bool effectiveUpdates: true
  property var localData: ({})
  property var nativeServices: ({})
  property var pluginPageComponent: null

  signal settingsRequested(string id)

  function requestNativeSettings(id: string): void {
    if (Plugins.isLocalId(id)) {
      root.settingsRequested(id);
    }
  }

  function syncPluginPages(): void {
    if (!root.pluginPageComponent) {
      return;
    }
    for (const page of SettingsPages.pages.slice()) {
      if (page && page.id.indexOf("plugin-") === 0) {
        const id = page.id.slice(7);
        if (!root.localPlugins.some(item => item && item.id === id &&
            root.isEnabled(item.id) &&
            Plugins.shouldRegisterSettingsPage(item))) {
          SettingsPages.unregister(page.id);
        }
      }
    }
    for (const item of root.localPlugins) {
      if (!root.isEnabled(item.id) || !Plugins.shouldRegisterSettingsPage(item)) {
        continue;
      }
      const pageId = "plugin-" + item.id;
      if (!SettingsPages.pages.some(page => page && page.id === pageId)) {
        SettingsPages.register(
          pageId,
          item.name,
          item.icon || "package",
          root.pluginPageComponent,
          "top"
        );
      }
    }
  }

  function nativeFor(id: string): var {
    return nativeServices[id] || null;
  }

  function syncNativePlugins(): void {
    const desired = localPlugins.filter(p => p && p.ok && p.kind === "qml" && root.isEnabled(p.id));
    const next = Object.assign({}, nativeServices);
    const errors = Object.assign({}, localErrors);
    for (const id in next) {
      if (!desired.some(p => p.id === id && p.version === next[id].pluginVersion)) {
        next[id].destroy();
        delete next[id];
      }
    }
    for (const p of desired) {
      if (next[p.id]) continue;
      const path = root.localDir + "/" + p.slug + "/Plugin.qml";
      const component = Qt.createComponent("file://" + path.split("/").map(encodeURIComponent).join("/"), Component.PreferSynchronous);
      if (component.status !== Component.Ready) {
        errors[p.id] = "native plugin load failed";
        console.warn("noir-shell: native plugin load failed", p.id, component.errorString());
        continue;
      }
      const properties = {
        pluginVersion: p.version, theme: Theme, configDir: Config.configDir
      };
      if (p.settingsFields) {
        properties.settings = PluginSettings.values(p.id);
      }
      const service = component.createObject(root, properties);
      if (!service) {
        errors[p.id] = "native plugin load failed";
        continue;
      }
      if (service.pluginHost !== undefined) {
        service.pluginHost = root;
      }
      next[p.id] = service;
      if (typeof service.settingsRequested === "function" ||
          service.settingsRequested !== undefined) {
        service.settingsRequested.connect(() => root.requestNativeSettings(p.id));
      }
      delete errors[p.id];
    }
    nativeServices = next;
    localErrors = errors;
  }
  property var localErrors: ({})
  property var localBusy: ({})
  property string invokeError: ""
  property double nowMs: Date.now()
  property var lastAttemptMs: ({})
  readonly property bool backgroundEnabled: localPlugins.some(p => p && p.ok && p.background && root.isEnabled(p.id))

  function countdown(id: string): string {
    const data = localData[id];
    return data && data.deadlineMs && !localErrors[id] ? Plugins.countdownText(data.deadlineMs, nowMs) : "";
  }

  function runsInBackground(id: string): bool {
    return localPlugins.some(p => p && p.id === id && p.ok && p.background && root.isEnabled(id));
  }

  readonly property var localEnabledIds: {
    const ids = [];
    for (let i = 0; i < localPlugins.length; i++) {
      const p = localPlugins[i];
      if (p && p.ok && root.isEnabled(p.id)) {
        ids.push(p.id);
      }
    }
    return ids;
  }
  readonly property var barEnabledIds: Plugins.barPluginIds(entries)
  readonly property var launcherMotion: Motion
  readonly property var launcherEnabledIds: Plugins.launcherPluginIds(entries)
  readonly property var launcherPlugins: launcherEnabledIds.map(id => {
    const entry = entryFor(id);
    return { id: id, name: entry.name, icon: entry.icon, surfaces: entry.surfaces,
      settings: entry.settings ? PluginSettings.values(id) : undefined };
  })
  readonly property var widgetEnabledIds: Plugins.widgetPluginIds(entries)
  // Every installed widget-surface plugin, enabled or not, for the
  // Widgets page gallery; placement only uses the enabled ones above.
  readonly property var allWidgetPlugins: entries.filter(entry => entry.source === "local" && entry.surfaces.indexOf("widgets") !== -1).map(entry => {
    const service = nativeFor(entry.id);
    return { id: entry.id, name: entry.name, icon: entry.icon, enabled: entry.enabled,
      available: entry.available, error: entry.error || localErrors[entry.id] || "",
      settings: entry.settings,
      hasWidget: service && service.widgetComponent !== undefined };
  })
  // Widget cards render the service widgetComponent; a widget-surface
  // plugin without one is listed but never placed (hasWidget false).
  readonly property var widgetPlugins: widgetEnabledIds.map(id => {
    const entry = entryFor(id);
    const service = nativeFor(id);
    return { id: id, name: entry.name, icon: entry.icon, surfaces: entry.surfaces,
      settings: entry.settings ? PluginSettings.values(id) : undefined,
      hasWidget: service && service.widgetComponent !== undefined };
  })
  property var launcherQueries: ({})

  function cancelLauncherQuery(id): void {
    const previous = launcherQueries[id];
    if (previous) {
      previous.cancelled = true;
      previous.running = false;
    }
  }

  function queryLauncher(id, query, limit, onResult): void {
    root.cancelLauncherQuery(id);
    runLauncher("query", id, { query: query, limit: limit }, onResult);
  }

  function activateLauncher(id, itemId, actionId, query, onResult): void {
    runLauncher("activate", id, { query: query, itemId: itemId, actionId: actionId }, result => {
      if (result && result.ok) {
        const service = root.nativeFor(id);
        if (service && typeof service.refresh === "function") {
          service.refresh();
        }
      }
      if (onResult) {
        onResult(result);
      }
    });
  }

  function runLauncher(kind, id, args, onResult): void {
    const plugin = launcherPlugins.find(item => item.id === id);
    if (!plugin) {
      onResult({ ok: false, error: "surface not enabled" });
      return;
    }
    args.settings = plugin.settings;
    const command = Plugins.launcherCommand(kind, Quickshell.shellDir + "/scripts/plugin-host.py",
      root.localDir + "/" + Plugins.slugFromId(id), args);
    if (!command) {
      onResult({ ok: false, error: "invalid request" });
      return;
    }
    const process = launcherRunner.createObject(root, {
      pluginId: id, requestKind: kind, command: command, callback: onResult
    });
    if (kind === "query") {
      launcherQueries[id] = process;
    }
    process.running = true;
  }

  Component {
    id: launcherRunner

    Process {
      id: runner
      required property string pluginId
      required property string requestKind
      required property var callback
      property bool cancelled: false
      stdout: StdioCollector { id: launcherOut }
      stderr: StdioCollector { id: launcherErr }

      onExited: exitCode => {
        if (root.launcherQueries[pluginId] === runner) {
          delete root.launcherQueries[pluginId];
        }
        if (!cancelled) {
          if (exitCode !== 0) {
            const error = launcherErr.text.trim().replace(/^error: /, "");
            callback({ ok: false, error: error || "failed" });
          } else {
            const result = requestKind === "query"
              ? Plugins.validateLauncherResponse(launcherOut.text)
              : Plugins.validateActivateResponse(launcherOut.text);
            callback(result.ok
              ? (requestKind === "query" ? { ok: true, items: result.value.items } : result.value)
              : { ok: false, error: result.error });
          }
        }
        runner.destroy();
      }
    }
  }

  IpcHandler {
    target: "plugins"
    function launcherList(): string {
      return JSON.stringify(root.launcherEnabledIds);
    }
  }

  readonly property bool showPluginsItem: root.barEnabledIds.length > 0
  readonly property var barItemsSingle: BarLayout.normalizeSingleLayout(Config.barItemsSingle, barEnabledIds)
  readonly property var barItemsFour: BarLayout.normalizeFourLayout(Config.barItemsFour, barEnabledIds)
  readonly property string versionsLabel: "1.0"

  function isEnabled(id: string): bool {
    if (id === "updates") {
      return Plugins.updatesEffective(Config.pluginsEnabled, Config.updatesEnabled);
    }
    return Plugins.effectiveEnabled(id, Config.pluginsEnabled, undefined);
  }

  function entryFor(id: string): var {
    for (let i = 0; i < entries.length; i++) {
      if (entries[i] && entries[i].id === id) {
        return entries[i];
      }
    }
    return null;
  }

  function iconFor(id: string): string {
    const entry = entryFor(id);
    return entry && entry.icon ? entry.icon : "";
  }

  function enabledPluginNames(): var {
    const names = [];
    for (let i = 0; i < localEnabledIds.length; i++) {
      const entry = entryFor(localEnabledIds[i]);
      names.push(entry && entry.name ? entry.name : localEnabledIds[i]);
    }
    return names;
  }

  function start(): void {
    if (started) {
      return;
    }
    started = true;
    console.log("noir-shell: plugins host started");
    refreshEntries();
    applyServices();
    rescan();
  }

  function refreshEntries(): void {
    const list = [
      { id: "weather", name: qsTr("Weather"), version: "1.0", icon: "", source: "builtin", enabled: root.isEnabled("weather"), available: true, error: "" },
      { id: "updates", name: qsTr("Updates"), version: "1.0", icon: "", source: "builtin", enabled: root.isEnabled("updates"), available: true, error: "" }
    ];
    for (let i = 0; i < localPlugins.length; i++) {
      const p = localPlugins[i];
      if (!p) {
        continue;
      }
      list.push({
        id: p.id,
        name: p.name || p.slug,
        version: p.version || "",
        icon: p.icon || "",
        surfaces: Plugins.manifestSurfaces(p),
        source: "local",
        enabled: root.isEnabled(p.id),
        available: p.ok,
        error: p.ok ? "" : p.error,
        settingsFields: p.settingsFields || null,
        settingsError: p.settingsError === true
      });
    }
    entries = Plugins.normalizeEntries(list);
    root.busy = Object.keys(pending).length > 0;
  }

  function setEnabled(id: string, value: bool): void {
    if (!Plugins.isPluginId(id) || typeof value !== "boolean") {
      return;
    }
    saveError = false;
    if (value && Plugins.isLocalId(id)) {
      const cleared = Object.assign({}, localErrors);
      delete cleared[id];
      localErrors = cleared;
    }
    if (!value && Plugins.isLocalId(id)) {
      cancelLocal(id);
      cancelLauncherQuery(id);
    }
    const next = Object.assign({}, pending);
    next[id] = value;
    pending = next;
    root.busy = true;
    Config.setKey(["plugins", "enabled", id], value);
    if (value && root.openPanels > 0 && Plugins.isLocalId(id)) {
      refreshLocal(id, "refresh");
    }
  }

  // Stop queued and in-flight work for one local plugin. Late results are
  // dropped through the generation bump; nothing is replayed.
  function cancelLocal(id: string): void {
    const attempts = Object.assign({}, lastAttemptMs);
    delete attempts[id];
    lastAttemptMs = attempts;
    const gen = Object.assign({}, localGen);
    gen[id] = (gen[id] || 0) + 1;
    localGen = gen;
    const kept = [];
    for (let i = 0; i < invokeQueue.length; i++) {
      if (!invokeQueue[i] || invokeQueue[i].id !== id) {
        kept.push(invokeQueue[i]);
      }
    }
    invokeQueue = kept;
    if (invokeRunning && invokePluginId === id) {
      invokeProcess.running = false;
    }
    const busy = Object.assign({}, localBusy);
    delete busy[id];
    localBusy = busy;
  }

  function cancelAllLocal(): void {
    invokeQueue = invokeQueue.filter(item => item && root.runsInBackground(item.id));
    if (invokeRunning && !root.runsInBackground(invokePluginId)) {
      cancelLocal(invokePluginId);
    }
  }

  function applyServices(): void {
    const weather = Plugins.effectiveEnabled("weather", Config.pluginsEnabled, undefined);
    const updates = Plugins.updatesEffective(Config.pluginsEnabled, Config.updatesEnabled);
    if (weather !== effectiveWeather) {
      effectiveWeather = weather;
    }
    if (updates !== effectiveUpdates) {
      effectiveUpdates = updates;
    }
    syncNativePlugins();
    syncPluginPages();
    refreshEntries();
  }

  function syncPending(): void {
    const enabled = Config.pluginsEnabled || {};
    const next = {};
    for (const key in pending) {
      if (enabled[key] !== pending[key]) {
        next[key] = pending[key];
      }
    }
    pending = next;
    root.busy = Object.keys(next).length > 0;
    if (Object.keys(next).length === 0) {
      saveError = false;
    }
    applyServices();
  }

  function openFolder(): void {
    if (folderProcess.running) {
      return;
    }
    folderError = "";
    folderProcess.command = ["xdg-open", root.localDir];
    folderProcess.running = true;
  }

  // --- Installed plugins ---

  function rescan(): void {
    if (discoverProcess.running) {
      return;
    }
    generation++;
    discoverProcess.command = ["python3", Quickshell.shellDir + "/scripts/plugin-host.py", "discover", "--dir", root.localDir, "--shell-dir", Quickshell.shellDir];
    discoverProcess.running = true;
  }

  function handleDiscover(text: string): void {
    let items = null;
    try {
      items = JSON.parse(text);
    } catch (e) {
      console.warn("noir-shell: plugins discover failed");
      refreshEntries();
      return;
    }
    const before = {};
    for (let i = 0; i < localPlugins.length; i++) {
      if (localPlugins[i]) {
        before[localPlugins[i].id] = localPlugins[i];
      }
    }
    const next = Array.isArray(items) ? items : [];
    const data = Object.assign({}, localData);
    const errors = Object.assign({}, localErrors);
    const changed = {};
    for (let j = 0; j < next.length; j++) {
      const item = next[j];
      if (item.settings !== undefined) {
        const parsedSettings = PluginSettingsLogic.parseSchema(item.settings);
        item.settingsError = !parsedSettings.ok;
        item.settingsFields = parsedSettings.ok ? parsedSettings.fields : null;
        if (parsedSettings.ok) {
          PluginSettings.syncPlugin(item.id, parsedSettings.fields);
          if (!item.ok) {
            PluginSettings.unregister(item.id);
          }
        } else {
          PluginSettings.unregister(item.id);
          console.warn("noir-shell: plugin " + item.id + " settings schema invalid");
        }
      } else {
        item.settingsError = false;
        item.settingsFields = null;
        PluginSettings.unregister(item.id);
      }
      const old = before[item.id];
      if (!old || old.version !== item.version || old.name !== item.name || old.ok !== item.ok) {
        delete data[item.id];
        if (!item.ok) {
          errors[item.id] = item.error || "unavailable";
        } else {
          delete errors[item.id];
        }
        changed[item.id] = true;
        const gen = Object.assign({}, localGen);
        gen[item.id] = (gen[item.id] || 0) + 1;
        localGen = gen;
      }
    }
    for (const id in before) {
      if (!next.some(item => item.id === id)) {
        delete data[id];
        delete errors[id];
        PluginSettings.unregister(id);
        changed[id] = true;
        const gen2 = Object.assign({}, localGen);
        gen2[id] = (gen2[id] || 0) + 1;
        localGen = gen2;
      }
    }
    const kept = [];
    for (let q = 0; q < invokeQueue.length; q++) {
      if (!invokeQueue[q] || !changed[invokeQueue[q].id]) {
        kept.push(invokeQueue[q]);
      }
    }
    invokeQueue = kept;
    if (invokeRunning && changed[invokePluginId]) {
      invokeProcess.running = false;
    }
    localPlugins = next;
    localData = data;
    localErrors = errors;
    syncNativePlugins();
    syncPluginPages();
    refreshEntries();
    for (let k = 0; k < next.length; k++) {
      if (next[k] && next[k].ok && root.isEnabled(next[k].id) && (root.openPanels > 0 || next[k].background)) {
        refreshLocal(next[k].id, "refresh");
      }
    }
  }

  property var localGen: ({})
  property var invokeQueue: []
  property bool invokeRunning: false
  property string invokePluginId: ""
  property string invokeAction: "refresh"
  property int invokeGen: 0

  function refreshLocal(id: string, action: string): void {
    if (!Plugins.isLocalId(id)) {
      return;
    }
    if (!root.isEnabled(id)) {
      return;
    }
    const entry = localPlugins.find(item => item && item.id === id);
    if (!entry || !entry.ok || entry.kind === "qml" || !Plugins.manifestSurfaces(entry).includes("bar")) {
      return;
    }
    const want = action === undefined ? "refresh" : action;
    if (want !== "refresh" && !Plugins.ACTION_ID_PATTERN.test(want)) {
      return;
    }
    for (let i = 0; i < invokeQueue.length; i++) {
      if (invokeQueue[i] && invokeQueue[i].id === id) {
        return;
      }
    }
    if (invokeRunning && invokePluginId === id) {
      return;
    }
    const queued = invokeQueue.slice();
    queued.push({ id: id, action: want, gen: localGen[id] || 0 });
    invokeQueue = queued;
    pumpInvoke();
  }

  function pumpInvoke(): void {
    if (invokeRunning || invokeQueue.length === 0) {
      return;
    }
    const head = invokeQueue[0];
    invokeQueue = invokeQueue.slice(1);
    if (!head || (localGen[head.id] || 0) !== head.gen) {
      pumpInvoke();
      return;
    }
    invokePluginId = head.id;
    invokeAction = head.action;
    invokeGen = localGen[head.id] || 0;
    const busy = Object.assign({}, localBusy);
    busy[head.id] = true;
    localBusy = busy;
    invokeError = "";
    const attempts = Object.assign({}, lastAttemptMs);
    attempts[head.id] = Date.now();
    lastAttemptMs = attempts;
    const slug = Plugins.slugFromId(head.id);
    const command = ["python3", Quickshell.shellDir + "/scripts/plugin-host.py",
      "invoke", "--dir", root.localDir + "/" + slug, "--action", head.action];
    const entry = root.entryFor(head.id);
    if (entry && entry.settings) {
      const settings = PluginSettings.values(head.id);
      const text = JSON.stringify(settings);
      if (text.length <= 4096) {
        command.push("--settings", text);
      }
    }
    invokeProcess.command = command;
    // Reserve the queue slot synchronously, before Process emits runningChanged.
    invokeRunning = true;
    invokeProcess.running = true;
  }

  function handleInvoke(text: string, exitCode: int): void {
    const id = invokePluginId;
    const gen = invokeGen;
    invokePluginId = "";
    const busy = Object.assign({}, localBusy);
    delete busy[id];
    localBusy = busy;
    if ((localGen[id] || 0) !== gen) {
      finishInvoke();
      return;
    }
    if (exitCode !== 0) {
      const errors = Object.assign({}, localErrors);
      errors[id] = "failed";
      localErrors = errors;
      finishInvoke();
      return;
    }
    const parsed = Plugins.validateAdapterResponse(text);
    if (!parsed.ok) {
      const errors2 = Object.assign({}, localErrors);
      errors2[id] = "invalid data";
      localErrors = errors2;
      finishInvoke();
      return;
    }
    nowMs = Date.now();
    const data = Object.assign({}, localData);
    data[id] = { title: parsed.title, detail: parsed.detail, actions: parsed.actions, deadlineMs: parsed.deadlineMs, durationMs: parsed.durationMs, remainingMs: parsed.remainingMs, ms: Date.now() };
    localData = data;
    const errors3 = Object.assign({}, localErrors);
    delete errors3[id];
    localErrors = errors3;
    finishInvoke();
  }

  function finishInvoke(): void {
    // Let the Process and collector finish their exit callbacks before reuse.
    Qt.callLater(() => {
      root.invokeRunning = false;
      root.pumpInvoke();
    });
  }

  // One refresh per enabled local plugin when a panel opens. Requests
  // deduplicate while one runs; closing the last panel keeps background work.
  function notePanelsChanged(): void {
    if (root.openPanels === 0) {
      return;
    }
    for (let i = 0; i < barEnabledIds.length; i++) {
      refreshLocal(barEnabledIds[i], "refresh");
    }
  }

  function pluginDirExists(): bool {
    return true;
  }

  StdioCollector {
    id: discoverOut
  }

  Process {
    id: discoverProcess
    stdout: discoverOut
    onExited: exitCode => {
      if (exitCode !== 0) {
        console.warn("noir-shell: plugins discover failed");
        root.refreshEntries();
        return;
      }
      root.handleDiscover(discoverOut.text);
    }
  }

  StdioCollector {
    id: invokeOut
  }

  Process {
    id: invokeProcess
    stdout: invokeOut
    running: false
    onExited: exitCode => root.handleInvoke(invokeOut.text, exitCode)
  }

  Timer {
    id: repeatTimer
    interval: 1000
    repeat: true
    running: root.started && (root.openPanels > 0 || root.backgroundEnabled)
    onTriggered: {
      const now = Date.now();
      root.nowMs = now;
      for (let i = 0; i < localPlugins.length; i++) {
        const p = localPlugins[i];
        if (!p || !p.ok || p.kind === "qml" || !root.isEnabled(p.id) || (!p.background && root.openPanels === 0)) {
          continue;
        }
        const period = (p.refreshSeconds >= 30 && p.refreshSeconds <= 3600) ? p.refreshSeconds * 1000 : 0;
        const cached = localData[p.id];
        if (localBusy[p.id]) {
          continue;
        }
        const expired = cached && cached.deadlineMs > 0 && cached.deadlineMs <= now && !root.localErrors[p.id];
        const lastAttempt = lastAttemptMs[p.id] || 0;
        if (expired || (period > 0 && now - lastAttempt >= period)) {
          root.refreshLocal(p.id, "refresh");
        }
      }
    }
  }

  Process {
    id: folderProcess
    onExited: exitCode => {
      if (exitCode !== 0) {
        root.folderError = "The folder could not be opened";
      } else {
        root.folderError = "";
      }
    }
  }

  Connections {
    target: Config
    function onSettingsChanged(): void {
      root.syncPending();
    }
    function onSaveFailed(): void {
      root.pending = {};
      root.busy = false;
      root.saveError = true;
      root.refreshEntries();
    }
    function onPluginsEnabledChanged(): void {
      root.syncPending();
    }
    function onUpdatesEnabledChanged(): void {
      root.applyServices();
    }
  }
}
