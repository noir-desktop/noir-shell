import QtQuick
import QtQuick.Effects
import Quickshell

// One shared anchored panel. It opens upward from its trigger item with a
// spring entry (a slight overshoot) and closes at the same pace without one.
// Escape closes it; other keys reach handleKey, which the content overrides.
PopupWindow {
  id: root

  required property Item trigger
  property string panelId: ""
  property bool open: false
  property string title: ""
  property int contentWidth: 280
  property Component trailing
  default property alias content: contentSlot.data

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
    fade.stop();
    const speed = Motion.speed("panel");
    if (speed === 0) {
      contentBox.y = 0;
      contentBox.opacity = 1;
    } else {
      entryRise.to = 0;
      entryRise.restart();
      fade.to = 1;
      fade.duration = Motion.duration(Motion.blendMs, "panel");
      fade.restart();
    }
    frame.forceActiveFocus(Qt.PopupFocusReason);
    logOpen();
  }

  function animateHide(): void {
    entryRise.stop();
    exitRise.stop();
    fade.stop();
    priv.closing = true;
    const speed = Motion.speed("panel");
    if (speed === 0) {
      finishHide();
    } else {
      exitRise.to = Motion.riseDistance;
      exitRise.restart();
      fade.to = 0;
      fade.duration = Motion.duration(Motion.blendMs, "panel");
      fade.restart();
    }
  }

  function finishHide(): void {
    contentBox.y = Motion.riseDistance;
    contentBox.opacity = 0;
    priv.closing = false;
    visible = false;
    logClosed();
    trigger.forceActiveFocus(Qt.PopupFocusReason);
  }

  anchor.item: trigger
  anchor.edges: Edges.Top | Edges.Right
  anchor.gravity: Edges.Top | Edges.Left
  anchor.adjustment: PopupAdjustment.Slide
  color: "transparent"
  visible: false
  grabFocus: true

  implicitWidth: frame.implicitWidth + 48
  implicitHeight: frame.implicitHeight + 56

  // Internal objects stay out of the default content slot: only the
  // content assigned by the panel user lands in contentSlot.
  data: [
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
      damping: 2 * Math.sqrt(Motion.stiffness * Motion.mass)
      mass: Motion.mass
    },

    NumberAnimation {
      id: fade

      target: contentBox
      property: "opacity"
      duration: Motion.blendMs
      onStopped: {
        if (priv.closing && !root.open) {
          root.finishHide();
        }
      }
    },

    Item {
      id: contentBox

      width: parent.width
      height: parent.height
      y: Motion.riseDistance
      opacity: 0

      MultiEffect {
        anchors.fill: parent
        anchors.margins: 24
        anchors.bottomMargin: 32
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

        x: 24
        y: 24
        width: root.contentWidth + 32
        height: layout.implicitHeight + 32
        implicitWidth: root.contentWidth + 32
        implicitHeight: layout.implicitHeight + 32
        radius: 16
        color: Theme.neutral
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
          anchors.margins: 16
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
  ]

  onOpenChanged: {
    if (open) {
      priv.closing = false;
      visible = true;
      animateShow();
    } else if (visible) {
      animateHide();
    }
  }

  onVisibleChanged: {
    if (!visible && open) {
      // Hidden from the outside (a click outside with grabFocus): this one
      // path skips the exit animation, which is accepted.
      priv.closing = false;
      entryRise.stop();
      exitRise.stop();
      fade.stop();
      contentBox.y = Motion.riseDistance;
      contentBox.opacity = 0;
      open = false;
      logClosed();
    }
  }

}
