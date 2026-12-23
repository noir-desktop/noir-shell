import QtQuick
import QtTest
import "../shell/lib/plugins.js" as Plugins
import "fixtures/plugin-surfaces.js" as SurfaceCases

TestCase {
  name: "PluginsLogic"

  function test_ids() {
    verify(Plugins.isPluginId("weather"));
    verify(Plugins.isPluginId("updates"));
    verify(Plugins.isPluginId("local.counter"));
    verify(!Plugins.isPluginId("local.Counter"));
    verify(!Plugins.isPluginId("local."));
    verify(!Plugins.isPluginId("weather "));
    verify(!Plugins.isPluginId("__proto__"));
    compare(Plugins.idFromSlug("counter"), "local.counter");
    compare(Plugins.idFromSlug("Counter"), null);
    compare(Plugins.slugFromId("local.counter"), "counter");
    compare(Plugins.slugFromId("weather"), null);
  }

  function test_parse_enabled() {
    var empty = Plugins.parsePluginsEnabled(undefined);
    verify(empty.valid);
    compare(Object.keys(empty.value).length, 0);
    var good = Plugins.parsePluginsEnabled({ weather: false, "local.counter": true });
    verify(good.valid);
    compare(good.good, undefined);
    compare(good.value.weather, false);
    compare(good.value["local.counter"], true);
    var unknown = Plugins.parsePluginsEnabled({ "local.gone": true });
    verify(unknown.valid);
    compare(unknown.value["local.gone"], true);
    var badId = Plugins.parsePluginsEnabled({ "../x": true });
    verify(!badId.valid);
    verify(!(".." in badId.value));
    var badType = Plugins.parsePluginsEnabled({ weather: "yes" });
    verify(!badType.valid);
    verify(!("weather" in badType.value));
    var badRoot = Plugins.parsePluginsEnabled([]);
    verify(!badRoot.valid);
  }

  function test_effective() {
    compare(Plugins.effectiveEnabled("weather", {}, undefined), true);
    compare(Plugins.effectiveEnabled("local.counter", {}, undefined), false);
    compare(Plugins.effectiveEnabled("weather", { weather: false }, true), false);
    compare(Plugins.effectiveEnabled("updates", {}, false), false);
    compare(Plugins.updatesEffective({}, false), false);
    compare(Plugins.updatesEffective({ updates: true }, false), true);
    compare(Plugins.updatesEffective({ updates: false }, true), false);
  }

  function test_surface_ids() {
    var entries = Plugins.normalizeEntries([
      { id: "local.old", source: "local", enabled: true },
      { id: "local.launcher", source: "local", enabled: true, surfaces: ["launcher"] },
      { id: "local.both", source: "local", enabled: true, surfaces: ["bar", "launcher"] },
      { id: "local.widget", source: "local", enabled: true, surfaces: ["widgets"] },
      { id: "local.disabled", source: "local", enabled: false, surfaces: ["launcher"] },
      { id: "local.unavailable", source: "local", enabled: true, available: false }
    ]);
    compare(entries[0].surfaces, ["bar"]);
    compare(entries[1].surfaces, ["bar"]);
    compare(Plugins.barPluginIds(entries), ["local.old", "local.both"]);
    compare(Plugins.launcherPluginIds(entries), ["local.launcher", "local.both"]);
    compare(Plugins.widgetPluginIds(entries), ["local.widget"]);
  }

  function test_widget_surfaces() {
    var adapter = { apiVersion: 1, id: "counter", name: "Counter", version: "1", icon: "package" };
    compare(Plugins.validateManifest(Object.assign({}, adapter, { surfaces: ["widgets"] }), "counter").error, "invalid surfaces");
    compare(Plugins.validateManifest(Object.assign({}, adapter, { surfaces: ["bar", "launcher", "widgets"] }), "counter").error, "invalid surfaces");
    var qmlBase = { apiVersion: 1, id: "widget", name: "Widget", version: "1", icon: "package", kind: "qml" };
    var only = Plugins.validateManifest(Object.assign({}, qmlBase, { surfaces: ["widgets"] }), "widget");
    verify(only.ok);
    var combo = Plugins.validateManifest(Object.assign({}, qmlBase, { surfaces: ["bar", "widgets"] }), "widget");
    verify(combo.ok);
    var launcherOnly = Plugins.validateManifest(Object.assign({}, qmlBase, { surfaces: ["launcher"] }), "widget");
    verify(launcherOnly.ok);
    var triple = Plugins.validateManifest(Object.assign({}, qmlBase, { surfaces: ["bar", "launcher", "widgets"] }), "widget");
    verify(triple.ok);
    compare(Plugins.validateManifest(Object.assign({}, qmlBase, { surfaces: ["bar", "bar", "widgets"] }), "widget").error, "invalid surfaces");
    compare(Plugins.validateManifest(Object.assign({}, qmlBase, { surfaces: ["bar", "launcher", "widgets", "bar"] }), "widget").error, "invalid surfaces");
  }

  function test_manifest() {
    var ok = Plugins.validateManifest({ apiVersion: 1, id: "counter", name: "Counter", version: "1.0", icon: "package" }, "counter");
    verify(ok.ok);
    var wrongDir = Plugins.validateManifest({ apiVersion: 1, id: "other", name: "Counter", version: "1.0", icon: "package" }, "counter");
    verify(!wrongDir.ok);
    var badVersion = Plugins.validateManifest({ apiVersion: 2, id: "counter", name: "Counter", version: "1.0", icon: "package" }, "counter");
    verify(!badVersion.ok);
    var badRefresh = Plugins.validateManifest({ apiVersion: 1, id: "counter", name: "Counter", version: "1.0", icon: "package", refreshSeconds: 5 }, "counter");
    verify(!badRefresh.ok);
    var goodRefresh = Plugins.validateManifest({ apiVersion: 1, id: "counter", name: "Counter", version: "1.0", icon: "package", refreshSeconds: 30 }, "counter");
    verify(goodRefresh.ok);
  }

  function test_surfaces() {
    var base = { apiVersion: 1, id: "counter", name: "Counter", version: "1", icon: "package" };
    for (var row of SurfaceCases.cases) {
      var raw = Object.assign({}, base, row[0]);
      var result = Plugins.validateManifest(raw, "counter");
      compare(result.error, row[2]);
      compare(result.ok, row[2] === "");
      if (result.ok) compare(Plugins.manifestSurfaces(raw), row[1]);
    }
  }

  function test_manifest_icon_required() {
    var base = { apiVersion: 1, id: "counter", name: "Counter", version: "1.0", icon: "package" };
    verify(Plugins.validateManifest(base, "counter").ok);
    var missing = { apiVersion: 1, id: "counter", name: "Counter", version: "1.0" };
    compare(Plugins.validateManifest(missing, "counter").error, "invalid icon");
    var empty = { apiVersion: 1, id: "counter", name: "Counter", version: "1.0", icon: "" };
    compare(Plugins.validateManifest(empty, "counter").error, "invalid icon");
    var spaced = { apiVersion: 1, id: "counter", name: "Counter", version: "1.0", icon: "my icon" };
    compare(Plugins.validateManifest(spaced, "counter").error, "invalid icon");
    var upper = { apiVersion: 1, id: "counter", name: "Counter", version: "1.0", icon: "Package" };
    compare(Plugins.validateManifest(upper, "counter").error, "invalid icon");
    var kebab = { apiVersion: 1, id: "counter", name: "Counter", version: "1.0", icon: "cloud-sun" };
    verify(Plugins.validateManifest(kebab, "counter").ok);
  }

  function test_reserved_plugin_settings_ids() {
    verify(!Plugins.validateManifest({ apiVersion: 1, id: "config", name: "Config", version: "1.0", icon: "package" }, "config").ok);
    verify(!Plugins.validateManifest({ apiVersion: 1, id: "plugins", name: "Plugins", version: "1.0", icon: "package" }, "plugins").ok);
    verify(!Plugins.validateManifest({ apiVersion: 1, id: "themes", name: "Themes", version: "1.0", icon: "package" }, "themes").ok);
  }

  function test_launcher_command() {
    compare(Plugins.launcherCommand("query", "/host", "/plugin", { query: "hello", limit: 8 }),
      ["python3", "/host", "launcher-query", "--dir", "/plugin", "--query", "hello", "--limit", "8"]);
    compare(Plugins.launcherCommand("activate", "/host", "/plugin", { query: "", itemId: "x", actionId: "open" }),
      ["python3", "/host", "launcher-activate", "--dir", "/plugin", "--query", "", "--item-id", "x", "--action-id", "open"]);
    compare(Plugins.launcherCommand("query", "/host", "/plugin", { query: "x".repeat(201), limit: 8 }), null);
    compare(Plugins.launcherCommand("query", "/host", "/plugin", { query: "", limit: 0 }), null);
    compare(Plugins.launcherCommand("query", "/host", "/plugin", { query: "", limit: 51 }), null);
    compare(Plugins.launcherCommand("activate", "/host", "/plugin", { query: "", itemId: "x", actionId: "../bad" }), null);
  }

  function test_launcher_response() {
    var item = { id: "x", title: "Title", actions: [{ id: "open", label: "Open" }] };
    var good = Plugins.validateLauncherResponse({ items: [item], extra: true });
    verify(good.ok);
    compare(good.value.items[0], item);
    compare(good.value.extra, undefined);
    verify(Plugins.validateLauncherResponse({ items: [{ id: "info", title: "No results", actions: [] }] }).ok);
    compare(Plugins.validateLauncherResponse({ items: [item, item] }).error, "duplicate item id");
    compare(Plugins.validateLauncherResponse({ items: {} }).error, "invalid response");
    compare(Plugins.validateLauncherResponse({ items: Array.from({ length: 51 }, (_, i) => Object.assign({}, item, { id: String(i) })) }).error, "too many items");
    compare(Plugins.validateLauncherResponse({ items: [Object.assign({}, item, { id: "x".repeat(129) })] }).error, "invalid item");
    compare(Plugins.validateLauncherResponse({ items: [Object.assign({}, item, { title: "bad\n" })] }).error, "invalid item");
    compare(Plugins.validateLauncherResponse({ items: [Object.assign({}, item, { actions: Array(5).fill(item.actions[0]) })] }).error, "too many actions");
    compare(Plugins.validateLauncherResponse({ items: [Object.assign({}, item, { icon: "../bad" })] }).error, "invalid item");
    compare(Plugins.validateLauncherResponse({ items: [Object.assign({}, item, { title: "" })] }).error, "invalid item");
    compare(Plugins.validateLauncherResponse({ items: [Object.assign({}, item, { actions: [1] })] }).error, "invalid action");
    for (var flag of ["primary", "destructive"]) {
      var first = { id: "open", label: "Open" };
      var second = { id: "delete", label: "Delete" };
      first[flag] = true;
      second[flag] = true;
      compare(Plugins.validateLauncherResponse({ items: [Object.assign({}, item, { actions: [first, second] })] }).error, "multiple " + flag + " actions");
    }
    compare(Plugins.validateActivateResponse({ ok: true }).value, { ok: true, close: true });
    compare(Plugins.validateActivateResponse({ ok: false, close: false, message: "nope" }).value, { ok: false, close: false, message: "nope" });
    verify(!Plugins.validateActivateResponse({ ok: "true" }).ok);
  }

  function test_response() {
    var good = Plugins.validateAdapterResponse({ title: "Count 1", actions: [{ id: "increment", label: "Increment" }] });
    verify(good.ok);
    compare(good.title, "Count 1");
    compare(good.actions.length, 1);
    verify(!Plugins.validateAdapterResponse({ title: "" }).ok);
    verify(!Plugins.validateAdapterResponse({ title: "ok", actions: [{ id: "refresh", label: "R" }] }).ok);
    verify(!Plugins.validateAdapterResponse({ title: "ok", actions: [{ id: "increment", label: "R" }, { id: "increment", label: "S" }] }).ok);
    verify(!Plugins.validateAdapterResponse('not json').ok);
    verify(!Plugins.validateAdapterResponse({ title: "ok\nhack" }).ok);
  }

  function test_countdown() {
    var parsed = Plugins.validateAdapterResponse({ title: "Focus", deadlineMs: 61000 });
    verify(parsed.ok);
    compare(parsed.deadlineMs, 61000);
    compare(Plugins.countdownText(61000, 0), "01:01");
    compare(Plugins.countdownText(61000, 60999), "00:01");
    compare(Plugins.countdownText(61000, 62000), "00:00");
    verify(!Plugins.validateAdapterResponse({ title: "Focus", deadlineMs: -1 }).ok);
    verify(!Plugins.validateAdapterResponse({ title: "Focus", deadlineMs: "61000" }).ok);
  }

  function test_countdown_progress() {
    const running = Plugins.validateAdapterResponse({ title: "Countdown", deadlineMs: 61000, durationMs: 60000, remainingMs: 60000 });
    verify(running.ok);
    compare(running.durationMs, 60000);
    compare(Plugins.countdownProgress(running, 31000), 0.5);
    compare(Plugins.countdownProgress(running, 0), 1);
    compare(Plugins.countdownProgress(running, 62000), 0);
    const paused = Plugins.validateAdapterResponse({ title: "Countdown", durationMs: 60000, remainingMs: 15000 });
    compare(Plugins.countdownProgress(paused, 100000), 0.25);
    compare(Plugins.countdownRemaining(paused, 100000), 15000);
    verify(!Plugins.validateAdapterResponse({ title: "Countdown", durationMs: 0, remainingMs: 0 }).ok);
    verify(!Plugins.validateAdapterResponse({ title: "Countdown", durationMs: 60000, remainingMs: 60001 }).ok);
    verify(!Plugins.validateAdapterResponse({ title: "Countdown", durationMs: 60000 }).ok);
    verify(!Plugins.validateAdapterResponse({ title: "Countdown", remainingMs: 30000 }).ok);
  }

  function test_placement() {
    var single = { leading: ["launcher"], center: ["clock"], trailing: ["settings", "session"] };
    var at = Plugins.pluginsBarPlacement(single, null, "single");
    compare(at.group, "trailing");
    compare(at.index, 0);
    var withPlugins = { leading: [], center: [], trailing: ["plugins", "settings"] };
    var kept = Plugins.pluginsBarPlacement(withPlugins, null, "single");
    compare(kept.index, 0);
  }

  function test_entries_keep_saved_order() {
    var entries = Plugins.normalizeEntries([{ id: "updates", source: "builtin", enabled: false }]);
    compare(entries[0].id, "weather");
    compare(entries[1].id, "updates");
    compare(entries[1].enabled, false);
  }

  function test_entries_keep_icon() {
    var entries = Plugins.normalizeEntries([{ id: "local.counter", name: "Counter", version: "1.0", icon: "package", source: "local", enabled: true }]);
    var found = null;
    for (var i = 0; i < entries.length; i++) {
      if (entries[i].id === "local.counter") {
        found = entries[i];
      }
    }
    verify(found !== null);
    compare(found.icon, "package");
  }

  function test_is_configurable() {
    verify(!Plugins.isConfigurable(null));
    verify(!Plugins.isConfigurable({ ok: true, settingsFields: null, surfaces: ["bar"] }));
    verify(!Plugins.isConfigurable({ ok: true, settingsFields: [], surfaces: ["bar"] }));
    verify(!Plugins.isConfigurable({ ok: true, settings: null, surfaces: ["launcher"] }));
    verify(Plugins.isConfigurable({ ok: false, settingsFields: [{}], surfaces: ["bar"] }));
    verify(Plugins.isConfigurable({ ok: true, settingsFields: [{}], surfaces: ["bar"] }));
    verify(Plugins.isConfigurable({ ok: true, settingsFields: [{}], surfaces: ["bar", "launcher"] }));
    verify(Plugins.isConfigurable({ ok: true, settingsFields: null, surfaces: ["widgets"] }));
    verify(Plugins.isConfigurable({ ok: true, settings: [{}], surfaces: ["bar"] }));
  }
}
