import QtQuick
import QtTest
import "../shell/lib/carousel.js" as Carousel

TestCase {
  name: "CarouselLogic"

  function test_wrap_index() {
    compare(Carousel.wrapIndex(4, 1, 5), 0);
    compare(Carousel.wrapIndex(0, -1, 5), 4);
    compare(Carousel.wrapIndex(2, 3, 5), 0);
    compare(Carousel.wrapIndex(0, 0, 0), 0);
    compare(Carousel.wrapIndex(7, 1, 0), 0);
  }

  function test_filter_files() {
    const files = ["noir-waves.png", "noir-cubes.jpg", "dune.svg"];
    compare(Carousel.filterFiles(files, ""), files);
    compare(Carousel.filterFiles(files, "  "), files);
    compare(Carousel.filterFiles(files, "WAVES"), ["noir-waves.png"]);
    compare(Carousel.filterFiles(files, "noir"), ["noir-waves.png", "noir-cubes.jpg"]);
    compare(Carousel.filterFiles(files, "png"), []);
    compare(Carousel.filterFiles(files, "dune"), ["dune.svg"]);
    compare(Carousel.filterFiles([], "noir"), []);
  }

  function test_keep_selection() {
    compare(Carousel.keepSelection(["a.png", "b.png"], "b.png"), 1);
    compare(Carousel.keepSelection(["a.png", "b.png"], "missing.png"), 0);
    compare(Carousel.keepSelection([], "a.png"), 0);
  }

  function test_slots_wrap() {
    compare(Carousel.slots(5, 0), [3, 4, 0, 1, 2]);
    compare(Carousel.slots(5, 4), [2, 3, 4, 0, 1]);
    compare(Carousel.slots(7, 6), [4, 5, 6, 0, 1]);
  }

  function test_slots_small() {
    compare(Carousel.slots(0, 0), [-1, -1, -1, -1, -1]);
    compare(Carousel.slots(1, 0), [-1, -1, 0, -1, -1]);
    compare(Carousel.slots(3, 0), [-1, -1, 0, 1, 2]);
    compare(Carousel.slots(3, 2), [0, 1, 2, -1, -1]);
    const five = Carousel.slots(4, 1);
    compare(five.length, 5);
    const seen = {};
    for (let i = 0; i < five.length; i++) {
      if (five[i] >= 0) {
        verify(!(five[i] in seen));
        seen[five[i]] = true;
      }
    }
  }

  function test_counter_text() {
    compare(Carousel.counterText(0, 12), "1 / 12");
    compare(Carousel.counterText(11, 12), "12 / 12");
    compare(Carousel.counterText(0, 0), "");
  }

  function test_display_name() {
    compare(Carousel.displayName("noir-waves.png"), "noir-waves");
    compare(Carousel.displayName("archive.tar.gz"), "archive.tar");
    compare(Carousel.displayName("plain"), "plain");
  }

  function test_basename() {
    compare(Carousel.basename("~/Pictures/wallpapers"), "wallpapers");
    compare(Carousel.basename("~/Pictures/wallpapers/"), "wallpapers");
    compare(Carousel.basename("wallpapers"), "wallpapers");
    compare(Carousel.basename("/"), "");
    compare(Carousel.basename(""), "");
    compare(Carousel.basename(undefined), "");
  }

  function test_next_fit() {
    compare(Carousel.nextFit("fill"), "fit");
    compare(Carousel.nextFit("fit"), "center");
    compare(Carousel.nextFit("center"), "tile");
    compare(Carousel.nextFit("tile"), "fill");
    compare(Carousel.nextFit("cover"), "fill");
    compare(Carousel.nextFit(undefined), "fill");
  }

  function test_controls_output_prefers_the_focused_output() {
    compare(Carousel.controlsOutput("DP-1", ["eDP-1", "DP-1"], "eDP-1"), "DP-1");
    compare(Carousel.controlsOutput("HDMI-A-1", ["eDP-1", "DP-1"], "eDP-1"), "eDP-1");
    compare(Carousel.controlsOutput("", ["eDP-1"], "eDP-1"), "eDP-1");
    compare(Carousel.controlsOutput(undefined, [], ""), "");
  }

  function test_parse_dimensions_from_file_output() {
    compare(Carousel.parseDimensions("JPEG image data, JFIF standard 1.01, baseline, precision 8, 7680x4320, components 3"), "7680x4320");
    compare(Carousel.parseDimensions("PNG image data, 1920 x 1080, 8-bit/color RGBA, non-interlaced"), "1920x1080");
    compare(Carousel.parseDimensions("RIFF (little-endian) data, Web/P image, VP8 encoding, 3840x2160, Scaling: [none]x[none], YUV color"), "3840x2160");
    compare(Carousel.parseDimensions("PC bitmap, Windows 3.x format, 800 x 600 x 24, image size 1440000"), "800x600");
    compare(Carousel.parseDimensions("JPEG image data, JFIF standard 1.01, resolution (DPCM), density 118x118, segment length 16, baseline, precision 8, 3840x2160, components 3"), "3840x2160");
    compare(Carousel.parseDimensions("ASCII text"), "");
    compare(Carousel.parseDimensions(undefined), "");
  }
}
