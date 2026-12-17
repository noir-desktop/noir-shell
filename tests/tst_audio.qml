import QtQuick
import QtTest
import "../shell/lib/audio.js" as AudioLogic

// Unit tests for pure PipeWire audio helpers (no compositor needed).
TestCase {
  name: "AudioLogic"

  function test_volume_percent() {
    compare(AudioLogic.volumePercent(0.684), 68);
    compare(AudioLogic.volumePercent(1.4), 100);
    compare(AudioLogic.volumePercent(-1), 0);
    compare(AudioLogic.volumePercent(null), 0);
    compare(AudioLogic.volumePercent(undefined), 0);
    compare(AudioLogic.volumePercent(0), 0);
    compare(AudioLogic.volumePercent(1), 100);
  }

  function test_step_volume() {
    compare(AudioLogic.stepVolume(0.68, 1), 0.73);
    compare(AudioLogic.stepVolume(0.98, 1), 1);
    compare(AudioLogic.stepVolume(1.4, -1), 0.95);
    compare(AudioLogic.stepVolume(0.02, -1), 0);
    compare(AudioLogic.stepVolume(0.1, 2), 0.2);
  }

  function test_icon_name() {
    compare(AudioLogic.iconName(0.5, true), "volume-x");
    compare(AudioLogic.iconName(0, false), "volume-x");
    compare(AudioLogic.iconName(0.004, false), "volume-x");
    compare(AudioLogic.iconName(0.25, false), "volume-1");
    compare(AudioLogic.iconName(0.49, false), "volume-1");
    compare(AudioLogic.iconName(0.5, false), "volume-2");
    compare(AudioLogic.iconName(1.0, false), "volume-2");
  }

  function test_input_icon_name() {
    compare(AudioLogic.inputIconName(true), "mic-off");
    compare(AudioLogic.inputIconName(false), "mic");
  }

  function test_devices_sink_and_source() {
    var nodes = [
      { id: 1, name: "alsa_sink", description: "Speakers", nickname: "Built-in", isSink: true, isStream: false, hasAudio: true, mediaClass: "Audio/Sink" },
      { id: 2, name: "hdmi_sink", description: "", nickname: "HDMI Out", isSink: true, isStream: false, hasAudio: true, mediaClass: "Audio/Sink" },
      { id: 3, name: "usb_sink", description: "", nickname: "", isSink: true, isStream: false, hasAudio: true, mediaClass: "Audio/Sink" },
      { id: 4, name: "mic_source", description: "USB Mic", nickname: "", isSink: false, isStream: false, hasAudio: true, mediaClass: "Audio/Source" },
      { id: 5, name: "midi_node", description: "MIDI", nickname: "", isSink: false, isStream: false, hasAudio: false, mediaClass: "Midi/Bridge" },
      { id: 6, name: "stream_node", description: "Playback", nickname: "", isSink: true, isStream: true, hasAudio: true, mediaClass: "Stream/Output/Audio" }
    ];

    var sinks = AudioLogic.devices(nodes, "sink");
    compare(sinks.length, 3);
    compare(sinks[0].id, 2);
    compare(sinks[0].name, "HDMI Out");
    compare(sinks[1].id, 1);
    compare(sinks[1].name, "Speakers");
    compare(sinks[2].id, 3);
    compare(sinks[2].name, "usb_sink");

    var sources = AudioLogic.devices(nodes, "source");
    compare(sources.length, 1);
    compare(sources[0].id, 4);
    compare(sources[0].name, "USB Mic");
  }

  function test_key_volume_steps() {
    var s0 = AudioLogic.keyVolumeStep(null, 0.5, "sink-a", 1, 1000);
    compare(s0.volume, 0.55);
    var s1 = AudioLogic.keyVolumeStep(s0.state, 0.5, "sink-a", 1, 1010);
    compare(s1.volume, 0.6);
    var s2 = AudioLogic.keyVolumeStep(s1.state, 0.5, "sink-a", 1, 1020);
    compare(s2.volume, 0.65);
    var moved = AudioLogic.keyVolumeStep(s2.state, 0.2, "sink-b", 1, 1030);
    compare(moved.volume, 0.25);
    var stale = AudioLogic.keyVolumeStep(s2.state, 0.5, "sink-a", 1, 2000);
    compare(stale.volume, 0.55);
    var top = AudioLogic.keyVolumeStep(null, 0.98, "sink-a", 1, 1000);
    compare(top.volume, 1);
    var bottom = AudioLogic.keyVolumeStep(null, 0.02, "sink-a", -1, 1000);
    compare(bottom.volume, 0);
    var confirmed = AudioLogic.confirmKeyVolume(s2.state, 0.65, "sink-a");
    compare(confirmed.pending, null);
    var next = AudioLogic.keyVolumeStep(confirmed, 0.65, "sink-a", 1, 1040);
    compare(next.volume, 0.7);
    var cleared = AudioLogic.clearKeyVolume(s2.state);
    compare(cleared.pending, null);
  }

  function test_mute_osd() {
    compare(AudioLogic.muteOsd(false, false, 0.5), null);
    compare(AudioLogic.muteOsd(true, false, 0.5), {kind: "muted", percent: 0});
    compare(AudioLogic.muteOsd(true, true, 0.65), {kind: "volume", percent: 65});
  }
  function test_app_streams() {
    var nodes = [
      { id: 10, description: "AudioStream", isStream: true, hasAudio: true, mediaClass: "Stream/Output/Audio", appName: "Spotify" },
      { id: 11, description: "Browser Playback", isStream: true, hasAudio: true, mediaClass: "Stream/Output/Audio", appName: "" },
      { id: 12, description: "Mic Capture", isStream: true, hasAudio: true, mediaClass: "Stream/Input/Audio", appName: "OBS" },
      { id: 13, description: "Speakers", isStream: false, hasAudio: true, mediaClass: "Audio/Sink", appName: "" }
    ];

    var streams = AudioLogic.appStreams(nodes);
    compare(streams.length, 2);
    compare(streams[0].id, 11);
    compare(streams[0].name, "Browser Playback");
    compare(streams[1].id, 10);
    compare(streams[1].name, "Spotify");
  }
}
