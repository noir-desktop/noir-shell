pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "lib/blur.js" as BlurLogic
import "lib/session.js" as SessionLogic
import "ui" as Ui

// Session menu: a centered card over a dimmed backdrop with Lock, Sleep,
// Restart, Shutdown and Logout as large icon tiles in one row. The card
// springs in with an elastic overshoot and the tiles pop in one after
// another. Left and Right (or Up and Down) move the selection, Enter or
// Space runs it, Escape or a click outside closes. The selection starts
// empty every time the menu opens. The window sits on the output of the
// bar whose button opened it.
Item {
  id: root

  // Kept from the old panel so Bar.qml loads this menu the same way.
  property Item trigger: null
  property var barWindow: null
  property string barEdge: "bottom"

  property bool open: false
  property int selectedIndex: -1
  readonly property string panelId: "session"
  readonly property bool animate: Motion.speed("panel") !== 0
  readonly property int tileSize: 120
  readonly property int tileGap: 12
  readonly property int cardPadding: 20
  // 0 closed, 1 settled; the spring pushes it past 1 on the way in.
  property real reveal: 0
  property bool shown: false

  function closeNow(): void {
    root.open = false;
  }

  function activateSelected(): void {
    if (root.selectedIndex < 0 || root.selectedIndex >= SessionLogic.ACTIONS.length) {
      return;
    }
    const action = SessionLogic.ACTIONS[root.selectedIndex].id;
    Session.run(action);
    root.open = false;
  }

  function handleKey(event: var): void {
    const last = SessionLogic.ACTIONS.length - 1;
    switch (event.key) {
    case Qt.Key_Left:
    case Qt.Key_Up:
      root.selectedIndex = root.selectedIndex < 0
        ? last
        : SessionLogic.moveSelection(root.selectedIndex, -1, SessionLogic.ACTIONS.length);
      break;
    case Qt.Key_Right:
    case Qt.Key_Down:
    case Qt.Key_Tab:
      root.selectedIndex = root.selectedIndex < 0
        ? 0
        : SessionLogic.moveSelection(root.selectedIndex, 1, SessionLogic.ACTIONS.length);
      break;
    case Qt.Key_Backtab:
      root.selectedIndex = root.selectedIndex < 0
        ? last
        : SessionLogic.moveSelection(root.selectedIndex, -1, SessionLogic.ACTIONS.length);
      break;
    case Qt.Key_Home:
      root.selectedIndex = 0;
      break;
    case Qt.Key_End:
      root.selectedIndex = last;
      break;
    case Qt.Key_Return:
    case Qt.Key_Enter:
    case Qt.Key_Space:
      root.activateSelected();
      break;
    case Qt.Key_Escape:
      root.open = false;
      break;
    default:
      return;
    }
    event.accepted = true;
  }

  onOpenChanged: {
    if (root.open) {
      root.selectedIndex = -1;
      closeAnim.stop();
      root.shown = true;
      if (root.animate) {
        root.reveal = 0;
        openAnim.restart();
      } else {
        root.reveal = 1;
      }
    } else {
      openAnim.stop();
      if (root.animate) {
        closeAnim.restart();
      } else {
        root.reveal = 0;
        root.shown = false;
      }
    }
  }

  SpringAnimation {
    id: openAnim

    target: root
    property: "reveal"
    to: 1
    spring: Motion.springStiffness * Motion.speed("panel")
    damping: Motion.springDamping
    mass: Motion.springMass
    epsilon: 0.004
  }

  NumberAnimation {
    id: closeAnim

    target: root
    property: "reveal"
    to: 0
    duration: Motion.duration(150, "panel")
    easing.type: Easing.InCubic
    onFinished: {
      if (!root.open) {
        root.shown = false;
      }
    }
  }

  PanelWindow {
    id: win

    screen: root.barWindow ? root.barWindow.screen : null
    anchors {
      left: true
      right: true
      top: true
      bottom: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: root.shown
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: BlurLogic.namespaceFor("noir-shell-session", Config.barBlur, Config.barBlurBackend)
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: BlurLogic.usesRegion(Config.barBlur, Config.barBlurBackend)
      ? cardBlurRegion
      : null

    BlurRegion {
      id: cardBlurRegion

      plate: card
      cornerRadius: card.radius
    }

    onVisibleChanged: {
      if (win.visible) {
        keyScope.forceActiveFocus();
      }
    }

    Rectangle {
      anchors.fill: parent
      color: Qt.alpha("#000000", 0.5 * Math.max(0, Math.min(1, root.reveal)))

      MouseArea {
        anchors.fill: parent
        onClicked: root.open = false
      }
    }

    Item {
      id: keyScope

      anchors.fill: parent
      focus: true
      Accessible.role: Accessible.Dialog
      Accessible.name: qsTr("Session")
      Keys.onPressed: event => root.handleKey(event)
    }

    Rectangle {
      id: card

      anchors.centerIn: parent
      width: tiles.width + root.cardPadding * 2
      height: tiles.height + root.cardPadding * 2
      radius: Math.min(Config.frameRadius + 12, 32)
      color: Qt.alpha(Theme.background, Config.barOpacity < 1 ? Config.barOpacity : (Config.barBlur ? 0.78 : 1))
      border.width: 1
      border.color: Qt.alpha(Theme.foreground, 0.1)
      opacity: Math.max(0, Math.min(1, root.reveal * 1.6))
      // Squashes in from a flat pill and overshoots past full size.
      scale: 0.62 + 0.38 * root.reveal
      transform: Scale {
        origin.x: card.width / 2
        origin.y: card.height / 2
        yScale: 0.7 + 0.3 * Math.min(1.15, root.reveal)
      }

      MouseArea {
        anchors.fill: parent
      }

      Row {
        id: tiles

        anchors.centerIn: parent
        spacing: root.tileGap

        Repeater {
          model: SessionLogic.ACTIONS

          Item {
            id: tile

            required property int index
            required property var modelData

            readonly property bool selected: tile.index === root.selectedIndex
            readonly property color accent: tile.modelData.destructive ? Theme.destructive : Theme.primary
            // Each tile starts a little later than the one before it.
            readonly property real local: (root.reveal - tile.index * 0.07) / (1 - tile.index * 0.07)

            width: root.tileSize
            height: root.tileSize
            opacity: Math.max(0, Math.min(1, tile.local * 1.4))
            scale: Math.max(0, tile.local)
            transformOrigin: Item.Center
            Accessible.role: Accessible.Button
            Accessible.name: tile.modelData.label
            Accessible.onPressAction: {
              root.selectedIndex = tile.index;
              root.activateSelected();
            }

            Rectangle {
              id: plate

              anchors.fill: parent
              radius: 22
              color: tile.selected
                ? Qt.alpha(tile.accent, 0.22)
                : Qt.alpha(Theme.foreground, 0.05)
              border.width: tile.selected ? 1 : 0
              border.color: Qt.alpha(tile.accent, 0.55)
              scale: tile.selected ? 1.06 : 1

              Behavior on color {
                Ui.EaseColor {
                  kind: "hover"
                  surface: "panel"
                }
              }

              Behavior on scale {
                SpringAnimation {
                  spring: Motion.springStiffness * Motion.speed("panel")
                  damping: Motion.springDamping
                  mass: Motion.springMass
                  epsilon: 0.002
                }
              }
            }

            Column {
              anchors.centerIn: parent
              spacing: 10
              scale: plate.scale

              Ui.Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 44
                height: 44
                name: tile.modelData.icon
                tint: tile.modelData.destructive ? Theme.destructive : Theme.foreground
              }

              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: tile.modelData.destructive ? Theme.destructive : Theme.foreground
                font.family: "Inter"
                font.pixelSize: 14
                font.weight: Font.Medium
                text: tile.modelData.label
              }
            }

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onEntered: root.selectedIndex = tile.index
              onExited: {
                if (root.selectedIndex === tile.index) {
                  root.selectedIndex = -1;
                }
              }
              onClicked: {
                root.selectedIndex = tile.index;
                root.activateSelected();
              }
            }
          }
        }
      }
    }
  }
}
