import QtQuick
import QtTest
import "../shell/lib/barvisibility.js" as BarVisibility

TestCase {
  name: "BarVisibility"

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

  function test_bar_hidden_rules() {
    // Hidden mode is always out.
    verify(BarVisibility.barHidden("hidden", true, false, false, false));
    verify(BarVisibility.barHidden("hidden", true, true, true, true));
    // Auto-hide shows on hover or open panel.
    verify(BarVisibility.barHidden("auto-hide", true, false, false, false));
    verify(!BarVisibility.barHidden("auto-hide", true, false, true, false));
    verify(!BarVisibility.barHidden("auto-hide", true, false, false, true));
    verify(BarVisibility.barHidden("auto-hide", true, true, false, false));
    // Visible hides only on fullscreen with the switch on and no panel.
    verify(BarVisibility.barHidden("visible", true, true, false, false));
    verify(!BarVisibility.barHidden("visible", false, true, false, false));
    verify(!BarVisibility.barHidden("visible", true, false, false, false));
    verify(!BarVisibility.barHidden("visible", true, true, false, true));
    verify(BarVisibility.barHidden("visible", true, true, true, false));
  }

  function test_surface_layer() {
    compare(BarVisibility.surfaceLayer(true, true), "overlay");
    compare(BarVisibility.surfaceLayer(true, false), "top");
    compare(BarVisibility.surfaceLayer(false, true), "top");
    compare(BarVisibility.surfaceLayer(false, false), "top");
    compare(BarVisibility.hasAutoHide({ top: "hidden", bottom: "auto-hide", left: "hidden", right: "hidden" }), true);
    compare(BarVisibility.hasAutoHide({ top: "visible", bottom: "visible", left: "hidden", right: "hidden" }), false);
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
}
