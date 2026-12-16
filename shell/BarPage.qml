import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import "lib/settings.js" as SettingsLogic
import "ui" as Ui

// Bar settings page: Bar card (style, layout, height) and Frame card
// (corner radius, border thickness), plus Tray settings. Sliders hold draft
// values and write through Config.setKey on release or 400 ms after the last
// key or wheel step.
Item {
  id: root

  property bool saveError: false
  property bool reloadError: !Config.configValid
  property int draft: Config.barHeight
  property int radiusDraft: Config.frameRadius
  property int borderDraft: Config.frameBorder
  property int opacityDraft: Math.round(Config.barOpacity * 100)

  readonly property string activeError: root.saveError
    ? qsTr("Could not save the setting")
    : (root.reloadError ? qsTr("Config file has invalid values; showing active defaults") : "")
  readonly property var monitorOptions: {
    const opts = [{ value: "", label: qsTr("All") }];
    const screens = Quickshell.screens || [];
    let seenCurrent = Config.barMonitor === "";
    for (let i = 0; i < screens.length; i++) {
      const name = screens[i] ? screens[i].name : "";
      if (name !== "") {
        opts.push({ value: name, label: name });
        if (name === Config.barMonitor) {
          seenCurrent = true;
        }
      }
    }
    if (!seenCurrent && Config.barMonitor !== "") {
      opts.push({ value: Config.barMonitor, label: Config.barMonitor });
    }
    return opts;
  }

  width: parent.width
  implicitHeight: pageColumn.implicitHeight

  function writeHeight(): void {
    const next = SettingsLogic.clampHeight(heightSlider.value);
    if (next === null || next === Config.barHeight) {
      return;
    }
    Config.setKey(["bar", "height"], next);
  }

  function writeRadius(): void {
    const next = Math.round(radiusSlider.value);
    if (next === Config.frameRadius) {
      return;
    }
    Config.setKey(["frame", "radius"], next);
  }

  function writeBorder(): void {
    const next = Math.round(borderSlider.value);
    if (next === Config.frameBorder) {
      return;
    }
    Config.setKey(["frame", "border"], next);
  }

  function writeOpacity(): void {
    const next = Math.round(opacitySlider.value) / 100;
    if (Math.abs(next - Config.barOpacity) < 0.005) {
      return;
    }
    Config.setKey(["bar", "opacity"], next);
  }

  function syncFromConfig(): void {
    heightSlider.value = Config.barHeight;
    root.draft = Config.barHeight;
    radiusSlider.value = Config.frameRadius;
    root.radiusDraft = Config.frameRadius;
    borderSlider.value = Config.frameBorder;
    root.borderDraft = Config.frameBorder;
    opacitySlider.value = Math.round(Config.barOpacity * 100);
    root.opacityDraft = Math.round(Config.barOpacity * 100);
    root.reloadError = !Config.configValid;
  }

  Component.onCompleted: syncFromConfig()

  Connections {
    target: Config

    function onBarHeightChanged(): void {
      if (!heightSlider.pressed && !writeTimer.running) {
        heightSlider.value = Config.barHeight;
        root.draft = Config.barHeight;
      }
    }

    function onFrameRadiusChanged(): void {
      if (!radiusSlider.pressed && !radiusTimer.running) {
        radiusSlider.value = Config.frameRadius;
        root.radiusDraft = Config.frameRadius;
      }
    }

    function onFrameBorderChanged(): void {
      if (!borderSlider.pressed && !borderTimer.running) {
        borderSlider.value = Config.frameBorder;
        root.borderDraft = Config.frameBorder;
      }
    }

    function onBarOpacityChanged(): void {
      if (!opacitySlider.pressed && !opacityTimer.running) {
        const pct = Math.round(Config.barOpacity * 100);
        opacitySlider.value = pct;
        root.opacityDraft = pct;
      }
    }

    function onSettingsChanged(): void {
      root.reloadError = !Config.configValid;
    }

    function onSaveFailed(): void {
      root.saveError = true;
      root.syncFromConfig();
    }
  }

  component OptionSegmented: Row {
    id: seg

    required property var options
    required property string currentValue
    required property string accessibleName
    property bool controlEnabled: true
    signal picked(string value)

    spacing: 4
    enabled: controlEnabled
    opacity: controlEnabled ? 1 : 0.45

    Repeater {
      model: seg.options

      Controls.AbstractButton {
        id: segBtn

        required property var modelData
        readonly property bool selected: modelData.value === seg.currentValue

        implicitHeight: 30
        leftPadding: 12
        rightPadding: 12
        checkable: true
        checked: selected
        focusPolicy: Qt.StrongFocus
        Accessible.role: Accessible.RadioButton
        Accessible.name: seg.accessibleName + ": " + modelData.label
        Accessible.checked: selected

        onClicked: seg.picked(modelData.value)

        HoverHandler {
          cursorShape: seg.controlEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        }

        Keys.onPressed: event => {
          if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            seg.picked(modelData.value);
            event.accepted = true;
          }
        }

        background: Rectangle {
          radius: Ui.Tokens.radiusPill
          color: segBtn.selected ? Qt.alpha(Theme.primary, 0.16) : (segBtn.hovered ? Theme.elevated : Theme.surface)
          border.width: segBtn.visualFocus ? 2 : 1
          border.color: segBtn.visualFocus ? Theme.primary : (segBtn.selected ? Theme.primary : Theme.border)
        }

        contentItem: Text {
          id: segText

          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          color: segBtn.selected ? Theme.primary : Theme.foreground
          font.family: "Inter"
          font.pixelSize: 12
          font.weight: segBtn.selected ? Font.DemiBold : Font.Normal
          text: modelData.label
        }
      }
    }
  }

  Column {
    id: pageColumn

    width: parent.width
    spacing: 8

    SettingsCard {
      id: card

      width: parent.width
      title: qsTr("Bar")

      SettingsRow {
        width: parent.width
        label: qsTr("Style")
        description: qsTr("Edge frame or floating bar")
        errorText: root.activeError

        OptionSegmented {
          accessibleName: qsTr("Frame style")
          currentValue: Config.frameStyle
          options: [
            { value: "edge", label: qsTr("Edge") },
            { value: "floating", label: qsTr("Floating") }
          ]
          onPicked: value => {
            root.saveError = false;
            if (value !== Config.frameStyle) {
              Config.setKey(["frame", "style"], value);
            }
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Layout")
        description: Config.frameStyle === "floating"
          ? qsTr("Requires Edge frame style")
          : qsTr("Single bar or four-bar frame")

        OptionSegmented {
          accessibleName: qsTr("Bar layout")
          controlEnabled: Config.frameStyle === "edge"
          currentValue: Config.barLayout
          options: [
            { value: "single", label: qsTr("Single") },
            { value: "four", label: qsTr("Four bars") }
          ]
          onPicked: value => {
            root.saveError = false;
            if (value !== Config.barLayout) {
              Config.setKey(["bar", "layout"], value);
            }
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Monitor")
        description: qsTr("All monitors or a specific output")

        OptionSegmented {
          accessibleName: qsTr("Bar monitor")
          currentValue: Config.barMonitor
          options: root.monitorOptions
          onPicked: value => {
            root.saveError = false;
            if (value !== Config.barMonitor) {
              Config.setKey(["bar", "monitor"], value);
            }
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Height")
        description: qsTr("16 to 120 px")

        Row {
          spacing: 12

          Ui.Slider {
            id: heightSlider

            anchors.verticalCenter: parent.verticalCenter
            width: 240
            from: 16
            to: 120
            stepSize: 1
            keyStep: 1
            snapMode: Controls.Slider.SnapAlways
            accessibleName: qsTr("Bar height")
            accessibleDescription: SettingsLogic.heightLabel(root.draft)

            onMoved: {
              root.draft = SettingsLogic.clampHeight(heightSlider.value);
              root.saveError = false;
              writeTimer.restart();
            }
            onPressedChanged: {
              if (!heightSlider.pressed) {
                writeTimer.stop();
                root.writeHeight();
              }
            }
            Keys.onPressed: event => {
              if (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                writeTimer.restart();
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
            text: SettingsLogic.heightLabel(root.draft)
          }
        }
      }

      SettingsRow {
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
            accessibleName: qsTr("Bar opacity")
            accessibleDescription: root.opacityDraft + "%"

            onMoved: {
              root.opacityDraft = Math.round(opacitySlider.value);
              root.saveError = false;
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

      SettingsRow {
        width: parent.width
        label: qsTr("Blur")
        description: qsTr("Translucent glass background")

        Ui.Toggle {
          checked: Config.barBlur
          Accessible.name: qsTr("Bar blur")
          onToggled: {
            root.saveError = false;
            Config.setKey(["bar", "blur"], checked);
          }
        }
      }
    }

    SettingsCard {
      id: frameCard

      width: parent.width
      title: qsTr("Frame")

      SettingsRow {
        width: parent.width
        label: qsTr("Corner radius")
        description: Config.frameStyle === "floating"
          ? qsTr("Requires Edge frame style")
          : qsTr("0 to 40 px")

        Row {
          spacing: 12
          enabled: Config.frameStyle === "edge"
          opacity: enabled ? 1 : 0.45

          Ui.Slider {
            id: radiusSlider

            anchors.verticalCenter: parent.verticalCenter
            width: 240
            from: 0
            to: 40
            stepSize: 1
            keyStep: 1
            snapMode: Controls.Slider.SnapAlways
            accessibleName: qsTr("Frame corner radius")
            accessibleDescription: root.radiusDraft + " px"

            onMoved: {
              root.radiusDraft = Math.round(radiusSlider.value);
              root.saveError = false;
              radiusTimer.restart();
            }
            onPressedChanged: {
              if (!radiusSlider.pressed) {
                radiusTimer.stop();
                root.writeRadius();
              }
            }
            Keys.onPressed: event => {
              if (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                radiusTimer.restart();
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
            text: root.radiusDraft + " px"
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Border thickness")
        description: Config.frameStyle === "floating"
          ? qsTr("Requires Edge frame style")
          : qsTr("0 to 24 px")

        Row {
          spacing: 12
          enabled: Config.frameStyle === "edge"
          opacity: enabled ? 1 : 0.45

          Ui.Slider {
            id: borderSlider

            anchors.verticalCenter: parent.verticalCenter
            width: 240
            from: 0
            to: 24
            stepSize: 1
            keyStep: 1
            snapMode: Controls.Slider.SnapAlways
            accessibleName: qsTr("Frame border thickness")
            accessibleDescription: root.borderDraft + " px"

            onMoved: {
              root.borderDraft = Math.round(borderSlider.value);
              root.saveError = false;
              borderTimer.restart();
            }
            onPressedChanged: {
              if (!borderSlider.pressed) {
                borderTimer.stop();
                root.writeBorder();
              }
            }
            Keys.onPressed: event => {
              if (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                borderTimer.restart();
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
            text: root.borderDraft + " px"
          }
        }
      }
    }

    SettingsBarItems {
      width: parent.width
    }

    SettingsBarTray {
      width: parent.width
    }
  }

  Timer {
    id: writeTimer

    interval: 400
    onTriggered: {
      if (!heightSlider.pressed) {
        root.writeHeight();
      }
    }
  }

  Timer {
    id: radiusTimer

    interval: 400
    onTriggered: {
      if (!radiusSlider.pressed) {
        root.writeRadius();
      }
    }
  }

  Timer {
    id: borderTimer

    interval: 400
    onTriggered: {
      if (!borderSlider.pressed) {
        root.writeBorder();
      }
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
