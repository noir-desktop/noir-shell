import QtQuick
import Quickshell
import "lib/about.js" as About
import "lib/plugins.js" as Plugins
import "ui" as Ui

// Plugins settings page: every installed plugin with its icon chip, version
// and toggle, followed by the local folder row with Rescan and Open folder
// pills.
Item {
  id: root

  width: parent ? parent.width : 488
  implicitHeight: content.implicitHeight

  property bool saveError: false
  readonly property string activeError: root.saveError
    ? qsTr("Could not save the setting")
    : (Config.configValid ? "" : qsTr("Config file has invalid values; showing active defaults"))
  readonly property var localEntries: PluginHost.entries.filter(entry => entry && entry.source === "local")
  readonly property string displayDir: About.displayPath(PluginHost.localDir, Quickshell.env("HOME"))
  readonly property string folderOrSaveError: PluginHost.folderError !== "" ? PluginHost.folderError : root.activeError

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

  function versionLabel(version: string): string {
    if (!version) {
      return "";
    }
    return version.indexOf("v") === 0 ? version : "v" + version;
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
      title: qsTr("Installed")
      headerAction: Text {
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("%1 of %2 enabled")
          .arg(root.localEntries.filter(e => e && e.enabled).length)
          .arg(root.localEntries.length)
      }

      Repeater {
        model: root.localEntries

        delegate: PluginRow {
          required property var modelData

          pluginId: modelData.id
          iconName: modelData.icon || "package"
          title: modelData.name
          version: modelData.available ? root.versionLabel(modelData.version) : ""
          description: modelData.available ? "" : (modelData.error || qsTr("Unavailable"))
          surfaces: modelData.surfaces || []
          available: modelData.available
          pluginEnabled: modelData.enabled
          configurable: PluginHost.isConfigurable(modelData.id) || modelData.id === "local.noir-launcher"
          toggleChecked: root.toggleChecked(modelData.id)
          toggleEnabled: modelData.available && (!PluginHost.busy || root.isPending(modelData.id))
          errorText: !modelData.available ? qsTr("Unavailable: %1").arg(modelData.error || "unknown") : root.activeError
          onToggleChanged: checked => PluginHost.setEnabled(modelData.id, checked)
          onGearClicked: {
            if (modelData.id === "local.noir-launcher") {
              SettingsPages.select("launcher");
            } else {
              ConfigState.show("plugin", modelData.id);
            }
          }
        }
      }

      Text {
        visible: root.localEntries.length === 0
        width: parent.width
        wrapMode: Text.WordWrap
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("No plugins installed. Add a folder with manifest.json and a run executable, then Rescan.")
      }
    }

    SettingsCard {
      width: parent.width
      title: qsTr("Plugin folder")

      Column {
        width: parent.width
        spacing: 4

        Item {
          width: parent.width
          height: Math.max(44, folderButtons.height)

          Text {
            anchors.left: parent.left
            anchors.right: folderButtons.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.mutedForeground
            font.family: "JetBrains Mono"
            font.pixelSize: 12
            elide: Text.ElideMiddle
            text: root.displayDir
          }

          Row {
            id: folderButtons

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            SettingsPill {
              iconName: "refresh-cw"
              label: qsTr("Rescan")
              Accessible.name: qsTr("Rescan plugins")
              onClicked: PluginHost.rescan()
            }

            SettingsPill {
              iconName: "folder"
              label: qsTr("Open folder")
              Accessible.name: qsTr("Open plugins folder")
              onClicked: PluginHost.openFolder()
            }
          }
        }

        Text {
          visible: root.folderOrSaveError !== ""
          width: parent.width
          color: Theme.destructive
          font.family: "Inter"
          font.pixelSize: 12
          text: root.folderOrSaveError
        }
      }
    }
  }
}
