pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "lib/media.js" as MediaLogic
import "lib/audio.js" as AudioLogic

// Picks one active MPRIS player and exposes its fields to the bar and
// the Media panel.
Singleton {
  id: root

  property int lastActiveId: -1
  property int refreshTick: 0
  property int trackingRefs: 0
  property bool loggedStartup: false

  readonly property var tracked: {
    const out = [];
    const values = Mpris.players.values;
    for (let i = 0; i < values.length; i++) {
      const p = values[i];
      const state = p.isPlaying ? "playing" : (p.playbackState === MprisPlaybackState.Paused ? "paused" : "stopped");
      out.push({id: p.uniqueId, state: state, title: p.trackTitle || ""});
    }
    return out;
  }

  readonly property var pick: MediaLogic.pickPlayer(tracked, lastActiveId)

  readonly property var player: {
    if (!pick) {
      return null;
    }
    const values = Mpris.players.values;
    for (let i = 0; i < values.length; i++) {
      if (values[i].uniqueId === pick.id) {
        return values[i];
      }
    }
    return null;
  }

  readonly property bool available: player !== null
  readonly property string identity: player ? (player.identity || "") : ""
  readonly property string title: player ? MediaLogic.barLabel(player.trackTitle, player.identity) : ""
  readonly property string artist: player ? (player.trackArtist || "") : ""
  readonly property string artUrl: player ? MediaLogic.artSource(player.trackArtUrl) : ""
  readonly property string state: {
    if (!player) {
      return "stopped";
    }
    if (player.isPlaying) {
      return "playing";
    }
    return player.playbackState === MprisPlaybackState.Paused ? "paused" : "stopped";
  }
  function capsOf(p: var): var {
    if (!p) {
      return null;
    }
    return {
      canControl: p.canControl,
      canTogglePlaying: p.canTogglePlaying,
      canGoNext: p.canGoNext,
      canGoPrevious: p.canGoPrevious,
      canPause: p.canPause
    };
  }

  readonly property var caps: capsOf(player)
  readonly property bool canToggle: MediaLogic.allowPlayPause(caps)
  readonly property bool canNext: MediaLogic.allowNext(caps)
  readonly property bool canPrevious: MediaLogic.allowPrevious(caps)
  readonly property bool canSeek: player ? (player.canSeek && player.positionSupported && player.lengthSupported) : false
  readonly property real position: player ? player.position : 0
  readonly property real length: player ? player.length : 0
  readonly property var streamNode: {
    if (!player) {
      return null;
    }
    const streams = AudioLogic.appStreams(Audio.mappedNodes);
    const matched = MediaLogic.matchStream(identity, player.dbusName || "", streams);
    return matched ? Audio.findNode(matched.id) : null;
  }
  readonly property real volume: {
    if (streamNode && streamNode.audio) {
      return AudioLogic.clampVolume(streamNode.audio.volume);
    }
    return player ? player.volume : 0;
  }
  readonly property bool volumeSupported: {
    if (streamNode && streamNode.audio) {
      return true;
    }
    return player ? player.volumeSupported : false;
  }

  function track(): void {
    trackingRefs++;
  }

  function untrack(): void {
    if (trackingRefs > 0) {
      trackingRefs--;
    }
  }

  function logState(): void {
    if (player) {
      console.log("noir-shell: media player=" + identity + " state=" + state);
    } else {
      console.log("noir-shell: media player=none");
    }
  }

  function setVolume(value: real): void {
    if (streamNode && streamNode.audio) {
      streamNode.audio.volume = AudioLogic.clampVolume(value);
      return;
    }
    if (player) {
      player.volume = value;
    }
  }

  function seek(fraction: real): void {
    if (!player || !MediaLogic.lengthKnown(length)) {
      return;
    }
    const target = MediaLogic.seekTarget(fraction, length);
    if (target !== null) {
      player.position = target;
      console.log("noir-shell: media seek");
    }
  }

  function seekBy(delta: real): void {
    if (!player || !MediaLogic.lengthKnown(length)) {
      return;
    }
    const target = MediaLogic.seekByTarget(player.position, delta, length);
    if (target !== null) {
      player.position = target;
      console.log("noir-shell: media seek");
    }
  }

  // Shared hardware key and UI actions. Every entry dispatches to the
  // player Media already selects and stays silent without one.
  function playPause(): void {
    if (!player || !MediaLogic.allowPlayPause(caps)) {
      return;
    }
    player.togglePlaying();
    console.log("noir-shell: media toggle");
  }

  function pausePlayback(): void {
    if (!player || !MediaLogic.allowPause(caps, state)) {
      return;
    }
    player.pause();
    console.log("noir-shell: media pause");
  }

  function stopPlayback(): void {
    if (!player || !MediaLogic.allowStop(caps, state)) {
      return;
    }
    player.stop();
    console.log("noir-shell: media stop");
  }

  function nextTrack(): void {
    if (!player || !MediaLogic.allowNext(caps)) {
      return;
    }
    player.next();
    console.log("noir-shell: media next");
  }

  function previousTrack(): void {
    if (!player || !MediaLogic.allowPrevious(caps)) {
      return;
    }
    player.previous();
    console.log("noir-shell: media previous");
  }

  IpcHandler {
    target: "media"

    function playPause(): void {
      root.playPause();
    }

    function pause(): void {
      root.pausePlayback();
    }

    function stop(): void {
      root.stopPlayback();
    }

    function next(): void {
      root.nextTrack();
    }

    function previous(): void {
      root.previousTrack();
    }
  }

  Instantiator {
    model: Mpris.players.values
    delegate: QtObject {
      required property var modelData
      readonly property bool playing: modelData.isPlaying
      readonly property string title: modelData.trackTitle
      onPlayingChanged: {
        root.refreshTick++;
        if (playing) {
          root.lastActiveId = modelData.uniqueId;
        }
      }
      onTitleChanged: root.refreshTick++
    }
    onCountChanged: root.refreshTick++
  }

  onPickChanged: logState()

  Timer {
    id: startupTimer
    interval: 2000
    repeat: false
    running: true
    onTriggered: {
      if (!root.loggedStartup) {
        root.loggedStartup = true;
        root.logState();
      }
    }
  }

  Timer {
    id: positionTimer
    interval: 1000
    repeat: true
    running: root.trackingRefs > 0 && root.available && root.state === "playing"
    onTriggered: {
      if (root.player) {
        root.player.positionChanged();
      }
    }
  }
}
