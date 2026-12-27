import QtQuick
import QtTest
import "../shell/lib/barvisibility.js" as BarVisibility

TestCase {
  name: "BarVisibility"

  function test_fullscreen_outputs_lists_each_output_once_in_order() {
    const entries = [
      { fullscreen: true, minimized: false, screens: ["DP-1", "HDMI-A-1"] },
      { fullscreen: true, minimized: false, screens: ["DP-1"] },
      { fullscreen: true, minimized: true, screens: ["eDP-1"] },
      { fullscreen: false, minimized: false, screens: ["eDP-1"] }
    ];
    compare(BarVisibility.fullscreenOutputs(entries), ["DP-1", "HDMI-A-1"]);
    compare(BarVisibility.fullscreenOutputs([]), []);
    compare(BarVisibility.fullscreenOutputs(null), []);
  }

  function test_output_has_fullscreen() {
    const entries = [
      { fullscreen: true, minimized: false, screens: ["DP-1"] },
      { fullscreen: true, minimized: true, screens: ["eDP-1"] },
      { fullscreen: false, minimized: false, screens: ["DP-1"] }
    ];
    verify(BarVisibility.outputHasFullscreen(entries, "DP-1"));
    verify(!BarVisibility.outputHasFullscreen(entries, "eDP-1"));
    verify(!BarVisibility.outputHasFullscreen(entries, "HDMI-1"));
    verify(!BarVisibility.outputHasFullscreen([], "DP-1"));
    verify(!BarVisibility.outputHasFullscreen(entries, ""));
  }

  function test_umbriel_fullscreen_outputs_counts_only_visible_windows() {
    const line = JSON.stringify({ event: "windows", data: [
      { output: "DP-1", fullscreen: true, visible: true, minimized: false },
      { output: "HDMI-A-1", fullscreen: true, visible: false, minimized: false },
      { output: "HDMI-A-1", fullscreen: false, visible: true, minimized: false },
      { output: "eDP-1", fullscreen: true, visible: true, minimized: true },
      { output: "DP-1", fullscreen: true, visible: true, minimized: false },
      null
    ] });
    compare(BarVisibility.umbrielFullscreenOutputs(line), ["DP-1"]);
    compare(BarVisibility.umbrielFullscreenOutputs(JSON.stringify({ data: [] })), []);
    // Any workspace: a fullscreen window out of sight still counts.
    compare(BarVisibility.umbrielFullscreenOutputs(line, true), ["DP-1", "HDMI-A-1"]);
  }

  function test_umbriel_fullscreen_outputs_is_null_on_bad_input() {
    compare(BarVisibility.umbrielFullscreenOutputs(""), null);
    compare(BarVisibility.umbrielFullscreenOutputs("not json"), null);
    compare(BarVisibility.umbrielFullscreenOutputs("{\"data\":3}"), null);
    compare(BarVisibility.umbrielFullscreenOutputs(undefined), null);
  }

  function test_bar_hidden_rules() {
    // Hidden mode is always out.
    verify(BarVisibility.barHidden("hidden", true, false, false, false));
    verify(BarVisibility.barHidden("hidden", true, true, true, true));
    // Auto-hide shows on hover or open panel.
    verify(BarVisibility.barHidden("auto-hide", true, false, false, false));
    verify(!BarVisibility.barHidden("auto-hide", true, false, true, false));
    verify(!BarVisibility.barHidden("auto-hide", true, false, false, true));
    verify(BarVisibility.barHidden("auto-hide", true, true, false, false));
    // Visible turns into auto-hide on fullscreen with the switch on: it
    // slides out, and hover or an open panel brings it back.
    verify(BarVisibility.barHidden("visible", true, true, false, false));
    verify(!BarVisibility.barHidden("visible", false, true, false, false));
    verify(!BarVisibility.barHidden("visible", true, false, false, false));
    verify(!BarVisibility.barHidden("visible", true, true, false, true));
    verify(!BarVisibility.barHidden("visible", true, true, true, false));
  }

  function test_effective_mode() {
    compare(BarVisibility.effectiveMode("visible", true, true), "auto-hide");
    compare(BarVisibility.effectiveMode("visible", false, true), "visible");
    compare(BarVisibility.effectiveMode("visible", true, false), "visible");
    compare(BarVisibility.effectiveMode("auto-hide", true, true), "auto-hide");
    compare(BarVisibility.effectiveMode("hidden", true, true), "hidden");
  }

  function test_surface_layer() {
    compare(BarVisibility.surfaceLayer(true, true), "overlay");
    compare(BarVisibility.surfaceLayer(true, false), "top");
    compare(BarVisibility.surfaceLayer(false, true), "top");
    compare(BarVisibility.surfaceLayer(false, false), "top");
    compare(BarVisibility.hasAutoHide({ top: "hidden", bottom: "auto-hide", left: "hidden", right: "hidden" }), true);
    compare(BarVisibility.hasAutoHide({ top: "visible", bottom: "visible", left: "hidden", right: "hidden" }), false);
    // With hide on fullscreen a visible edge can turn into auto-hide.
    compare(BarVisibility.hasAutoHide({ top: "visible", bottom: "hidden", left: "hidden", right: "hidden" }, true), true);
    compare(BarVisibility.hasAutoHide({ top: "hidden", bottom: "hidden", left: "hidden", right: "hidden" }, true), false);
    compare(BarVisibility.hasAutoHide({ top: "visible", bottom: "hidden", left: "hidden", right: "hidden" }, false), false);
  }

  function test_slide_offset() {
    compare(BarVisibility.slideOffset("bottom", 36, false), { x: 0, y: 0 });
    compare(BarVisibility.slideOffset("bottom", 36, true), { x: 0, y: 36 });
    compare(BarVisibility.slideOffset("top", 36, true), { x: 0, y: -36 });
    compare(BarVisibility.slideOffset("right", 44, true), { x: 44, y: 0 });
    compare(BarVisibility.slideOffset("left", 44, true), { x: -44, y: 0 });
  }

  function test_strip_rect() {
    const bar = { x: 0, y: 1044, width: 1920, height: 36 };
    compare(BarVisibility.stripRect("bottom", bar, 2), { x: 0, y: 1078, width: 1920, height: 2 });
    compare(BarVisibility.stripRect("top", { x: 0, y: 0, width: 1920, height: 36 }, 2), { x: 0, y: 0, width: 1920, height: 2 });
    compare(BarVisibility.stripRect("left", { x: 0, y: 36, width: 44, height: 1008 }, 2), { x: 0, y: 36, width: 2, height: 1008 });
    compare(BarVisibility.stripRect("right", { x: 1876, y: 36, width: 44, height: 1008 }, 2), { x: 1918, y: 36, width: 2, height: 1008 });
  }

  // A revealed auto-hide bar draws concave joins at both ends of its inner
  // side, sized by the frame radius, in bar coordinates.
  function test_join_flares_for_a_bottom_bar() {
    const flares = BarVisibility.joinFlares("bottom", { width: 1000, height: 30 },
      { left: 4, right: 30, top: 4, bottom: 4 }, 12);
    compare(flares.length, 2);
    compare(flares[0], { arcCenter: "tr", x: 4, y: -12 });
    compare(flares[1], { arcCenter: "tl", x: 1000 - 30 - 12, y: -12 });
  }

  function test_join_flares_for_a_top_bar() {
    const flares = BarVisibility.joinFlares("top", { width: 1000, height: 30 },
      { left: 4, right: 4, top: 4, bottom: 4 }, 10);
    compare(flares[0], { arcCenter: "br", x: 4, y: 30 });
    compare(flares[1], { arcCenter: "bl", x: 1000 - 4 - 10, y: 30 });
  }

  function test_join_flares_for_side_bars() {
    const left = BarVisibility.joinFlares("left", { width: 30, height: 800 },
      { left: 4, right: 4, top: 4, bottom: 4 }, 12);
    compare(left[0], { arcCenter: "br", x: 30, y: 0 });
    compare(left[1], { arcCenter: "tr", x: 30, y: 800 - 12 });
    const right = BarVisibility.joinFlares("right", { width: 30, height: 800 },
      { left: 4, right: 4, top: 4, bottom: 4 }, 12);
    compare(right[0], { arcCenter: "bl", x: -12, y: 0 });
    compare(right[1], { arcCenter: "tl", x: -12, y: 800 - 12 });
  }

  function test_join_flares_need_a_radius_and_a_known_edge() {
    compare(BarVisibility.joinFlares("bottom", { width: 100, height: 30 }, { left: 0, right: 0 }, 0), []);
    compare(BarVisibility.joinFlares("diagonal", { width: 100, height: 30 }, { left: 0, right: 0 }, 12), []);
    compare(BarVisibility.joinFlares("bottom", null, null, 12), []);
  }

  // The plate reaches past the screen edge so an elastic overshoot never
  // shows a gap; only auto-hide bars need it.
  function test_plate_pad_only_for_auto_hide() {
    compare(BarVisibility.platePad("auto-hide", 30), 30);
    compare(BarVisibility.platePad("visible", 30), 0);
    compare(BarVisibility.platePad("hidden", 30), 0);
    compare(BarVisibility.platePad("auto-hide", -5), 0);
  }

  // The frame corner fillets fade out under a revealed auto-hide bar.
  function test_reveal_and_corner_opacity() {
    compare(BarVisibility.reveal("auto-hide", 1), 0);
    compare(BarVisibility.reveal("auto-hide", 0), 1);
    compare(BarVisibility.reveal("auto-hide", -0.4), 1);
    compare(BarVisibility.reveal("auto-hide", 0.25), 0.75);
    compare(BarVisibility.reveal("visible", 0), 0);
    compare(BarVisibility.reveal(undefined, 0), 0);
    compare(BarVisibility.cornerOpacity(0, 0), 1);
    compare(BarVisibility.cornerOpacity(0.5, 0.2), 0.5);
    compare(BarVisibility.cornerOpacity(1, 1), 0);
  }
}
