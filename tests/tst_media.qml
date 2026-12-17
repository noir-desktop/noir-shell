import QtQuick
import QtTest
import "../shell/lib/media.js" as Media

TestCase {
  name: "MediaLogic"
  function test_format_time() {
    compare(Media.formatTime(84), "1:24");
    compare(Media.formatTime(212), "3:32");
    compare(Media.formatTime(3725), "1:02:05");
    compare(Media.formatTime(59.9), "0:59");
    compare(Media.formatTime(-1), "0:00");
    compare(Media.formatTime("x"), "0:00");
  }
  function test_length_known() {
    verify(Media.lengthKnown(212));
    verify(!Media.lengthKnown(0));
    verify(!Media.lengthKnown(-1));
    verify(!Media.lengthKnown("x"));
    verify(!Media.lengthKnown(9223372036854775807));
    verify(Media.lengthKnown(604800));
    verify(!Media.lengthKnown(604801));
  }
  function test_progress() {
    verify(Math.abs(Media.progress(84, 212) - 0.396) < 0.01);
    compare(Media.progress(300, 200), 1);
    compare(Media.progress(-5, 200), 0);
    compare(Media.progress(10, 0), 0);
  }
  function test_seek_fraction_at_pointer() {
    compare(Media.seekFractionAt(10, 100), 0.1);
    compare(Media.seekFractionAt(0, 100), 0);
    compare(Media.seekFractionAt(100, 100), 1);
    compare(Media.seekFractionAt(-5, 100), 0);
    compare(Media.seekFractionAt(150, 100), 1);
    compare(Media.seekFractionAt(10, 0), 0);
    compare(Media.seekFractionAt(10, -4), 0);
    compare(Media.seekFractionAt("x", 100), 0);
    compare(Media.seekFractionAt(10, "x"), 0);
    compare(Media.seekFractionAt(NaN, 100), 0);
  }

  function test_seek() {
    compare(Media.seekTarget(0.5, 200), 100);
    compare(Media.seekTarget(2, 200), 200);
    compare(Media.seekTarget(-1, 200), 0);
    compare(Media.seekTarget(0.5, 0), null);
    compare(Media.seekByTarget(100, 5, 200), 105);
    compare(Media.seekByTarget(2, -5, 200), 0);
    compare(Media.seekByTarget(198, 5, 200), 200);
    compare(Media.seekByTarget(100, 5, 0), null);
  }
  function test_art_source() {
    compare(Media.artSource("file:///tmp/a.png"), "file:///tmp/a.png");
    compare(Media.artSource("https://i.example/a.jpg"), "https://i.example/a.jpg");
    compare(Media.artSource("http://x/a.jpg"), "");
    compare(Media.artSource("data:image/png;base64,AA"), "");
    compare(Media.artSource("ftp://x/a"), "");
    compare(Media.artSource("/tmp/a.png"), "");
    compare(Media.artSource(""), "");
  }
  function test_pick_player() {
    compare(Media.pickPlayer([], null), null);
    compare(Media.pickPlayer("x", null), null);
    var players = [{id: 1, state: "paused", title: "A"}, {id: 2, state: "playing", title: "B"}];
    compare(Media.pickPlayer(players, 1).id, 2);
    var paused = [{id: 1, state: "paused", title: "A"}, {id: 2, state: "paused", title: "B"}];
    compare(Media.pickPlayer(paused, 2).id, 2);
    compare(Media.pickPlayer(paused, 9).id, 1);
    var titled = [{id: 1, state: "stopped", title: ""}, {id: 2, state: "stopped", title: "B"}];
    compare(Media.pickPlayer(titled, null).id, 2);
    compare(Media.pickPlayer([{id: 1, state: "stopped", title: ""}], null), null);
  }
  function test_bar_label() {
    compare(Media.barLabel("  Hello  ", "Spotify"), "Hello");
    compare(Media.barLabel("", "Spotify"), "Spotify");
    compare(Media.barLabel("", ""), "");
    compare(Media.displayTitle(""), "Unknown title");
    compare(Media.displayTitle("Hi"), "Hi");
  }
  function test_describe() {
    compare(Media.describe("playing", "Title", "Artist"), "Title by Artist, playing");
    compare(Media.describe("paused", "Title", ""), "Title, paused");
  }
  function test_icons() {
    compare(Media.playIconName("playing"), "pause");
    compare(Media.playIconName("paused"), "play");
    compare(Media.playLabel("playing"), "Pause");
    compare(Media.playLabel("paused"), "Play");
    compare(Media.chipIconName("playing"), "play");
    compare(Media.chipIconName("paused"), "pause");
    compare(Media.chipIconName("stopped"), "music");
  }
  function test_marquee_overflow() {
    compare(Media.marqueeOverflow(300, 188), 112);
    compare(Media.marqueeOverflow(150, 188), 0);
    compare(Media.marqueeOverflow(188, 188), 0);
    compare(Media.marqueeOverflow("x", 188), 0);
    compare(Media.marqueeOverflow(300, undefined), 0);
    compare(Media.marqueeOverflow(NaN, 188), 0);
  }

  function test_marquee_duration_scales_with_distance() {
    compare(Media.marqueeDurationMs(0), 0);
    compare(Media.marqueeDurationMs(-5), 0);
    compare(Media.marqueeDurationMs("x"), 0);
    const d70 = Media.marqueeDurationMs(70);
    const d140 = Media.marqueeDurationMs(140);
    verify(d70 > 0);
    compare(d140, d70 * 2);
  }

  function test_marquee_scrolling_needs_overflow_playing_motion() {
    verify(Media.marqueeScrolling(10, true, 1));
    verify(!Media.marqueeScrolling(0, true, 1));
    verify(!Media.marqueeScrolling(10, false, 1));
    verify(!Media.marqueeScrolling(10, "yes", 1));
    verify(!Media.marqueeScrolling(10, true, 0));
    verify(!Media.marqueeScrolling(10, true, "1"));
    verify(!Media.marqueeScrolling(10, true, NaN));
  }

  function test_bar_visible() {
    verify(Media.barVisible(1200, true, true));
    verify(!Media.barVisible(800, true, true));
    verify(!Media.barVisible(1200, false, true));
    verify(!Media.barVisible(1200, true, false));
  }
  function test_ipc_action_gates() {
    verify(Media.allowPlayPause({canControl: true, canTogglePlaying: true}));
    verify(!Media.allowPlayPause({canControl: false, canTogglePlaying: true}));
    verify(!Media.allowPlayPause({canControl: true, canTogglePlaying: false}));
    verify(!Media.allowPlayPause(null));
    verify(Media.allowNext({canControl: true, canGoNext: true}));
    verify(!Media.allowNext({canControl: false, canGoNext: true}));
    verify(!Media.allowNext({canControl: true, canGoNext: false}));
    verify(Media.allowPrevious({canControl: true, canGoPrevious: true}));
    verify(!Media.allowPrevious({canControl: true, canGoPrevious: false}));
    verify(Media.allowPause({canControl: true, canPause: true}, "playing"));
    verify(!Media.allowPause({canControl: true, canPause: true}, "paused"));
    verify(!Media.allowPause({canControl: true, canPause: true}, "stopped"));
    verify(!Media.allowPause({canControl: true, canPause: false}, "playing"));
    verify(!Media.allowPause({canControl: false, canPause: true}, "playing"));
    verify(Media.allowStop({canControl: true}, "playing"));
    verify(Media.allowStop({canControl: true}, "paused"));
    verify(!Media.allowStop({canControl: true}, "stopped"));
    verify(!Media.allowStop({canControl: false}, "playing"));
    verify(!Media.allowStop(null, "playing"));
  }
  function test_match_stream() {
    var streams = [{id: 1, name: "Google Chrome"}, {id: 2, name: "Spotify"}];
    compare(Media.matchStream("Spotify", "", streams).id, 2);
    compare(Media.matchStream("Chrome", "org.mpris.MediaPlayer2.chromium.instance1", streams).id, 1);
    compare(Media.matchStream("VLC", "", streams), null);
    compare(Media.matchStream("", "", streams), null);
  }
}
