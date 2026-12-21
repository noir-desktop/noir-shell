import QtQuick
import QtTest
import "../shell/lib/visualizer.js" as Visualizer

// Unit tests for the Cava frame parser, bin grouping and visualizer config.
// Pure logic, no Cava, PipeWire or audio needed.
TestCase {
  name: "VisualizerLogic"

  function test_parse_valid_frame() {
    const line = "0;100;250;500;750;1000;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0";
    const frame = Visualizer.parseFrame(line);
    verify(frame !== null);
    compare(frame.length, 24);
    compare(frame[0], 0);
    compare(frame[5], 1);
    verify(Math.abs(frame[3] - 0.5) < 0.0001);
  }

  function test_parse_valid_frame_trailing_semicolon() {
    const line = "0;100;250;500;750;1000;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;";
    const frame = Visualizer.parseFrame(line);
    verify(frame !== null);
    compare(frame.length, 24);
    compare(frame[5], 1);
  }

  function test_parse_rejects_bad_shapes() {
    verify(Visualizer.parseFrame("") === null);
    verify(Visualizer.parseFrame(null) === null);
    verify(Visualizer.parseFrame(undefined) === null);
    verify(Visualizer.parseFrame(42) === null);
    // 23 bands.
    verify(Visualizer.parseFrame("0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0") === null);
    // 25 bands.
    verify(Visualizer.parseFrame("0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0") === null);
    // Double trailing semicolon.
    verify(Visualizer.parseFrame("0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;;") === null);
    // Out of range value.
    verify(Visualizer.parseFrame("0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;1001") === null);
    // Negative and non-numeric tokens.
    verify(Visualizer.parseFrame("0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;-1") === null);
    verify(Visualizer.parseFrame("0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;x") === null);
    verify(Visualizer.parseFrame("0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;") === null);
    // Leading/trailing whitespace is not part of the raw contract.
    verify(Visualizer.parseFrame(" 0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0;0") === null);
  }

  function test_parse_rejects_long_lines_before_splitting() {
    // 24 values of 1000 with trailing semicolon is exactly 120 chars.
    let ok = "";
    for (let i = 0; i < 24; i++) {
      ok += "1000;";
    }
    compare(ok.length, 120);
    verify(Visualizer.parseFrame(ok) !== null);
    // One extra char exceeds the cap.
    verify(Visualizer.parseFrame(ok + "0") === null);
    verify(Visualizer.parseFrame(" " + ok) === null);
  }

  function test_group_peaks_takes_max_of_four() {
    const frame = [0, 0.1, 0.2, 0.3, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0.5];
    const bars = Visualizer.groupPeaks(frame);
    compare(bars.length, 6);
    verify(Math.abs(bars[0] - 0.3) < 0.0001);
    compare(bars[1], 1);
    compare(bars[2], 0);
    verify(Math.abs(bars[5] - 0.5) < 0.0001);
  }

  function test_group_peaks_rejects_bad_input() {
    verify(Visualizer.groupPeaks(null) === null);
    verify(Visualizer.groupPeaks([]) === null);
    verify(Visualizer.groupPeaks([0, 1]) === null);
  }

  function test_apply_intensity_scales_and_clamps() {
    const out = Visualizer.applyIntensity([0.5, 1, 0], 100);
    verify(Math.abs(out[0] - 0.5) < 0.0001);
    compare(out[1], 1);
    compare(out[2], 0);
    const doubled = Visualizer.applyIntensity([0.5, 0.6], 200);
    compare(doubled[0], 1);
    compare(doubled[1], 1);
    const halved = Visualizer.applyIntensity([0.5], 50);
    verify(Math.abs(halved[0] - 0.25) < 0.0001);
  }

  function test_intensity_validation() {
    verify(Visualizer.isValidIntensity(100));
    verify(Visualizer.isValidIntensity(50));
    verify(Visualizer.isValidIntensity(200));
    verify(!Visualizer.isValidIntensity(49));
    verify(!Visualizer.isValidIntensity(201));
    verify(!Visualizer.isValidIntensity(55));
    verify(!Visualizer.isValidIntensity(105));
    verify(!Visualizer.isValidIntensity("100"));
    verify(!Visualizer.isValidIntensity(null));
    verify(!Visualizer.isValidIntensity(undefined));
    verify(!Visualizer.isValidIntensity(100.5));
  }

  function test_parse_visualizer_defaults() {
    for (const input of [undefined, null, "x", 42, []]) {
      const parsed = Visualizer.parseVisualizer(input);
      compare(parsed.enabled, false);
      compare(parsed.bar, true);
      compare(parsed.panel, true);
      compare(parsed.intensity, 100);
    }
    const empty = Visualizer.parseVisualizer({});
    compare(empty.enabled, false);
    compare(empty.bar, true);
    compare(empty.panel, true);
    compare(empty.intensity, 100);
  }

  function test_parse_visualizer_valid() {
    const parsed = Visualizer.parseVisualizer({ enabled: true, bar: false, panel: true, intensity: 150 });
    compare(parsed.enabled, true);
    compare(parsed.bar, false);
    compare(parsed.panel, true);
    compare(parsed.intensity, 150);
    compare(parsed.color, "accent");
    compare(parsed.shape, "bars");
  }

  function test_parse_visualizer_style_valid() {
    const parsed = Visualizer.parseVisualizer({ color: "foreground", shape: "line" });
    compare(parsed.color, "foreground");
    compare(parsed.shape, "line");
    compare(Visualizer.parseVisualizer({ color: "secondary" }).color, "secondary");
  }

  function test_parse_visualizer_style_invalid_falls_back() {
    for (const viz of [{ color: "red" }, { color: "" }, { color: 42 }, { color: null },
                       { shape: "dots" }, { shape: "" }, { shape: 7 }, { shape: null }]) {
      const parsed = Visualizer.parseVisualizer(viz);
      compare(parsed.color, "accent");
      compare(parsed.shape, "bars");
    }
  }

  function test_visualizer_style_validation() {
    verify(Visualizer.isValidVisualizerColor("accent"));
    verify(Visualizer.isValidVisualizerColor("secondary"));
    verify(Visualizer.isValidVisualizerColor("foreground"));
    verify(!Visualizer.isValidVisualizerColor("red"));
    verify(!Visualizer.isValidVisualizerColor(""));
    verify(!Visualizer.isValidVisualizerColor(42));
    verify(!Visualizer.isValidVisualizerColor(null));
    verify(Visualizer.isValidVisualizerShape("bars"));
    verify(Visualizer.isValidVisualizerShape("line"));
    verify(!Visualizer.isValidVisualizerShape("dots"));
    verify(!Visualizer.isValidVisualizerShape(""));
    verify(!Visualizer.isValidVisualizerShape(7));
    verify(!Visualizer.isValidVisualizerShape(null));
  }

  function test_parse_visualizer_invalid_fields_fall_back() {
    const parsed = Visualizer.parseVisualizer({ enabled: "yes", bar: 1, panel: null, intensity: 55 });
    compare(parsed.enabled, false);
    compare(parsed.bar, true);
    compare(parsed.panel, true);
    compare(parsed.intensity, 100);
  }

  function test_parse_visualizer_widget_defaults_on() {
    compare(Visualizer.parseVisualizer(undefined).widget, true);
    compare(Visualizer.parseVisualizer({}).widget, true);
    compare(Visualizer.parseVisualizer({ widget: false }).widget, false);
    compare(Visualizer.parseVisualizer({ widget: "yes" }).widget, true);
  }

  function test_placement_eligibility() {
    verify(Visualizer.placementEligible(true, true, true, 1, true));
    verify(!Visualizer.placementEligible(false, true, true, 1, true));
    verify(!Visualizer.placementEligible("yes", true, true, 1, true));
    verify(!Visualizer.placementEligible(true, false, true, 1, true));
    verify(!Visualizer.placementEligible(true, true, false, 1, true));
    verify(!Visualizer.placementEligible(true, true, true, 0, true));
    verify(!Visualizer.placementEligible(true, true, true, -1, true));
    verify(!Visualizer.placementEligible(true, true, true, "1", true));
    verify(!Visualizer.placementEligible(true, true, true, 1, false));
    verify(!Visualizer.placementEligible(true, true, true, NaN, true));
  }

  function test_surface_visible_needs_eligible_frame() {
    verify(Visualizer.surfaceVisible(true, true));
    verify(!Visualizer.surfaceVisible(true, false));
    verify(!Visualizer.surfaceVisible(false, true));
    verify(!Visualizer.surfaceVisible(false, false));
    verify(!Visualizer.surfaceVisible(1, 1));
    verify(!Visualizer.surfaceVisible(undefined, undefined));
  }

  function test_frames_equal() {
    verify(Visualizer.framesEqual(null, null));
    verify(!Visualizer.framesEqual([0.5], null));
    verify(!Visualizer.framesEqual(null, [0.5]));
    verify(Visualizer.framesEqual([0.1, 0.2], [0.1, 0.2]));
    verify(!Visualizer.framesEqual([0.1, 0.2], [0.1, 0.3]));
    verify(!Visualizer.framesEqual([0.1], [0.1, 0.2]));
  }
}
