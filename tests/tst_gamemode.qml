import QtQuick
import QtTest
import "../shell/lib/gamemode.js" as GameMode

TestCase {
  name: "GameModeLogic"

  function test_normalize() {
    compare(GameMode.normalize(true), true);
    compare(GameMode.normalize(false), false);
    compare(GameMode.normalize("on"), true);
    compare(GameMode.normalize("off"), false);
    compare(GameMode.normalize("yes"), false);
    compare(GameMode.normalize(undefined), false);
    compare(GameMode.normalize(null), false);
  }

  function test_wallpaper_shown() {
    verify(GameMode.wallpaperShown("/a/b.png", false));
    verify(!GameMode.wallpaperShown("/a/b.png", true));
    verify(!GameMode.wallpaperShown("", false));
    verify(!GameMode.wallpaperShown("", true));
  }

  function test_widgets_shown() {
    verify(GameMode.widgetsShown(true, false));
    verify(!GameMode.widgetsShown(true, true));
    verify(!GameMode.widgetsShown(false, false));
  }

  function test_rotation_runs() {
    verify(GameMode.rotationRuns(true, false));
    verify(!GameMode.rotationRuns(true, true));
    verify(!GameMode.rotationRuns(false, false));
  }

  function test_status_text() {
    compare(GameMode.statusText(true), "on");
    compare(GameMode.statusText(false), "off");
  }
}
