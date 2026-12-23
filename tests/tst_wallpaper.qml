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
}
