pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "lib/audio.js" as AudioLogic

// Shared PipeWire audio state. Tracks the default output and input nodes
// so volume and mute changes from any surface stay in sync.
Singleton {
  id: root

  readonly property bool ready: Pipewire.ready
  property bool timedOut: false
  property bool logged: false
  property int refreshTick: 0

  signal settingsSucceeded
  signal settingsFailed(string program)

  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var source: Pipewire.defaultAudioSource
  readonly property bool available: sink !== null

  readonly property real volume: sink && sink.audio ? AudioLogic.clampVolume(sink.audio.volume) : 0
  readonly property int volumePercent: AudioLogic.volumePercent(volume)
  readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
  readonly property string sinkName: sink ? (sink.description || sink.nickname || sink.name || "") : ""

  readonly property real sourceVolume: source && source.audio ? AudioLogic.clampVolume(source.audio.volume) : 0
  readonly property int sourceVolumePercent: AudioLogic.volumePercent(sourceVolume)
  readonly property bool sourceMuted: source && source.audio ? source.audio.muted : false
  readonly property string sourceName: source ? (source.description || source.nickname || source.name || "") : ""

  function logState(): void {
    if (logged) {
      return;
    }
    logged = true;
    const sinkLabel = available && sinkName !== "" ? sinkName : "none";
    console.log("noir-shell: audio sink=" + sinkLabel + " volume=" + volumePercent + " muted=" + muted);
  }

  function setVolume(value: real): void {
    if (sink && sink.audio) {
      sink.audio.volume = AudioLogic.clampVolume(value);
    }
  }

  function stepVolume(steps: int): void {
    if (sink && sink.audio) {
      sink.audio.volume = AudioLogic.stepVolume(sink.audio.volume, steps);
    }
  }

  function toggleMute(): void {
    if (sink && sink.audio) {
      sink.audio.muted = !sink.audio.muted;
    }
  }

  function setMuted(value: bool): void {
    if (sink && sink.audio) {
      sink.audio.muted = value;
    }
  }

  function setSourceVolume(value: real): void {
    if (source && source.audio) {
      source.audio.volume = AudioLogic.clampVolume(value);
    }
  }

  function toggleSourceMute(): void {
    if (source && source.audio) {
      source.audio.muted = !source.audio.muted;
    }
  }

  function findNode(id: int): var {
    const list = Pipewire.nodes.values;
    for (let i = 0; i < list.length; i++) {
      if (list[i] && list[i].id === id) {
        return list[i];
      }
    }
    return null;
  }

  readonly property var mappedNodes: {
    const _tick = refreshTick;
    const list = Pipewire.nodes.values;
    const out = [];
    for (let i = 0; i < list.length; i++) {
      const node = list[i];
      if (!node) {
        continue;
      }
      const props = node.properties || {};
      out.push({
        id: node.id,
        name: node.name || "",
        description: node.description || "",
        nickname: node.nickname || "",
        isSink: node.isSink,
        isStream: node.isStream,
        hasAudio: node.audio !== null,
        mediaClass: props["media.class"] || "",
        appName: props["application.name"] || ""
      });
    }
    return out;
  }

  function setDefaultSink(id: int): void {
    const node = findNode(id);
    if (node) {
      Pipewire.preferredDefaultAudioSink = node;
      const label = node.description || node.nickname || node.name || "";
      console.log("noir-shell: audio default sink=" + label);
    }
  }

  function setDefaultSource(id: int): void {
    const node = findNode(id);
    if (node) {
      Pipewire.preferredDefaultAudioSource = node;
      const label = node.description || node.nickname || node.name || "";
      console.log("noir-shell: audio default source=" + label);
    }
  }

  function refresh(): void {
    refreshTick++;
  }

  function retry(): void {
    timedOut = false;
    refreshTick++;
    if (!Pipewire.ready) {
      readyTimer.restart();
    }
  }

  function openSettings(): void {
    const configured = Config.audioSettingsCommand;
    const command = [];
    for (let i = 0; i < configured.length; i++) {
      command.push(configured[i]);
    }
    if (command.length === 0) {
      settingsFailed("");
      return;
    }
    const parts = command[0].split("/");
    const program = parts[parts.length - 1];
    const child = settingsProcessComponent.createObject(root, {
      command: ["setsid"].concat(command),
      program: program
    });
    console.log("noir-shell: audio settings " + program);
    child.running = true;
  }

  Component {
    id: settingsProcessComponent

    Process {
      property string program: ""
      running: false
      onExited: exitCode => {
        if (exitCode === 0) {
          root.settingsSucceeded();
        } else {
          console.warn("noir-shell: audio settings failed " + program);
          root.settingsFailed(program);
        }
        destroy();
      }
    }
  }

  PwObjectTracker {
    objects: {
      const tracked = [];
      if (root.sink) {
        tracked.push(root.sink);
      }
      if (root.source) {
        tracked.push(root.source);
      }
      const list = Pipewire.nodes.values;
      for (let i = 0; i < list.length; i++) {
        if (list[i] && list[i].isStream && list[i].audio !== null) {
          tracked.push(list[i]);
        }
      }
      return tracked;
    }
  }

  Timer {
    id: readyTimer

    interval: 2000
    running: !Pipewire.ready
    onTriggered: {
      root.timedOut = true;
      root.logState();
    }
  }

  Connections {
    target: Pipewire
    function onReadyChanged(): void {
      if (Pipewire.ready) {
        root.timedOut = false;
        root.logState();
      }
    }
  }

  Component.onCompleted: {
    if (Pipewire.ready) {
      logState();
    }
  }
}
