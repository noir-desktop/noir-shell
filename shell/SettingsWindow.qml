import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "lib/blur.js" as BlurLogic
import "lib/screens.js" as Screens
import "lib/widgets.js" as WidgetsLogic
import "ui" as Ui

// Centered Settings window: the same SettingsContent the bar-attached
// panel hosts, in a floating card over the focused output. Created only
// while open: shell.qml wraps it in a Loader behind SettingsPages.
PanelWindow {
  id: root

  anchors {
    left: true
    right: true
    top: true
    bottom: true
  }
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: BlurLogic.namespaceFor("noir-shell-settings-window", Config.barBlur, Config.barBlurBackend)
  WlrLayershell.keyboardFocus: SettingsPages.keybindRecording ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  visible: SettingsPages.windowOpen && SettingsPages.openPresentation === "window"
  BackgroundEffect.blurRegion: BlurLogic.usesRegion(Config.barBlur, Config.barBlurBackend)
    ? cardBlurRegion
    : null

  BlurRegion {
    id: cardBlurRegion

    plate: card
    cornerRadius: card.radius
  }

  readonly property var activeScreens: WidgetSidebar.activeOutput !== ""
    ? Screens.select(Quickshell.screens, WidgetSidebar.activeOutput)
    : []
  readonly property var targetScreen: SettingsPages.targetScreen
    ? SettingsPages.targetScreen
    : (root.activeScreens.length > 0
        ? root.activeScreens[0]
        : WidgetsLogic.widgetScreen(Quickshell.screens, Config.barMonitor))
  screen: root.targetScreen

  readonly property bool animate: Motion.speed("panel") !== 0
  readonly property int cardWidth: Math.min(1180, root.width - 48)
  readonly property int cardHeight: Math.min(760, root.height - 48)

  onVisibleChanged: {
    if (visible) {
      keyScope.forceActiveFocus(Qt.PopupFocusReason);
      if (animate) {
        card.opacity = 0;
        card.scale = 0.97;
        enterAnim.restart();
      } else {
        card.opacity = 1;
        card.scale = 1;
      }
    }
  }

  // A popover opening on any bar while the window is open closes it.
  Connections {
    target: SettingsPages

    function onCloseRequested(): void {
      keyScope.focus = false;
    }
  }

  ParallelAnimation {
    id: enterAnim

    NumberAnimation {
      target: card
      property: "opacity"
      to: 1
      duration: Motion.duration(Motion.fadeMs, "panel")
      easing.type: Easing.OutCubic
    }

    NumberAnimation {
      target: card
      property: "scale"
      to: 1
      duration: Motion.duration(Motion.fadeMs, "panel")
      easing.type: Easing.OutCubic
    }
  }

  Item {
    id: keyScope

    anchors.fill: parent
    focus: true

    Keys.onPressed: event => {
      if (event.key === Qt.Key_Escape && !SettingsPages.keybindRecording) {
        event.accepted = true;
        SettingsPages.close();
      }
    }

    // Backdrop click closes the window.
    MouseArea {
      anchors.fill: parent
      onClicked: SettingsPages.close()
    }

    // The shadow is drawn under the card too, so a translucent card shows it
    // through as a darker inner layer; only an opaque card casts one. (In rule
    // mode the compositor blur rule also blurs the halo.)
    MultiEffect {
      visible: card.color.a >= 0.95
      anchors.fill: card
      source: card
      autoPaddingEnabled: true
      shadowEnabled: true
      shadowColor: "black"
      shadowOpacity: 0.45
      shadowBlur: 0.85
      shadowVerticalOffset: 12
    }

    Rectangle {
      id: card

      anchors.centerIn: parent
      width: root.cardWidth
      height: root.cardHeight
      radius: Config.frameRadius
      color: Qt.alpha(Theme.background, Config.barOpacity < 1 ? Config.barOpacity : (Config.barBlur ? 0.72 : 1))

      // Absorb clicks inside the card so they don't hit the backdrop.
      MouseArea {
        anchors.fill: parent
      }

      SettingsContent {
        anchors.fill: parent
        anchors.margins: 12
        showClose: true
        onCloseRequested: SettingsPages.close()
      }
    }
  }
}
