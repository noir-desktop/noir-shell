import QtQuick
import Quickshell
import "lib/settings.js" as SettingsLogic
import "ui" as Ui

// Bars card: one visibility row per edge plus the hide-on-fullscreen
// switch. A row writes bar.edges.<edge>.mode at once; under the floating
// style only one bar shows and the rows stay editable.
Ui.Card {
  id: root

  title: qsTr("Bars")

  property string pendingKey: ""
  property string errorKey: ""

  function edgeLabel(edge: string): string {
    if (edge === "top") {
      return qsTr("Top");
    }
    if (edge === "bottom") {
      return qsTr("Bottom");
    }
    if (edge === "left") {
      return qsTr("Left");
    }
    return qsTr("Right");
  }

  function modeNote(mode: string): string {
    if (mode === "hidden") {
      return qsTr("Not shown, its items stay in the Items list");
    }
    if (mode === "auto-hide") {
      return qsTr("Slides in from the edge, hides 500 ms after the pointer leaves");
    }
    return qsTr("Always on screen");
  }

  Timer {
    id: errorTimer

    interval: 3000
    onTriggered: root.errorKey = ""
  }

  Connections {
    target: Config

    function onSaveFailed(): void {
      root.errorKey = root.pendingKey;
      errorTimer.restart();
    }
  }

  Text {
    width: parent.width
    visible: Config.frameStyle === "floating"
    wrapMode: Text.WordWrap
    color: Theme.mutedForeground
    font.pixelSize: 12
    text: qsTr("Floating style shows one bar")
  }

  Repeater {
    model: SettingsLogic.edgeRows(Config.frameStyle, Config.barEdges)

    Ui.Row {
      required property var modelData

      width: parent.width
      label: root.edgeLabel(modelData.edge)
      description: root.modeNote(modelData.mode)
      errorText: root.errorKey === modelData.edge ? qsTr("Could not save the setting") : ""

      Ui.SegmentedControl {
        accessibleName: root.edgeLabel(modelData.edge) + " " + qsTr("bar visibility")
        currentValue: modelData.mode
        model: [
          { value: "hidden", label: qsTr("Hidden") },
          { value: "visible", label: qsTr("Always visible") },
          { value: "auto-hide", label: qsTr("Auto-hide") }
        ]
        onPicked: value => {
          root.pendingKey = modelData.edge;
          if (value !== Config.barEdges[modelData.edge]) {
            Config.setKey(["bar", "edges", modelData.edge, "mode"], value);
          }
        }
      }
    }
  }

  Ui.Row {
    width: parent.width
    label: qsTr("Hide on fullscreen")
    description: qsTr("Always-visible bars turn into auto-hide on the monitor and workspace that show a fullscreen window")
    errorText: root.errorKey === "hide" ? qsTr("Could not save the setting") : ""

    Ui.Toggle {
      checked: Config.barHideOnFullscreen
      Accessible.name: qsTr("Hide on fullscreen")
      onToggled: {
        root.pendingKey = "hide";
        Config.setKey(["bar", "hide_on_fullscreen"], checked);
      }
    }
  }
}
