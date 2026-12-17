import QtQuick
import QtTest
import "../shell/lib/plugins.js" as Plugins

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

  function test_manifest() {
    var ok = Plugins.validateManifest({ apiVersion: 1, id: "counter", name: "Counter", version: "1.0" }, "counter");
    verify(ok.ok);
    var wrongDir = Plugins.validateManifest({ apiVersion: 1, id: "other", name: "Counter", version: "1.0" }, "counter");
    verify(!wrongDir.ok);
    var badVersion = Plugins.validateManifest({ apiVersion: 2, id: "counter", name: "Counter", version: "1.0" }, "counter");
    verify(!badVersion.ok);
    var badRefresh = Plugins.validateManifest({ apiVersion: 1, id: "counter", name: "Counter", version: "1.0", refreshSeconds: 5 }, "counter");
    verify(!badRefresh.ok);
    var goodRefresh = Plugins.validateManifest({ apiVersion: 1, id: "counter", name: "Counter", version: "1.0", refreshSeconds: 30 }, "counter");
    verify(goodRefresh.ok);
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
}
