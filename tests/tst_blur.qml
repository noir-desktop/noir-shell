import QtQuick
import QtTest
import "../shell/lib/blur.js" as BlurLogic

TestCase {
  name: "BlurLogic"

  function test_backend_of_defaults_to_region() {
    compare(BlurLogic.backendOf(undefined), "region");
    compare(BlurLogic.backendOf(null), "region");
    compare(BlurLogic.backendOf(""), "region");
    compare(BlurLogic.backendOf("unknown"), "region");
    compare(BlurLogic.backendOf(42), "region");
    compare(BlurLogic.backendOf("region"), "region");
    compare(BlurLogic.backendOf("rule"), "rule");
  }

  function test_uses_region() {
    compare(BlurLogic.usesRegion(true, "region"), true);
    compare(BlurLogic.usesRegion(true, "unknown"), true);
    compare(BlurLogic.usesRegion(false, "region"), false);
    compare(BlurLogic.usesRegion(true, "rule"), false);
    compare(BlurLogic.usesRegion(false, "rule"), false);
  }

  function test_namespace_for() {
    compare(BlurLogic.namespaceFor("noir-shell-bar", true, "rule"), "noir-shell-bar");
    compare(BlurLogic.namespaceFor("noir-shell-bar", false, "rule"), "noir-shell-bar-noblur");
    compare(BlurLogic.namespaceFor("noir-shell-bar", true, "region"), "noir-shell-bar-noblur");
    compare(BlurLogic.namespaceFor("noir-shell-bar", false, "region"), "noir-shell-bar-noblur");
    compare(BlurLogic.namespaceFor("noir-shell-settings-window", true, "rule"), "noir-shell-settings-window");
    compare(BlurLogic.namespaceFor("noir-shell-settings-window", true, "region"), "noir-shell-settings-window-noblur");
  }

  function test_clamp_radius() {
    compare(BlurLogic.clampRadius(26, 200, 100), 26);
    compare(BlurLogic.clampRadius(26, 40, 100), 20);
    compare(BlurLogic.clampRadius(26, 100, 31), 15);
    compare(BlurLogic.clampRadius(-5, 100, 100), 0);
    compare(BlurLogic.clampRadius(10, 0, 100), 0);
    compare(BlurLogic.clampRadius(10, 100, -1), 0);
    compare(BlurLogic.clampRadius(12.7, 100, 100), 12);
    compare(BlurLogic.clampRadius(NaN, 100, 100), 0);
  }
}
