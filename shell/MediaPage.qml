import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "lib/settings.js" as SettingsLogic
import "ui" as Ui

// Media settings page: visualizer master toggle, placement toggles and
// intensity slider. Saves through Config.setKey and restores persisted
// values on save failure. Placement and intensity stay disabled while the
// master toggle is off, preserving their saved values.
Item {
  id: root

  property bool saveError: false
  property bool reloadError: !Config.configValid
  property int intensityDraft: Config.visualizerIntensity
  property bool pendingSave: false

  readonly property string activeError: root.saveError
    ? qsTr("Could not save the setting")
    : (root.reloadError ? qsTr("Config file has invalid values; showing active defaults") : "")

  width: parent.width
  implicitHeight: content.implicitHeight

  function writeIntensity(): void {
    const next = SettingsLogic.clampVisualizerIntensity(intensitySlider.value);
    if (next === null || next === Config.visualizerIntensity) {
      return;
    }
    root.saveError = false;
    root.pendingSave = true;
    Config.setKey(["media", "visualizer", "intensity"], next);
  }

  function syncFromConfig(): void {
    enableToggle.checked = Config.visualizerEnabled;
    barToggle.checked = Config.visualizerBar;
    panelToggle.checked = Config.visualizerPanel;
    intensitySlider.value = Config.visualizerIntensity;
    root.intensityDraft = Config.visualizerIntensity;
    root.reloadError = !Config.configValid;
  }

  function writeOsdPosition(value: string): void {
    root.saveError = false;
    if (value !== Config.osdPosition) {
      root.pendingSave = true;
      Config.setKey(["osd", "position"], value);
    }
  }

  Component.onCompleted: syncFromConfig()

  Connections {
    target: Config

    function onVisualizerEnabledChanged(): void {
      enableToggle.checked = Config.visualizerEnabled;
    }

    function onVisualizerBarChanged(): void {
      barToggle.checked = Config.visualizerBar;
    }

    function onVisualizerPanelChanged(): void {
      panelToggle.checked = Config.visualizerPanel;
    }

    function onVisualizerIntensityChanged(): void {
      if (!intensitySlider.pressed && !writeTimer.running) {
        intensitySlider.value = Config.visualizerIntensity;
        root.intensityDraft = Config.visualizerIntensity;
      }
    }

    function onOsdPositionChanged(): void {
      root.pendingSave = false;
    }

    function onSettingsChanged(): void {
      root.reloadError = !Config.configValid;
      root.pendingSave = false;
    }

    function onSaveFailed(): void {
      const mine = root.pendingSave || writeTimer.running
        || enableToggle.checked !== Config.visualizerEnabled
        || barToggle.checked !== Config.visualizerBar
        || panelToggle.checked !== Config.visualizerPanel
        || Math.round(intensitySlider.value) !== Config.visualizerIntensity;
      writeTimer.stop();
      root.pendingSave = false;
      if (mine) {
        root.saveError = true;
      }
      root.syncFromConfig();
    }
  }

  Timer {
    id: writeTimer

    interval: 400
    onTriggered: root.writeIntensity()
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
    id: content

    width: parent.width
    spacing: 12

    SettingsCard {
      width: parent.width
      title: qsTr("Visualizer")

      SettingsRow {
        width: parent.width
        label: qsTr("Enable visualizer")
        description: qsTr("Live spectrum in the bar and Media panel")
        errorText: root.activeError

        Ui.Toggle {
          id: enableToggle

          checked: Config.visualizerEnabled
          Accessible.name: qsTr("Enable visualizer")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: {
            root.saveError = false;
            root.pendingSave = true;
            Config.setKey(["media", "visualizer", "enabled"], checked);
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Show in bar")
        description: qsTr("Six bars in the media item")
        enabled: Config.visualizerEnabled
        opacity: enabled ? 1 : 0.45

        Ui.Toggle {
          id: barToggle

          checked: Config.visualizerBar
          enabled: Config.visualizerEnabled
          Accessible.name: qsTr("Show in bar")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: {
            root.saveError = false;
            root.pendingSave = true;
            Config.setKey(["media", "visualizer", "bar"], checked);
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Show in Media panel")
        description: qsTr("Full-width strip at the bottom of the player")
        enabled: Config.visualizerEnabled
        opacity: enabled ? 1 : 0.45

        Ui.Toggle {
          id: panelToggle

          checked: Config.visualizerPanel
          enabled: Config.visualizerEnabled
          Accessible.name: qsTr("Show in Media panel")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: {
            root.saveError = false;
            root.pendingSave = true;
            Config.setKey(["media", "visualizer", "panel"], checked);
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Bar color")
        description: qsTr("Spectrum color in both placements")
        enabled: Config.visualizerEnabled
        opacity: enabled ? 1 : 0.45

        OptionSegmented {
          accessibleName: qsTr("Spectrum color")
          controlEnabled: Config.visualizerEnabled
          currentValue: Config.visualizerColor
          options: [
            { value: "accent", label: qsTr("Accent") },
            { value: "secondary", label: qsTr("Green") },
            { value: "foreground", label: qsTr("White") }
          ]
          onPicked: value => {
            root.saveError = false;
            if (value !== Config.visualizerColor) {
              root.pendingSave = true;
              Config.setKey(["media", "visualizer", "color"], value);
            }
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Shape")
        description: qsTr("Solid bars or a thin line")
        enabled: Config.visualizerEnabled
        opacity: enabled ? 1 : 0.45

        OptionSegmented {
          accessibleName: qsTr("Spectrum shape")
          controlEnabled: Config.visualizerEnabled
          currentValue: Config.visualizerShape
          options: [
            { value: "bars", label: qsTr("Bars") },
            { value: "line", label: qsTr("Line") }
          ]
          onPicked: value => {
            root.saveError = false;
            if (value !== Config.visualizerShape) {
              root.pendingSave = true;
              Config.setKey(["media", "visualizer", "shape"], value);
            }
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Intensity")
        description: qsTr("50% to 200% in steps of 10%")
        enabled: Config.visualizerEnabled
        opacity: enabled ? 1 : 0.45

        RowLayout {
          spacing: 12

          Ui.Slider {
            id: intensitySlider

            Layout.alignment: Qt.AlignVCenter
            enabled: Config.visualizerEnabled
            implicitWidth: 240
            from: 50
            to: 200
            stepSize: 10
            keyStep: 10
            snapMode: Controls.Slider.SnapAlways
            accessibleName: qsTr("Intensity")
            accessibleDescription: SettingsLogic.intensityLabel(root.intensityDraft)

            onMoved: {
              root.intensityDraft = SettingsLogic.clampVisualizerIntensity(intensitySlider.value);
              root.saveError = false;
              writeTimer.restart();
            }
            onPressedChanged: {
              if (!intensitySlider.pressed) {
                writeTimer.stop();
                root.writeIntensity();
              }
            }
            Keys.onPressed: event => {
              if (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                writeTimer.restart();
              }
            }
          }

          Text {
            Layout.alignment: Qt.AlignVCenter
            color: Theme.foreground
            font.family: "JetBrains Mono"
            font.pixelSize: 12
            text: SettingsLogic.intensityLabel(root.intensityDraft)
          }
        }
      }
    }

    SettingsCard {
      width: parent.width
      title: qsTr("On-screen display")

      SettingsRow {
        width: parent.width
        label: qsTr("Position")
        description: qsTr("Where the volume, brightness and mute indicators appear")
        errorText: root.activeError

        OptionSegmented {
          accessibleName: qsTr("On-screen display position")
          currentValue: Config.osdPosition
          options: [
            { value: "top", label: qsTr("Top") },
            { value: "center", label: qsTr("Center") },
            { value: "bottom", label: qsTr("Bottom") }
          ]
          onPicked: value => root.writeOsdPosition(value)
        }
      }
    }

    Item {
      width: parent.width
      height: 16

      Text {
        anchors.centerIn: parent
        color: Theme.destructive
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("Visualizer unavailable. Check that Cava is installed and PipeWire is running.")
        opacity: CavaSpectrum.error !== "" ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
          Ui.EaseNumber {
            kind: "hover"
            surface: "popover"
          }
        }
      }
    }
  }
}
