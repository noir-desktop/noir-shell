pragma ComponentBehavior: Bound

import QtQuick
import "ui" as Ui

Item {
  id: root

  width: parent ? parent.width : 488
  implicitHeight: content.implicitHeight

  readonly property string pageId: SettingsPages.activeId
  readonly property string pluginId: pageId.startsWith("plugin-local.") ? pageId.slice(7) : ""
  readonly property var entry: PluginHost.entryFor(pluginId)

  Column {
    id: content

    width: parent.width
    spacing: 12

    SettingsCard {
      width: parent.width
      title: root.entry ? root.entry.name : qsTr("Plugin")

      SettingsRow {
        width: parent.width
        label: root.entry ? root.entry.name : root.pluginId
        description: root.entry && root.entry.version !== "" ? "v" + root.entry.version : ""
        descriptionMono: true

        Ui.Toggle {
          checked: root.entry ? root.entry.enabled : false
          enabled: root.entry !== null && root.entry.available
          Accessible.name: qsTr("%1 plugin").arg(root.entry ? root.entry.name : root.pluginId)
          onToggled: PluginHost.setEnabled(root.pluginId, checked)
        }
      }
    }

    SettingsCard {
      width: parent.width
      title: qsTr("Settings")

      PluginSettingsFields {
        width: parent.width
        pluginId: root.pluginId
      }
    }
  }
}
