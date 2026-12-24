import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Io
import "lib/settings.js" as SettingsLogic
import "ui" as Ui

// Theme and Colors settings page: one card with the theme file row. The
// theme list comes from `ls` on the shipped and user directories, because
// Quickshell has no folder model. A pick writes `config.json` through
// Config.setKey and Theme.qml applies it live.
Item {
  id: root

  property bool saveError: false
  property bool glassError: false
  property int opacityDraft: Math.round(Config.barOpacity * 100)

  property var shippedNames: []
  property var userNames: []
  property int pendingLoads: 0
  property int loadBatch: 0
  property bool quietRefresh: false

  width: parent.width
  implicitHeight: pageColumn.implicitHeight

  function mergedModel(): var {
    return SettingsLogic.mergeThemes(root.shippedNames, root.userNames);
  }

  function requestThemes(quiet: bool): void {
    root.loadBatch++;
    shippedProcess.batch = root.loadBatch;
    userProcess.batch = root.loadBatch;
    root.quietRefresh = quiet;
    root.pendingLoads = 2;
    shippedProcess.running = true;
    userProcess.running = true;
  }

  function finishLoad(names: var, isUser: bool, batch: int): void {
    if (batch !== root.loadBatch) {
      return;
    }
    if (isUser) {
      root.userNames = names;
    } else {
      root.shippedNames = names;
    }
    root.pendingLoads--;
    if (root.pendingLoads === 0 && !root.quietRefresh) {
      console.log("noir-shell: settings themes " + root.mergedModel().length);
    }
  }


  function writeOpacity(): void {
    const next = Math.round(opacitySlider.value) / 100;
    if (Math.abs(next - Config.barOpacity) < 0.005) {
      return;
    }
    Config.setKey(["bar", "opacity"], next);
  }

  function writeRadiusValue(next: real): void {
    const rounded = Math.round(next);
    if (rounded === Config.frameRadius) {
      return;
    }
    Config.setKey(["frame", "radius"], rounded);
  }

  function pick(name: string): void {
    root.saveError = false;
    if (name === Config.theme) {
      return;
    }
    Config.setKey(["theme"], name);
  }

  Component.onCompleted: {
    opacitySlider.value = Math.round(Config.barOpacity * 100);
    radiusSliderCtl.sync(Config.frameRadius);
    root.requestThemes(false);
  }

  Connections {
    target: Config

    function onBarOpacityChanged(): void {
      if (!opacitySlider.pressed && !opacityTimer.running) {
        const pct = Math.round(Config.barOpacity * 100);
        opacitySlider.value = pct;
        root.opacityDraft = pct;
      }
    }

    function onFrameRadiusChanged(): void {
      if (!radiusSliderCtl.slider.pressed && !radiusSliderCtl.pending) {
        radiusSliderCtl.sync(Config.frameRadius);
      }
    }

    function onSaveFailed(): void {
      root.saveError = true;
      root.glassError = true;
    }
  }

  Connections {
    target: themeSelect

    function onOpenChanged(): void {
      if (themeSelect.open) {
        root.requestThemes(true);
      }
    }
  }

  Column {
    id: pageColumn

    width: parent.width
    spacing: 8

    Ui.Card {
      id: card

      width: parent.width
      title: qsTr("Theme and Colors")

      Ui.Row {
        width: parent.width
        label: qsTr("Theme file")
        description: Config.theme + ".json"
        descriptionMono: true
        errorText: root.saveError ? qsTr("Could not save the setting") : ""

        Ui.Select {
          id: themeSelect

          model: root.mergedModel()
          currentValue: Config.theme
          accessibleName: qsTr("Theme file")
          onActivated: index => root.pick(themeSelect.currentValue)
        }
      }
    }

    Ui.Card {
      width: parent.width
      title: qsTr("Glass")

      Ui.Row {
        width: parent.width
        label: qsTr("Opacity")
        description: qsTr("10% to 100%")

        Row {
          spacing: 12

          Ui.Slider {
            id: opacitySlider

            anchors.verticalCenter: parent.verticalCenter
            width: 240
            from: 10
            to: 100
            stepSize: 5
            keyStep: 5
            snapMode: Controls.Slider.SnapAlways
            accessibleName: qsTr("Shell opacity")
            accessibleDescription: root.opacityDraft + "%"

            onMoved: {
              root.opacityDraft = Math.round(opacitySlider.value);
              root.glassError = false;
              opacityTimer.restart();
            }
            onPressedChanged: {
              if (!opacitySlider.pressed) {
                opacityTimer.stop();
                root.writeOpacity();
              }
            }
            Keys.onPressed: event => {
              if (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                opacityTimer.restart();
              }
            }
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 48
            horizontalAlignment: Text.AlignRight
            color: Theme.foreground
            font.family: "JetBrains Mono"
            font.pixelSize: 12
            text: root.opacityDraft + "%"
          }
        }
      }

      SettingsSlider {
        id: radiusSliderCtl

        width: parent.width
        label: qsTr("Corner radius")
        description: Config.frameStyle === "floating"
          ? qsTr("Requires Edge frame style")
          : qsTr("0 to 40 px")
        enabled: Config.frameStyle === "edge"
        opacity: enabled ? 1 : 0.45
        from: 0
        to: 40
        unit: " px"
        onCommit: value => {
          root.glassError = false;
          root.writeRadiusValue(value);
        }
      }

      Ui.Row {
        width: parent.width
        label: qsTr("Blur")
        description: qsTr("Translucent glass on bars, widgets, menus and windows")

        Ui.Toggle {
          checked: Config.barBlur
          Accessible.name: qsTr("Shell blur")
          onToggled: {
            root.glassError = false;
            Config.setKey(["bar", "blur"], checked);
          }
        }
      }

      Ui.Row {
        width: parent.width
        label: qsTr("Blur backend")
        description: qsTr("How the compositor blurs translucent surfaces")

        Ui.Select {
          id: blurBackendSelect

          width: 210
          model: [
            { value: "region", label: qsTr("Compositor region") },
            { value: "rule", label: qsTr("Compositor layer rule") }
          ]
          textRole: "label"
          valueRole: "value"
          currentValue: Config.barBlurBackend
          accessibleName: qsTr("Blur backend")
          onActivated: index => {
            root.glassError = false;
            Config.setKey(["bar", "blur_backend"], blurBackendSelect.currentValue);
          }
        }
      }
    }
  }

  Process {
    id: shippedProcess

    property bool exited: false
    property int lastExitCode: -1
    property bool streamDone: false
    property int batch: 0

    function maybeFinish(): void {
      if (!exited || !streamDone) {
        return;
      }
      const names = lastExitCode === 0 ? SettingsLogic.parseThemeNames(shippedOut.text) : [];
      root.finishLoad(names, false, batch);
    }

    command: ["setsid", "ls", "-1", Quickshell.shellDir + "/themes"]
    running: false
    stdout: StdioCollector {
      id: shippedOut

      onStreamFinished: {
        shippedProcess.streamDone = true;
        shippedProcess.maybeFinish();
      }
    }
    onStarted: {
      exited = false;
      lastExitCode = -1;
      streamDone = false;
    }
    onExited: exitCode => {
      exited = true;
      lastExitCode = exitCode;
      maybeFinish();
    }
  }

  Process {
    id: userProcess

    property bool exited: false
    property int lastExitCode: -1
    property bool streamDone: false
    property int batch: 0

    function maybeFinish(): void {
      if (!exited || !streamDone) {
        return;
      }
      const names = lastExitCode === 0 ? SettingsLogic.parseThemeNames(userOut.text) : [];
      root.finishLoad(names, true, batch);
    }

    command: ["setsid", "ls", "-1", Config.configDir + "/themes"]
    running: false
    stdout: StdioCollector {
      id: userOut

      onStreamFinished: {
        userProcess.streamDone = true;
        userProcess.maybeFinish();
      }
    }
    onStarted: {
      exited = false;
      lastExitCode = -1;
      streamDone = false;
    }
    onExited: exitCode => {
      exited = true;
      lastExitCode = exitCode;
      maybeFinish();
    }
  }

  Timer {
    id: opacityTimer

    interval: 400
    onTriggered: {
      if (!opacitySlider.pressed) {
        root.writeOpacity();
      }
    }
  }
}
