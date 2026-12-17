import QtQuick
import QtQuick.Controls as Controls
import "lib/plugins.js" as Plugins
import "ui" as Ui

// Plugins settings page: one row per built-in and local plugin with a
// toggle, the local folder path with an Open folder action, and the trust
// notice for executable adapters.
Item {
  id: root

  property bool saveError: false
  readonly property string activeError: root.saveError
    ? qsTr("Could not save the setting")
    : (Config.configValid ? "" : qsTr("Config file has invalid values; showing active defaults"))

  width: parent.width
  implicitHeight: content.implicitHeight

  function isPending(id: string): bool {
    return PluginHost.pending && PluginHost.pending[id] !== undefined;
  }

  function toggleChecked(id: string): bool {
    if (PluginHost.pending && PluginHost.pending[id] !== undefined) {
      return PluginHost.pending[id];
    }
    const entry = PluginHost.entryFor(id);
    return entry ? entry.enabled : Plugins.defaultEnabled(id);
  }

  Component.onCompleted: {
    if (PluginHost.started) {
      PluginHost.rescan();
    }
  }

  Connections {
    target: Config
    function onSettingsChanged(): void {
      root.saveError = false;
    }
    function onSaveFailed(): void {
      root.saveError = true;
    }
  }

  Connections {
    target: PluginHost
    function onSaveErrorChanged(): void {
      root.saveError = PluginHost.saveError;
    }
  }

  Column {
    id: content

    width: parent.width
    spacing: 12

    SettingsCard {
      width: parent.width
      title: qsTr("Built-in")

      Repeater {
        model: PluginHost.entries.filter(entry => entry && entry.source === "builtin")

        SettingsRow {
          required property var modelData

          width: parent.width
          label: modelData.name
          description: modelData.version
          descriptionMono: true
          errorText: root.activeError

          Ui.Toggle {
            checked: root.toggleChecked(modelData.id)
            enabled: !PluginHost.busy || root.isPending(modelData.id)
            Accessible.name: modelData.id === "weather" ? qsTr("Weather plugin")
              : modelData.id === "updates" ? qsTr("Updates plugin") : modelData.name
            Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
            onToggled: PluginHost.setEnabled(modelData.id, checked)
          }
        }
      }
    }

    SettingsCard {
      width: parent.width
      title: qsTr("Personal")

      Text {
        width: parent.width
        wrapMode: Text.WordWrap
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("Personal plugins are executable code. They run with your permissions after you enable them. Review each adapter before turning it on.")
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Plugins folder")
        description: PluginHost.localDir
        descriptionMono: true
        errorText: PluginHost.folderError !== "" ? PluginHost.folderError : root.activeError

        Row {
          spacing: 8

          Controls.Button {
            text: qsTr("Open folder")
            focusPolicy: Qt.StrongFocus
            Accessible.name: qsTr("Open plugins folder")
            onClicked: PluginHost.openFolder()

            HoverHandler {
              cursorShape: Qt.PointingHandCursor
            }
          }

          Controls.Button {
            text: qsTr("Rescan")
            focusPolicy: Qt.StrongFocus
            Accessible.name: qsTr("Rescan personal plugins")
            onClicked: PluginHost.rescan()

            HoverHandler {
              cursorShape: Qt.PointingHandCursor
            }
          }
        }
      }

      Repeater {
        model: PluginHost.entries.filter(entry => entry && entry.source === "local")

        SettingsRow {
          required property var modelData

          width: parent.width
          label: modelData.name
          description: modelData.available ? modelData.version : (modelData.error || qsTr("Unavailable"))
          descriptionMono: true
          errorText: modelData.available ? "" : qsTr("Unavailable: %1").arg(modelData.error || "unknown")

          Ui.Toggle {
            checked: root.toggleChecked(modelData.id)
            enabled: modelData.available && (!PluginHost.busy || root.isPending(modelData.id))
            Accessible.name: qsTr("%1 personal plugin").arg(modelData.name)
            Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
            onToggled: PluginHost.setEnabled(modelData.id, checked)
          }
        }
      }

      Text {
        visible: PluginHost.entries.filter(entry => entry && entry.source === "local").length === 0
        width: parent.width
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("No personal plugins installed. Add a folder with manifest.json and a run executable, then Rescan.")
      }
    }
  }
}
