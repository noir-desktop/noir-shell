import QtQuick
import QtQuick.Effects
import Quickshell

// One shared anchored panel. It opens upward from its trigger item with a
// spring entry (a slight overshoot) and closes at the same pace without one.
// Escape closes it; other keys reach handleKey, which the content overrides.
QtObject {
  id: root

  required property Item trigger
  property string panelId: ""
  property bool open: false
  property string title: ""
  property int contentWidth: 280
  property int contentPadding: 16
  property Component trailing
  property bool durationEntry: false
  property int entryMs: 160
  property string motionSurface: "panel"
  property alias visible: popup.visible
  default property alias content: contentSlot.data
  readonly property bool topEdge: Quickshell.env("NOIR_SHELL_BAR_EDGE") === "top"
  readonly property real startY: topEdge ? -Motion.riseDistance : Motion.riseDistance

  function handleKey(event: var): void {
  }

  function logOpen(): void {
    if (panelId !== "") {
      console.log("noir-shell: panel " + panelId + " open");
    }
  }

  function logClosed(): void {
    if (panelId !== "") {
      console.log("noir-shell: panel " + panelId + " closed");
    }
  }

  function animateShow(): void {
    entryRise.stop();
    exitRise.stop();
    riseAnim.stop();
    fade.stop();
    const speed = Motion.speed(root.motionSurface);
    if (speed === 0) {
      contentBox.y = 0;
      contentBox.opacity = 1;
    } else if (root.durationEntry) {
      riseAnim.to = 0;
      riseAnim.duration = Motion.duration(root.entryMs, root.motionSurface);
      riseAnim.restart();
      fade.to = 1;
      fade.duration = Motion.duration(root.entryMs, root.motionSurface);
      fade.restart();
    } else {
      entryRise.to = 0;
      entryRise.restart();
      fade.to = 1;
      fade.duration = Motion.duration(Motion.blendMs, root.motionSurface);
      fade.restart();
    }
    frame.forceActiveFocus(Qt.PopupFocusReason);
    logOpen();
  }

  function animateHide(): void {
    entryRise.stop();
    exitRise.stop();
    riseAnim.stop();
    fade.stop();
    priv.closing = true;
    const speed = Motion.speed(root.motionSurface);
    if (speed === 0) {
      finishHide();
    } else if (root.durationEntry) {
      riseAnim.to = root.startY;
      riseAnim.duration = Motion.duration(root.entryMs, root.motionSurface);
      riseAnim.restart();
      fade.to = 0;
      fade.duration = Motion.duration(root.entryMs, root.motionSurface);
      fade.restart();
    } else {
      exitRise.to = root.startY;
      exitRise.restart();
      fade.to = 0;
      fade.duration = Motion.duration(Motion.blendMs, root.motionSurface);
      fade.restart();
    }
  }

  function closeNow(): void {
    if (!open && !popup.visible) {
      return;
    }
    entryRise.stop();
    exitRise.stop();
    riseAnim.stop();
    fade.stop();
    const wasVisible = popup.visible;
    priv.closing = false;
    contentBox.y = root.startY;
    contentBox.opacity = 0;
    popup.visible = false;
    open = false;
    if (wasVisible) {
      logClosed();
    }
  }

  function finishHide(): void {
    contentBox.y = root.startY;
    contentBox.opacity = 0;
    priv.closing = false;
    popup.visible = false;
    logClosed();
    root.trigger.forceActiveFocus(Qt.PopupFocusReason);
  }

  onOpenChanged: {
    if (open) {
      priv.closing = false;
      popup.visible = true;
      animateShow();
    } else if (popup.visible) {
      animateHide();
    }
  }

  property list<QtObject> _internals: [
    QtObject {
      id: priv

      property bool closing: false
    },

    SpringAnimation {
      id: entryRise

      target: contentBox
      property: "y"
      spring: Motion.stiffness
      damping: Motion.damping
      mass: Motion.mass
    },

    SpringAnimation {
      id: exitRise

      target: contentBox
      property: "y"
      spring: Motion.stiffness
      damping: 1.0
      mass: Motion.mass
    },

    NumberAnimation {
      id: riseAnim

      target: contentBox
      property: "y"
      duration: 160
      easing.type: Easing.OutCubic
    },

    NumberAnimation {
      id: fade

      target: contentBox
      property: "opacity"
      duration: Motion.blendMs
      alwaysRunToEnd: true
      onStopped: {
        if (priv.closing && !root.open) {
          root.finishHide();
        }
      }
    },

    PopupWindow {
      id: popup

    anchor.item: root.trigger
    anchor.edges: root.topEdge ? Edges.Bottom : Edges.Top
    anchor.gravity: root.topEdge ? Edges.Bottom : Edges.Top
    anchor.adjustment: PopupAdjustment.Slide
    color: "transparent"
    visible: false
    grabFocus: true

    readonly property int triggerInset: Math.max(0, Math.round((Config.barHeight - root.trigger.height) / 2))

    implicitWidth: frame.implicitWidth + 8
    implicitHeight: frame.implicitHeight + 28 + triggerInset

    onVisibleChanged: {
      if (!visible && root.open) {
        // Hidden from the outside (a click outside with grabFocus): this one
        // path skips the exit animation, which is accepted.
        priv.closing = false;
        entryRise.stop();
        exitRise.stop();
        riseAnim.stop();
        fade.stop();
        contentBox.y = root.startY;
        contentBox.opacity = 0;
        root.open = false;
        root.logClosed();
      }
    }

    Item {
      id: contentBox

      width: popup.implicitWidth
      height: popup.implicitHeight
      y: root.startY
      opacity: 0

      MultiEffect {
        anchors.fill: frame
        source: frame
        autoPaddingEnabled: true
        shadowEnabled: true
        shadowColor: "black"
        shadowOpacity: 0.4
        shadowBlur: 0.8
        shadowVerticalOffset: 8
      }

      Rectangle {
        id: frame

        x: 4
        y: root.topEdge ? 4 : 24
        width: root.contentWidth + root.contentPadding * 2
        height: layout.implicitHeight + root.contentPadding * 2
        implicitWidth: root.contentWidth + root.contentPadding * 2
        implicitHeight: layout.implicitHeight + root.contentPadding * 2
        radius: 16
        color: Config.barBlur ? Qt.alpha(Theme.neutral, 0.72) : Theme.neutral
        border.width: 1
        border.color: Theme.border

        Keys.onPressed: event => {
          if (event.key === Qt.Key_Escape) {
            root.open = false;
            event.accepted = true;
          } else {
            root.handleKey(event);
          }
        }

        Column {
          id: layout

          anchors.top: parent.top
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.margins: root.contentPadding
          spacing: titleRow.visible ? 12 : 0

          Item {
            id: titleRow

            visible: root.title !== ""
            width: parent.width
            height: visible ? 32 : 0

            Text {
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 18
              font.weight: Font.DemiBold
              text: root.title
              Accessible.role: Accessible.Heading
              Accessible.name: text
            }

            Loader {
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              sourceComponent: root.trailing
            }
          }

          Item {
            id: contentSlot

            width: root.contentWidth
            height: childrenRect.height
          }
        }
      }
    }
  }
  ]
}
