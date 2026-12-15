import QtQuick
import QtTest
import "../shell/lib/screenshot.js" as Shot

// Unit tests for screenshot helpers (no compositor needed).
TestCase {
  name: "ScreenshotLogic"

  function test_normalize_rect_top_left_drag() {
    const rect = Shot.normalizeRect(10, 20, 110, 120);
    compare(rect, { x: 10, y: 20, width: 100, height: 100 });
  }

  function test_normalize_rect_any_direction() {
    compare(Shot.normalizeRect(110, 120, 10, 20), { x: 10, y: 20, width: 100, height: 100 });
    compare(Shot.normalizeRect(110, 20, 10, 120), { x: 10, y: 20, width: 100, height: 100 });
    compare(Shot.normalizeRect(10, 120, 110, 20), { x: 10, y: 20, width: 100, height: 100 });
  }

  function test_normalize_rect_rounds() {
    compare(Shot.normalizeRect(10.4, 20.6, 110.5, 120.2), { x: 10, y: 21, width: 101, height: 99 });
  }

  function test_normalize_rect_zero_area() {
    compare(Shot.normalizeRect(50, 50, 50, 50), { x: 50, y: 50, width: 0, height: 0 });
  }

  function test_parse_window_geometry_tile() {
    const rect = Shot.parseWindowGeometry("*app\tTitle here\t[tile 1266x1030+1928+8]");
    compare(rect, { x: 1928, y: 8, width: 1266, height: 1030 });
  }

  function test_parse_window_geometry_negative_offsets() {
    const rect = Shot.parseWindowGeometry("*app\tTitle\t[float 800x600-100+20]");
    compare(rect, { x: -100, y: 20, width: 800, height: 600 });
  }

  function test_parse_window_geometry_invalid() {
    verify(Shot.parseWindowGeometry("") === null);
    verify(Shot.parseWindowGeometry(null) === null);
    verify(Shot.parseWindowGeometry("*app\tTitle") === null);
    verify(Shot.parseWindowGeometry("*app\tTitle\t[tile big+1+1]") === null);
    verify(Shot.parseWindowGeometry("*app\tTitle\t[]") === null);
  }

  function test_build_filename_format() {
    const date = new Date(2026, 11, 14, 9, 5, 7);
    const pad = (value) => (value < 10 ? "0" + value : "" + value);
    const expected = "screenshot-2026-12-14_" + pad(9) + "-" + pad(5) + "-" + pad(7) + ".png";
    compare(Shot.buildFilename(date.getTime()), expected);
  }

  function test_build_filename_pads() {
    const name = Shot.buildFilename(new Date(2026, 0, 2, 3, 4, 5).getTime());
    compare(name, "screenshot-2026-01-02_03-04-05.png");
  }

  function test_build_filename_formats() {
    const ts = new Date(2026, 0, 2, 3, 4, 5).getTime();
    compare(Shot.buildFilename(ts, "jpg"), "screenshot-2026-01-02_03-04-05.jpg");
    compare(Shot.buildFilename(ts, "webp"), "screenshot-2026-01-02_03-04-05.webp");
    compare(Shot.buildFilename(ts, "bmp"), "screenshot-2026-01-02_03-04-05.png");
  }

  function test_save_command() {
    compare(Shot.saveCommand("/tmp/a.png", "/shots/b.png", "png"), ["cp", "/tmp/a.png", "/shots/b.png"]);
    compare(Shot.saveCommand("/tmp/a.png", "/shots/b.jpg", "jpg"), ["magick", "/tmp/a.png", "-quality", "85", "/shots/b.jpg"]);
    compare(Shot.saveCommand("/tmp/a.png", "/shots/b.webp", "webp"), ["magick", "/tmp/a.png", "-quality", "85", "/shots/b.webp"]);
  }

  function test_undo_annotation() {
    const first = { kind: "rect" };
    const second = { kind: "arrow" };
    const list = [first, second];
    const next = Shot.undoAnnotation(list);
    compare(next, [first]);
    compare(list.length, 2);
    compare(Shot.undoAnnotation([]), []);
    compare(Shot.undoAnnotation(null), []);
  }

  function test_expand_directory() {
    compare(Shot.expandDirectory("~/Pictures/Screenshots", "/var/tmp/u"), "/var/tmp/u/Pictures/Screenshots");
    compare(Shot.expandDirectory("~/Pictures/Screenshots/", "/var/tmp/u"), "/var/tmp/u/Pictures/Screenshots");
    compare(Shot.expandDirectory("~", "/var/tmp/u"), "/var/tmp/u");
    compare(Shot.expandDirectory("/srv/shots", "/var/tmp/u"), "/srv/shots");
    compare(Shot.expandDirectory("~/../etc", "/var/tmp/u"), "");
    compare(Shot.expandDirectory("", "/var/tmp/u"), "");
  }

  function test_parse_focused_output() {
    const text = "* eDP-1: 1 [scrolling]\n* DP-1: 1 [scrolling] (focused)\n  DP-1: 2 [scrolling]\n";
    compare(Shot.parseFocusedOutput(text), "DP-1");
    compare(Shot.parseFocusedOutput("* eDP-1: 1 [scrolling]\n"), "");
    compare(Shot.parseFocusedOutput(""), "");
    compare(Shot.parseFocusedOutput(null), "");
  }
}
