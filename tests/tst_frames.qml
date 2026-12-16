import QtQuick
import QtTest
import "../shell/lib/frames.js" as Frames

TestCase {
  name: "Frames"

  function test_constants() {
    compare(Frames.WINDOW_MS, 500);
    compare(Frames.OVER16_MS, 17);
    compare(Frames.OVER33_MS, 34);
  }

  function test_summarize_empty_and_boundaries() {
    compare(Frames.summarize([]), { n: 0, max: 0, over16: 0, over33: 0 });
    compare(Frames.summarize([17]), { n: 1, max: 17, over16: 0, over33: 0 });
    compare(Frames.summarize([34]), { n: 1, max: 34, over16: 1, over33: 0 });
    compare(Frames.summarize([10, 17.5, 34.5, 42.25]), { n: 4, max: 42.25, over16: 3, over33: 2 });
  }

  function test_format_line() {
    compare(
      Frames.formatLine("panel:wifi:open", { n: 12, max: 18.44, over16: 1, over33: 0 }),
      "noir-shell: frames panel:wifi:open n=12 max=18.4 over16=1 over33=0"
    );
  }

  function test_api_name() {
    compare(Frames.apiName(3), "OpenGL");
    compare(Frames.apiName(5), "Vulkan");
    compare(Frames.apiName(99), "unknown");
  }
}
