import QtQuick
import "lib/barlayout.js" as BarLayout
import "ui" as Ui

// Launcher settings page: bar button visibility and keybind.
Item {
  id: root

  width: parent.width
  implicitHeight: content.implicitHeight

  readonly property string barItemId: PluginHost.entryFor("local.noir-launcher") !== null
    ? "local.noir-launcher"
    : "launcher"
  readonly property bool launcherInBar: Config.barHiddenItems.indexOf(root.barItemId) === -1

  Column {
    id: content

    width: parent.width
    spacing: 12

    SettingsCard {
      width: parent.width
      title: qsTr("Launcher")

      SettingsRow {
        width: parent.width
        label: qsTr("Launcher button in the bar")
        description: qsTr("Opens the launcher to run programs")

        Ui.Toggle {
          checked: root.launcherInBar
          Accessible.name: qsTr("Launcher button in the bar")
          onToggled: Config.setKey(
            ["bar", "hidden_items"],
            BarLayout.toggleHiddenItem(Config.barHiddenItems, root.barItemId)
          )
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Keybind")
        description: qsTr("Shortcut to open the launcher")

        KeybindControl {
          value: Config.launcherKeybind
          ownActions: ["spawn " + Config.launcherCommand.join(" ").trim()]
          onCommitted: v => Config.setKey(["launcher", "keybind"], v)
        }
      }
    }
  }
}
