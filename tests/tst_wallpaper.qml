import QtQuick
import QtTest
import "../shell/lib/wallpaper.js" as Wallpaper

TestCase {
  name: "WallpaperLogic"

  function test_expand_directory() {
    compare(Wallpaper.expandDirectory("~/Pictures/wallpapers", "/var/tmp/u"), "/var/tmp/u/Pictures/wallpapers");
    compare(Wallpaper.expandDirectory("~/Pictures/wallpapers/", "/var/tmp/u"), "/var/tmp/u/Pictures/wallpapers");
    compare(Wallpaper.expandDirectory("~", "/var/tmp/u"), "/var/tmp/u");
    compare(Wallpaper.expandDirectory("/usr/share/wallpapers/", "/var/tmp/u"), "/usr/share/wallpapers");
    compare(Wallpaper.expandDirectory("~/../etc", "/var/tmp/u"), "");
  }

  function test_is_image_file_and_filter() {
    verify(Wallpaper.isImageFile("noir-waves.png"));
    verify(Wallpaper.isImageFile("photo.JPEG"));
    verify(Wallpaper.isImageFile("bg.webp"));
    verify(!Wallpaper.isImageFile(".hidden.png"));
    verify(!Wallpaper.isImageFile("notes.txt"));
    verify(!Wallpaper.isImageFile("sub/a.png"));
    verify(!Wallpaper.isImageFile("../a.png"));

    const out = "readme.md\nnoir-waves.png\n.DS_Store\nnoir-cubes.jpg\n";
    compare(Wallpaper.filterImages(out), ["noir-cubes.jpg", "noir-waves.png"]);
  }

  function test_next_wallpaper() {
    const files = ["a.png", "b.png", "c.png"];
    compare(Wallpaper.nextWallpaper(files, ""), "a.png");
    compare(Wallpaper.nextWallpaper(files, "a.png"), "b.png");
    compare(Wallpaper.nextWallpaper(files, "c.png"), "a.png");
    compare(Wallpaper.nextWallpaper(files, "missing.png"), "a.png");
    compare(Wallpaper.nextWallpaper([], "a.png"), "");
  }

  function test_resolve_path() {
    compare(Wallpaper.resolvePath("~/Pictures/wallpapers", "noir-waves.png", "/var/tmp/u"), "/var/tmp/u/Pictures/wallpapers/noir-waves.png");
    compare(Wallpaper.resolvePath("~/Pictures/wallpapers", "../secret.png", "/var/tmp/u"), "");
    compare(Wallpaper.resolvePath("", "noir-waves.png", "/var/tmp/u"), "");
  }

  function test_fill_mode_for() {
    compare(Wallpaper.fillModeFor("fill"), "PreserveAspectCrop");
    compare(Wallpaper.fillModeFor("fit"), "PreserveAspectFit");
    compare(Wallpaper.fillModeFor("center"), "Pad");
    compare(Wallpaper.fillModeFor("tile"), "Tile");
    compare(Wallpaper.fillModeFor("cover"), "PreserveAspectCrop");
    compare(Wallpaper.fillModeFor(undefined), "PreserveAspectCrop");
  }

  function test_engine_command_set() {
    const line = Wallpaper.engineCommand({kind: "set", path: "/p/a.jpg", fit: "fit", background: "#0b0b0c", fadeMs: 400});
    compare(JSON.parse(line), {cmd: "set", path: "/p/a.jpg", fit: "fit", background: "#0b0b0c", fade_ms: 400});
    compare(line.indexOf("\n"), -1);
  }

  function test_engine_command_set_needs_a_path() {
    compare(Wallpaper.engineCommand({kind: "set", path: "", fit: "fill", background: "#000000", fadeMs: 0}), "");
  }

  function test_engine_command_set_normalizes_fields() {
    const parsed = JSON.parse(Wallpaper.engineCommand({kind: "set", path: "/a.png", fit: "cover", background: "red", fadeMs: -5}));
    compare(parsed.fit, "fill");
    compare(parsed.background, "#0B0B0C");
    compare(parsed.fade_ms, 0);
  }

  function test_engine_command_hide_and_show() {
    compare(JSON.parse(Wallpaper.engineCommand({kind: "hide"})), {cmd: "hide"});
    compare(JSON.parse(Wallpaper.engineCommand({kind: "show"})), {cmd: "show"});
    compare(Wallpaper.engineCommand({kind: "dance"}), "");
  }

  function test_allow_restart_limits_to_three_in_thirty_seconds() {
    verify(Wallpaper.allowRestart([], 100000));
    verify(Wallpaper.allowRestart([90000, 95000], 100000));
    verify(!Wallpaper.allowRestart([80000, 90000, 95000], 100000));
    // Restarts older than 30 s no longer count.
    verify(Wallpaper.allowRestart([60000, 90000, 95000], 100000));
    verify(Wallpaper.allowRestart(undefined, 100000));
  }

  function test_use_qt_engine() {
    verify(!Wallpaper.useQtEngine("daemon", false, false));
    verify(Wallpaper.useQtEngine("qt", false, false));
    verify(Wallpaper.useQtEngine("daemon", true, false));
    verify(Wallpaper.useQtEngine("daemon", false, true));
    verify(!Wallpaper.useQtEngine("nonsense", false, false));
  }

  function test_is_svg() {
    verify(Wallpaper.isSvg("/a/b.SVG"));
    verify(!Wallpaper.isSvg("/a/b.png"));
    verify(!Wallpaper.isSvg(undefined));
  }

  function test_selectable_blocks_svg_on_the_daemon() {
    verify(!Wallpaper.selectable("noir-waves.svg", true));
    verify(!Wallpaper.selectable("/a/b.SVG", true));
    verify(Wallpaper.selectable("noir-waves.svg", false));
    verify(Wallpaper.selectable("noir-waves.png", true));
    verify(Wallpaper.selectable("noir-waves.png", false));
    verify(Wallpaper.selectable(undefined, true));
  }
}
