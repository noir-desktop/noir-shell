import QtQuick
import QtTest
import "../shell/lib/pluginsettings.js" as PluginSettings

TestCase {
  name: "PluginSettingsLogic"

  function booleanSchema() {
    return [{key: "enabled", type: "boolean", label: "Enabled", description: "Toggle", default: false}];
  }

  function test_parse_schema_normalizes_fields() {
    const result = PluginSettings.parseSchema([
      {key: "name", type: "string", label: "Name", default: "Counter", maxLength: 20},
      {key: "mode", type: "enum", label: "Mode", default: "fast", options: [
        {value: "fast", label: "Fast"}, {value: "slow", label: "Slow"}
      ]}
    ]);
    verify(result.ok);
    compare(result.fields[0].maxLength, 20);
    compare(result.fields[1].options.length, 2);
  }

  function test_parse_schema_rejects_invalid_rules() {
    verify(!PluginSettings.parseSchema(null).ok);
    verify(!PluginSettings.parseSchema([{key: "bad key", type: "boolean", label: "Bad", default: false}]).ok);
    verify(!PluginSettings.parseSchema([{key: "n", type: "integer", label: "N", default: 5}]).ok);
    verify(!PluginSettings.parseSchema([{key: "n", type: "integer", label: "N", default: 11, min: 0, max: 10}]).ok);
    verify(!PluginSettings.parseSchema([{key: "m", type: "enum", label: "Mode", default: "x", options: [{value: "a", label: "A"}]}]).ok);
  }

  function test_resolve_values_uses_file_or_defaults() {
    const fields = booleanSchema();
    compare(PluginSettings.resolveValues(fields, "").valid, true);
    compare(PluginSettings.resolveValues(fields, "").values.enabled, false);
    const resolved = PluginSettings.resolveValues(fields, '{"enabled":true,"unknown":3}');
    compare(resolved.valid, true);
    compare(resolved.values.enabled, true);
    compare(PluginSettings.resolveValues(fields, "not json").valid, false);
  }

  function test_set_value_preserves_unknown_keys_and_rejects_bad_values() {
    const fields = booleanSchema();
    const result = PluginSettings.setValue('{"enabled":false,"unknown":3}', fields, "enabled", true);
    verify(result.ok);
    verify(JSON.parse(result.text).enabled);
    verify(JSON.parse(result.text).unknown === 3);
    verify(!PluginSettings.setValue("not json", fields, "enabled", true).ok);
    verify(!PluginSettings.setValue("{}", fields, "missing", true).ok);
  }

  function test_defaults_text_and_settings_path() {
    const fields = booleanSchema();
    const result = PluginSettings.defaultsText('{"unknown":3}', fields);
    verify(result.ok);
    compare(JSON.parse(result.text).enabled, false);
    compare(JSON.parse(result.text).unknown, 3);
    compare(PluginSettings.settingsPath("/tmp/noir", "ai-usage"), "/tmp/noir/ai-usage.json");
  }
}
