import QtQuick
import "lib/settings.js" as SettingsLogic
import "ui" as Ui

// Bar settings page: Bar card (style, height, border thickness), Bars card
// (per-edge visibility and hide on fullscreen), Monitors card (which outputs
// get bars), the item board and Tray settings.
Item {
  id: root

  property bool saveError: false
  property bool reloadError: !Config.configValid

  readonly property string activeError: root.saveError
    ? qsTr("Could not save the setting")
    : (root.reloadError ? qsTr("Config file has invalid values; showing active defaults") : "")

  width: parent.width
  implicitHeight: pageColumn.implicitHeight

  function writeHeight(next: real): void {
    const clamped = SettingsLogic.clampHeight(next);
    if (clamped === null || clamped === Config.barHeight) {
      return;
    }
    Config.setKey(["bar", "height"], clamped);
  }

  function writeBorder(next: real): void {
    const rounded = Math.round(next);
    if (rounded === Config.frameBorder) {
      return;
    }
    Config.setKey(["frame", "border"], rounded);
  }

  function syncFromConfig(): void {
    heightSlider.sync(Config.barHeight);
    borderSlider.sync(Config.frameBorder);
    root.reloadError = !Config.configValid;
  }

  Component.onCompleted: syncFromConfig()

  Connections {
    target: Config

    function onBarHeightChanged(): void {
      if (!heightSlider.slider.pressed && !heightSlider.pending) {
        heightSlider.sync(Config.barHeight);
      }
    }

    function onFrameBorderChanged(): void {
      if (!borderSlider.slider.pressed && !borderSlider.pending) {
        borderSlider.sync(Config.frameBorder);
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

  Column {
    id: pageColumn

    width: parent.width
    spacing: 8

    Ui.Card {
      id: card

      width: parent.width
      title: qsTr("Bar")

      Ui.Row {
        width: parent.width
        label: qsTr("Style")
        description: qsTr("Edge frame or floating bar")
        errorText: root.activeError

        Ui.SegmentedControl {
          accessibleName: qsTr("Frame style")
          currentValue: Config.frameStyle
          model: [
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

      SettingsSlider {
        id: heightSlider

        width: parent.width
        label: qsTr("Height")
        description: qsTr("16 to 120 px")
        from: 16
        to: 120
        unit: " px"
        onCommit: value => {
          root.saveError = false;
          root.writeHeight(value);
        }
      }

      SettingsSlider {
        id: borderSlider

        width: parent.width
        label: qsTr("Border thickness")
        description: Config.frameStyle === "floating"
          ? qsTr("Requires Edge frame style")
          : qsTr("0 to 24 px")
        enabled: Config.frameStyle === "edge"
        opacity: enabled ? 1 : 0.45
        from: 0
        to: 24
        unit: " px"
        onCommit: value => {
          root.saveError = false;
          root.writeBorder(value);
        }
      }
    }

    SettingsBarEdges {
      width: parent.width
    }

    SettingsBarMonitors {
      width: parent.width
    }

    BarItemsBoard {
      width: parent.width
      onWriteEntries: entries => Config.setKeys(entries)
      onWriteHidden: hidden => Config.setKey(["bar", "hidden_items"], hidden)
    }

    SettingsBarTray {
      width: parent.width
    }
  }
}
