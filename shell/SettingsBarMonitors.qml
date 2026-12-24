import QtQuick
import Quickshell
import "lib/settings.js" as SettingsLogic
import "ui" as Ui

// Monitors card: one row per connected output with a toggle. The toggle
// writes bar.monitors as the explicit list; the last enabled monitor stays
// on and saved names that are not connected stay saved.
Ui.Card {
  id: root

  title: qsTr("Monitors")

  property string pendingName: ""
  property string errorName: ""

  Timer {
    id: errorTimer

    interval: 3000
    onTriggered: root.errorName = ""
  }

  Connections {
    target: Config

    function onSaveFailed(): void {
      root.errorName = root.pendingName;
      errorTimer.restart();
    }
  }

  Repeater {
    model: SettingsLogic.monitorRows(Quickshell.screens, Config.barMonitors)

    Ui.Row {
      required property var modelData

      width: parent.width
      label: modelData.name
      description: modelData.locked ? qsTr("At least one monitor stays on") : modelData.detail
      descriptionMono: !modelData.locked
      errorText: root.errorName === modelData.name ? qsTr("Could not save the setting") : ""

      Ui.Toggle {
        checked: modelData.enabled
        enabled: !modelData.locked
        Accessible.name: qsTr("Monitor %1").arg(modelData.name)
        onToggled: {
          root.pendingName = modelData.name;
          Config.setKey(["bar", "monitors"], SettingsLogic.toggleMonitor(
            Quickshell.screens, Config.barMonitors, modelData.name, checked));
        }
      }
    }
  }
}
