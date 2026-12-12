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
}
