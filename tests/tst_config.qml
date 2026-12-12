import QtQuick
import QtTest
import "../shell/lib/config.js" as ConfigModule

// Unit tests for bar.height parsing (no compositor needed).
TestCase {
  name: "ConfigParseHeight"

  function test_empty_returns_default() {
    compare(ConfigModule.parseHeight(""), ConfigModule.DEFAULT_HEIGHT);
  }

  function test_empty_object_returns_default() {
    compare(ConfigModule.parseHeight("{}"), 34);
  }

  function test_valid_height() {
    compare(ConfigModule.parseHeight('{"bar":{"height":48}}'), 48);
  }

  function test_boundaries_accepted() {
    compare(ConfigModule.parseHeight('{"bar":{"height":16}}'), 16);
    compare(ConfigModule.parseHeight('{"bar":{"height":120}}'), 120);
  }

  function test_invalid_json_returns_default() {
    compare(ConfigModule.parseHeight("not json"), 34);
  }

  function test_string_height_returns_default() {
    compare(ConfigModule.parseHeight('{"bar":{"height":"48"}}'), 34);
  }

  function test_float_height_returns_default() {
    compare(ConfigModule.parseHeight('{"bar":{"height":40.5}}'), 34);
  }

  function test_below_min_returns_default() {
    compare(ConfigModule.parseHeight('{"bar":{"height":15}}'), 34);
    compare(ConfigModule.parseHeight('{"bar":{"height":0}}'), 34);
  }

  function test_above_max_returns_default() {
    compare(ConfigModule.parseHeight('{"bar":{"height":121}}'), 34);
  }

  function test_array_or_null_returns_default() {
    compare(ConfigModule.parseHeight("[]"), 34);
    compare(ConfigModule.parseHeight("null"), 34);
  }

  function test_missing_bar_returns_default() {
    compare(ConfigModule.parseHeight('{"other":1}'), 34);
  }

  function test_parse_config_absent_height_is_valid() {
    var emptyObj = ConfigModule.parseConfig("{}");
    compare(emptyObj.height, 34);
    compare(emptyObj.valid, true);

    var missingHeight = ConfigModule.parseConfig('{"bar":{}}');
    compare(missingHeight.height, 34);
    compare(missingHeight.valid, true);

    var otherKey = ConfigModule.parseConfig('{"other":1}');
    compare(otherKey.height, 34);
    compare(otherKey.valid, true);
  }

  function test_parse_config_invalid_input_is_not_valid() {
    var badJson = ConfigModule.parseConfig("not json");
    compare(badJson.height, 34);
    compare(badJson.valid, false);

    var outOfRange = ConfigModule.parseConfig('{"bar":{"height":200}}');
    compare(outOfRange.height, 34);
    compare(outOfRange.valid, false);

    var wrongType = ConfigModule.parseConfig('{"bar":{"height":"48"}}');
    compare(wrongType.height, 34);
    compare(wrongType.valid, false);

    var rootArray = ConfigModule.parseConfig("[]");
    compare(rootArray.height, 34);
    compare(rootArray.valid, false);
  }

  function test_theme_defaults() {
    for (const input of [undefined, "", "{}"]) {
      const result = ConfigModule.parseConfig(input);
      compare(result.theme, "noir");
      verify(result.themeValid);
    }
  }

  function test_valid_theme() {
    const result = ConfigModule.parseConfig('{"theme":"noir-light","bar":{"height":200}}');
    compare(result.theme, "noir-light");
    verify(result.themeValid);
    verify(!result.valid);
  }

  function test_invalid_theme_preserves_height() {
    for (const theme of ["../secret", "a/b", "", "Noir", 3, "a".repeat(65), "noir\n"]) {
      const result = ConfigModule.parseConfig(JSON.stringify({ theme, bar: { height: 48 } }));
      compare(result.height, 48);
      compare(result.theme, "noir");
      verify(!result.themeValid);
      verify(!result.valid);
    }
    verify(!ConfigModule.parseConfig("{").themeValid);
  }
}
