import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "lib/audio.js" as AudioLogic
import "lib/frame.js" as FrameLogic
import "lib/osd.js" as OsdLogic
import "lib/screens.js" as Screens
import "ui" as Ui

// Centered on-screen indicator for hardware key presses: volume,
// brightness and mute. Shows one card at a time above the bottom bar
// on the focused output and takes no input.
PanelWindow {
  id: root

  readonly property string monitor: Config.barMonitor
  property string focusedOutput: ""
  readonly property var targetScreens: monitor !== ""
    ? Screens.select(Quickshell.screens, monitor)
    : Screens.select(Quickshell.screens, focusedOutput)
  readonly property string edge: FrameLogic.attachEdge(Config.barEdges, Config.frameStyle, PluginHost.barItems, Osd.kind === "brightness" ? "brightness" : "audio")
  readonly property var frameGeom: FrameLogic.computeInsets({
    screenWidth: screen ? screen.width : 1920,
    screenHeight: screen ? screen.height : 1080,
    style: Config.frameStyle,
    edgeModes: Config.barEdges,
    barHeight: Config.barHeight,
    barHeightExplicit: Config.barHeightExplicit,
    frameBorder: Config.frameBorder,
    frameRadius: Config.frameRadius
  })
  readonly property string place: OsdLogic.normalizePosition(Config.osdPosition)
  readonly property int offsetTop: Config.frameStyle === "edge"
    ? frameGeom.insets.top + 16
    : Config.barHeight + 16
  readonly property int offsetBottom: Config.frameStyle === "edge"
    ? frameGeom.insets.bottom + 16
    : Config.barHeight + 16
  readonly property int animationMs: Motion.duration(Motion.blendMs, "osd")

  readonly property string iconName: Osd.kind === "brightness"
    ? "sun"
    : (Osd.kind === "muted" ? "volume-x" : AudioLogic.iconName(Osd.percent / 100, false))
  readonly property string label: Osd.kind === "brightness"
    ? qsTr("Brightness")
    : (Osd.kind === "muted" ? qsTr("Muted") : qsTr("Volume"))

  function sync(): void {
    if (Osd.active) {
      exitAnim.stop();
      exitTimer.stop();
      visible = true;
      if (animationMs > 0) {
        enterAnim.restart();
      } else {
        card.opacity = 1;
        card.riseOffset = 0;
      }
    } else if (visible) {
      enterAnim.stop();
      if (animationMs > 0) {
        exitAnim.restart();
        exitTimer.restart();
      } else {
        visible = false;
      }
    }
  }

  function playSound(showKind: string): void {
    if (!OsdLogic.soundShouldPlay(showKind, soundProcess.running)) {
      return;
    }
    soundProcess.didStart = false;
    soundProcess.timedOut = false;
    soundProcess.command = ["pw-play", "--media-role=Event", "--volume=0.35", Quickshell.shellPath("sounds/volume.wav")];
    soundProcess.running = true;
    soundKillTimer.restart();
  }

  // The focused output comes from the one `noir-compat` client; it only
  // matters while no fixed monitor is configured.
  function trackFocusedOutput(line: string): void {
    if (root.monitor !== "") {
      return;
    }
    const output = Screens.focusedOutput(line);
    if (output !== "") {
      root.focusedOutput = output;
    }
  }

  Connections {
    target: CompatClient

    function onWorkspacesLine(line: string): void {
      root.trackFocusedOutput(line);
    }
  }

  Connections {
    target: Osd
    function onActiveChanged(): void { root.sync(); }
    function onShown(showKind: string): void { root.playSound(showKind); }
  }

  // A Loader creates this window after Osd.active is already true, so no
  // onActiveChanged fires: sync here and replay the sound the window
  // missed while it did not exist.
  Component.onCompleted: {
    if (CompatClient.lastWorkspacesLine !== "") {
      root.trackFocusedOutput(CompatClient.lastWorkspacesLine);
    }
    root.sync();
    if (Osd.active) {
      root.playSound(Osd.kind);
    }
  }

  screen: targetScreens.length > 0 ? targetScreens[0] : null
  visible: false

  anchors {
    left: true
    right: true
    top: true
    bottom: true
  }

  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: Config.barBlur ? "noir-shell-osd" : "noir-shell-osd-noblur"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  mask: Region {
    item: card
  }

  Item {
    anchors.fill: parent

    Rectangle {
      id: card

      property real riseOffset: 8

      width: 336
      height: layout.implicitHeight + 32
      x: Math.round((parent.width - width) / 2)
      y: root.place === "top" ? root.offsetTop : root.place === "center" ? Math.round((parent.height - height) / 2) : parent.height - height - root.offsetBottom
      radius: 16
      color: Theme.background
      border.width: 1
      border.color: Theme.border
      opacity: 0

      transform: Translate {
        y: card.riseOffset
      }

      Accessible.role: Accessible.Alert
      Accessible.name: root.label + " " + Osd.percent + "%"

      Column {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: 16
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 8

        Item {
          width: parent.width
          height: 20

          Ui.Icon {
            id: headerIcon
            name: root.iconName
            tint: Theme.foreground
            width: 18
            height: 18
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
          }

          Text {
            text: root.label
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.Medium
            textFormat: Text.PlainText
            anchors.left: headerIcon.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
          }

          Text {
            text: Osd.percent + "%"
            color: Theme.mutedForeground
            font.family: "JetBrains Mono"
            font.pixelSize: 12
            textFormat: Text.PlainText
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
          }
        }

        Rectangle {
          width: parent.width
          height: 4
          radius: 2
          color: Theme.border

          Rectangle {
            width: parent.width * (Osd.percent / 100)
            height: parent.height
            radius: 2
            color: Theme.primary
            visible: Osd.kind !== "muted"
          }
        }
      }
    }
  }

  ParallelAnimation {
    id: enterAnim

    NumberAnimation {
      target: card
      property: "opacity"
      to: 1
      duration: root.animationMs
      easing.type: Easing.OutCubic
    }
    NumberAnimation {
      target: card
      property: "riseOffset"
      to: 0
      duration: root.animationMs
      easing.type: Easing.OutCubic
    }
  }

  NumberAnimation {
    id: exitAnim
    target: card
    property: "opacity"
    to: 0
    duration: root.animationMs
    easing.type: Easing.OutCubic
  }

  Timer {
    id: exitTimer
    interval: root.animationMs
    onTriggered: root.visible = false
  }

  Timer {
    id: soundKillTimer

    interval: 2000
    repeat: false
    onTriggered: {
      if (soundProcess.running) {
        soundProcess.timedOut = true;
        soundProcess.signal(9);
        console.warn("noir-shell: volume osd sound failed");
      }
    }
  }

  Process {
    id: soundProcess

    property bool didStart: false
    property bool timedOut: false

    onStarted: didStart = true
    onRunningChanged: {
      if (!running && !didStart) {
        soundKillTimer.stop();
        console.warn("noir-shell: volume osd sound failed");
      }
    }
    onExited: exitCode => {
      soundKillTimer.stop();
      if (!timedOut && exitCode !== 0) {
        console.warn("noir-shell: volume osd sound failed");
      }
    }
  }
}
