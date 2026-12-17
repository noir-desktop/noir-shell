import QtQuick
import QtTest
import "../shell/lib/osd.js" as Osd

// Unit tests for OSD state helpers (no compositor needed).
TestCase {
  name: "OsdLogic"

  function test_show_state() {
    var st = Osd.showState("volume", 68, 1000);
    compare(st.kind, "volume");
    compare(st.percent, 68);
    compare(st.hideAt, 2500);
    compare(Osd.showState("brightness", 62, 1000).kind, "brightness");
    compare(Osd.showState("muted", 0, 1000).percent, 0);
    compare(Osd.showState("wifi", 50, 1000), null);
    compare(Osd.showState("", 50, 1000), null);
    compare(Osd.showState("volume", 150, 1000).percent, 100);
    compare(Osd.showState("volume", -5, 1000).percent, 0);
    compare(Osd.showState("volume", "x", 1000).percent, 0);
  }

  function test_normalize_position() {
    compare(Osd.normalizePosition("bottom"), "bottom");
    compare(Osd.normalizePosition("top"), "top");
    compare(Osd.normalizePosition("center"), "center");
    compare(Osd.normalizePosition("left"), "bottom");
    compare(Osd.normalizePosition(""), "bottom");
    compare(Osd.normalizePosition(null), "bottom");
    compare(Osd.normalizePosition(42), "bottom");
  }

  function test_should_hide() {
    var st = Osd.showState("volume", 68, 1000);
    verify(!Osd.shouldHide(st, 1000));
    verify(!Osd.shouldHide(st, 2499));
    verify(Osd.shouldHide(st, 2500));
    verify(Osd.shouldHide(st, 9000));
    verify(!Osd.shouldHide(null, 9000));
  }

  function test_sound_should_play() {
    verify(Osd.soundShouldPlay("volume", false));
    verify(!Osd.soundShouldPlay("volume", true));
    verify(!Osd.soundShouldPlay("muted", false));
    verify(!Osd.soundShouldPlay("brightness", false));
    verify(!Osd.soundShouldPlay("", false));
    verify(!Osd.soundShouldPlay(null, false));
  }
}
