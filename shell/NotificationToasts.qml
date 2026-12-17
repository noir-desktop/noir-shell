import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "lib/frame.js" as FrameLogic
import "lib/notifications.js" as Logic
import "lib/placement.js" as Placement
import "lib/screens.js" as Screens
import "ui" as Ui

PanelWindow {
  id: root

  readonly property string monitor: Config.barMonitor
  property string focusedOutput: ""
  readonly property var targetScreens: monitor !== ""
    ? Screens.select(Quickshell.screens, monitor)
    : Screens.select(Quickshell.screens, focusedOutput)
  readonly property string edge: Placement.barEdge(Quickshell.env("NOIR_SHELL_BAR_EDGE"))
  readonly property string direction: Placement.panelEdge(edge)
  readonly property var frameGeom: FrameLogic.computeInsets({
    screenWidth: screen ? screen.width : 1920,
    screenHeight: screen ? screen.height : 1080,
    style: Config.frameStyle,
    layout: Config.barLayout,
    singleEdge: edge,
    barHeight: Config.barHeight,
    barHeightExplicit: Config.barHeightExplicit,
    frameBorder: Config.frameBorder,
    frameRadius: Config.frameRadius
  })
  readonly property var desiredIds: Notifications.toastIds
  readonly property int animationMs: Motion.duration(Motion.blendMs, "notification")
  readonly property int maxHeight: screen ? Math.max(1, screen.height - margins.top - margins.bottom) : 1
  property int lastNonemptyHeight: 12

  onDesiredIdsChanged: Qt.callLater(syncToasts)
  onScreenChanged: Qt.callLater(syncToasts)
  Component.onCompleted: syncToasts()

  Process {
    running: root.monitor === ""
    command: ["umbriel", "subscribe", "workspaces"]

    stdout: SplitParser {
      onRead: data => {
        const output = Screens.focusedOutput(data);
        if (output !== "") {
          root.focusedOutput = output;
        }
      }
    }
  }

  Connections {
    target: Config
    function onBarBlurChanged(): void {
      if (root.visible) {
        root.visible = false;
        Qt.callLater(() => {
          root.visible = toastModel.count > 0;
        });
      }
    }
  }

  Connections {
    target: Notifications
    function onOpenPanelChanged(): void { Qt.callLater(root.syncToasts); }
    function onSoundSyncRequested(): void { Qt.callLater(root.syncToasts); }
  }

  function playChime(): void {
    if (chimeProcess.running) {
      return;
    }
    chimeProcess.didStart = false;
    chimeProcess.timedOut = false;
    chimeProcess.command = ["pw-play", "--media-role=Notification", "--volume=0.35", Quickshell.shellPath("sounds/notification.wav")];
    chimeProcess.running = true;
    killTimer.restart();
  }

  function drainSound(): void {
    const candidates = Notifications.soundCandidates;
    Notifications.soundCandidates = [];
    if (candidates.length === 0) {
      return;
    }
    if (!Logic.soundShouldPlay(candidates, desiredIds, {
      dnd: Notifications.dnd,
      hasOutput: screen !== null,
      centerOpen: Notifications.openPanel !== null,
      windowVisible: root.visible,
      busy: chimeProcess.running
    })) {
      return;
    }
    playChime();
  }

  function syncToasts(): void {
    Logic.syncModel(toastModel, desiredIds);
    if (screen === null || Notifications.openPanel || (toastModel.count === 0 && animationMs === 0)) {
      exitTimer.stop();
      visible = false;
    } else if (toastModel.count > 0) {
      exitTimer.stop();
      visible = true;
    } else if (visible) {
      exitTimer.restart();
    }
    drainSound();
  }

  screen: targetScreens.length > 0 ? targetScreens[0] : null
  visible: false

  anchors {
    right: true
    top: edge !== "bottom"
    bottom: edge === "bottom"
  }

  margins {
    right: Config.frameStyle === "edge" ? frameGeom.insets.right + 8 : (edge === "right" ? Config.barHeight + 8 : 0)
    top: Config.frameStyle === "edge" ? frameGeom.insets.top + 8 : (edge === "top" ? Config.barHeight + 8 : 8)
    bottom: Config.frameStyle === "edge" ? frameGeom.insets.bottom + 8 : (edge === "bottom" ? Config.barHeight + 8 : 8)
  }

  implicitWidth: edge === "right" ? 412 : 424
  implicitHeight: toastModel.count > 0 ? maxHeight : 0
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: Config.barBlur ? "noir-shell-notifications" : "noir-shell-notifications-noblur"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  mask: Region {
    Region {
      item: stack.firstCard
    }
    Region {
      item: stack.secondCard
    }
    Region {
      item: stack.thirdCard
    }
  }

  ListModel { id: toastModel }

  Timer {
    id: exitTimer
    interval: root.animationMs
    onTriggered: root.visible = false
  }

  Timer {
    id: killTimer

    interval: 2000
    repeat: false
    onTriggered: {
      if (chimeProcess.running) {
        chimeProcess.timedOut = true;
        chimeProcess.signal(9);
        console.warn("noir-shell: notification sound failed");
      }
    }
  }

  Process {
    id: chimeProcess

    property bool didStart: false
    property bool timedOut: false

    onStarted: didStart = true
    onRunningChanged: {
      if (!running && !didStart) {
        killTimer.stop();
        console.warn("noir-shell: notification sound failed");
      }
    }
    onExited: exitCode => {
      killTimer.stop();
      if (!timedOut && exitCode !== 0) {
        console.warn("noir-shell: notification sound failed");
      }
    }
  }

  ListView {
    id: stack

    property Item firstCard: null
    property Item secondCard: null
    property Item thirdCard: null

    function updateMask() {
      firstCard = itemAtIndex(0);
      secondCard = itemAtIndex(1);
      thirdCard = itemAtIndex(2);
    }

    width: 400
    height: root.height
    anchors.right: parent.right
    anchors.rightMargin: root.edge === "right" ? 0 : 12
    interactive: contentHeight > height
    cacheBuffer: 1024
    verticalLayoutDirection: root.edge === "bottom" ? ListView.BottomToTop : ListView.TopToBottom
    spacing: 8
    model: toastModel

    onCountChanged: Qt.callLater(updateMask)

    removeDisplaced: Transition {
      NumberAnimation {
        property: "y"
        duration: root.animationMs
        easing.type: Easing.OutCubic
      }
    }
    remove: Transition {
      ScriptAction { script: FrameProbe.begin("toast:exit") }
      Ui.EaseNumber { property: "opacity"; to: 0; kind: "exit"; surface: "notification" }
    }

    delegate: NotificationCard {
      required property int entryKey
      readonly property var liveEntry: Notifications.entryById(entryKey)

      entry: null
      toastActive: root.desiredIds.includes(entryKey)
      isNewest: root.desiredIds[0] === entryKey
      startDirection: root.direction
      onLiveEntryChanged: {
        if (liveEntry) {
          entry = liveEntry;
        }
      }
      Component.onCompleted: {
        entry = liveEntry;
        Qt.callLater(stack.updateMask);
      }
    }
  }
}
