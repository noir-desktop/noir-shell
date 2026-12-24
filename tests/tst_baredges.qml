import QtQuick
import QtTest
import "../shell/lib/baredges.js" as BarEdges

TestCase {
  name: "BarEdges"

  function test_modes() {
    compare(BarEdges.EDGE_MODES, ["hidden", "visible", "auto-hide"]);
    verify(BarEdges.isEdgeMode("visible"));
    verify(BarEdges.isEdgeMode("auto-hide"));
    verify(!BarEdges.isEdgeMode("always"));
    verify(!BarEdges.isEdgeMode(1));
    verify(!BarEdges.isEdgeMode(null));
  }

  function test_default_edges() {
    var edges = BarEdges.defaultEdges("bottom");
    compare(edges, { top: "hidden", bottom: "visible", left: "hidden", right: "hidden" });
    var topEdges = BarEdges.defaultEdges("top");
    compare(topEdges.top, "visible");
    compare(topEdges.bottom, "hidden");
  }

  function test_legacy_edges() {
    var four = BarEdges.legacyEdges("four", "bottom");
    compare(four, { top: "visible", bottom: "visible", left: "visible", right: "visible" });
    var single = BarEdges.legacyEdges("single", "top");
    compare(single, { top: "visible", bottom: "hidden", left: "hidden", right: "hidden" });
  }

  function test_normalize_edges_defaults_to_legacy() {
    var legacy = BarEdges.legacyEdges("four", "bottom");
    var result = BarEdges.normalizeEdges(undefined, legacy);
    compare(result.value, { top: "visible", bottom: "visible", left: "visible", right: "visible" });
    verify(result.valid);
  }

  function test_normalize_edges_new_key_wins_per_edge() {
    var legacy = BarEdges.legacyEdges("four", "bottom");
    var result = BarEdges.normalizeEdges({ top: { mode: "auto-hide" } }, legacy);
    compare(result.value.top, "auto-hide");
    compare(result.value.bottom, "visible");
    verify(result.valid);
  }

  function test_normalize_edges_invalid_mode_falls_back() {
    var legacy = BarEdges.legacyEdges("single", "bottom");
    for (const mode of ["always", 1, null]) {
      const result = BarEdges.normalizeEdges({ top: { mode: mode } }, legacy);
      compare(result.value.top, "hidden");
      compare(result.value.bottom, "visible");
      verify(!result.valid);
    }
  }

  function test_normalize_edges_bad_shape_ignored() {
    var legacy = BarEdges.legacyEdges("single", "bottom");
    var missing = BarEdges.normalizeEdges({ top: {} }, legacy);
    compare(missing.value.top, "hidden");
    verify(missing.valid);
    var unknown = BarEdges.normalizeEdges({ diagonal: { mode: "visible" } }, legacy);
    compare(unknown.value.bottom, "visible");
    verify(unknown.valid);
    var notObject = BarEdges.normalizeEdges("visible", legacy);
    compare(notObject.value.bottom, "visible");
    verify(!notObject.valid);
  }

  function test_normalize_monitors() {
    var empty = BarEdges.normalizeMonitors(undefined);
    compare(empty.value, []);
    verify(empty.valid);
    var one = BarEdges.normalizeMonitors(["DP-1"]);
    compare(one.value, ["DP-1"]);
    verify(one.valid);
    for (const raw of ["DP-1", [""], [42], ""]) {
      const result = BarEdges.normalizeMonitors(raw);
      compare(result.value, []);
      verify(!result.valid);
    }
  }

  function test_visible_edges() {
    var edges = { top: "visible", bottom: "auto-hide", left: "visible", right: "hidden" };
    compare(BarEdges.visibleEdges(edges, "edge"), ["top", "bottom", "left"]);
    compare(BarEdges.visibleEdges(edges, "floating"), ["top"]);
    compare(BarEdges.autoHideEdges(edges), ["bottom"]);
    var allHidden = { top: "hidden", bottom: "hidden", left: "hidden", right: "hidden" };
    compare(BarEdges.visibleEdges(allHidden, "floating"), []);
  }
}
