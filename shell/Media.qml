pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "lib/media.js" as MediaLogic
import "lib/audio.js" as AudioLogic

// Picks one active MPRIS player and exposes its fields to the bar,
// the Media tab and the Overview card.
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
  readonly property bool canToggle: player ? (player.canControl !== false && player.canTogglePlaying) : false
  readonly property bool canNext: player ? (player.canControl !== false && player.canGoNext) : false
  readonly property bool canPrevious: player ? (player.canControl !== false && player.canGoPrevious) : false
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
