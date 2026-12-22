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
      title: qsTr("Plugins")

      Repeater {
        model: root.localEntries

        Item {
          id: pluginRow

          required property var modelData

          width: parent.width
          implicitHeight: rowBody.implicitHeight

          Column {
            id: rowBody

            width: parent.width
            spacing: 4

            Item {
              width: parent.width
              height: Math.max(44, pluginLabels.implicitHeight)

              Rectangle {
                id: iconChip

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 32
                height: 32
                radius: 16
                color: Theme.border

                Ui.Icon {
                  anchors.centerIn: parent
                  width: 16
                  height: 16
                  name: pluginRow.modelData.icon || "package"
                  tint: Theme.mutedForeground
                }
              }

              Column {
                id: pluginLabels

                anchors.left: iconChip.right
                anchors.leftMargin: 12
                anchors.right: configurePill.visible ? configurePill.left : pluginToggle.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Row {
                  width: parent.width
                  spacing: 6

                  Text {
                    width: Math.min(implicitWidth, Math.max(0, parent.width - surfaceBadges.width - parent.spacing))
                    color: Theme.foreground
                    font.family: "Inter"
                    font.pixelSize: 14
                    text: pluginRow.modelData.name
                    elide: Text.ElideRight
                  }

                  Row {
                    id: surfaceBadges
                    spacing: 4

                    Repeater {
                      model: pluginRow.modelData.available ? pluginRow.modelData.surfaces : []

                      Rectangle {
                        required property string modelData
                        width: badgeLabel.implicitWidth + 12
                        height: badgeLabel.implicitHeight + 4
                        radius: Ui.Tokens.radiusPill
                        color: Theme.border

                        Text {
                          id: badgeLabel
                          anchors.centerIn: parent
                          color: Theme.mutedForeground
                          font.family: "Inter"
                          font.pixelSize: 12
                          text: parent.modelData === "bar" ? qsTr("Bar")
                          : parent.modelData === "launcher" ? qsTr("Launcher") : qsTr("Widgets")
                        }
                      }
                    }
                  }
                }

                Text {
                  visible: text !== ""
                  width: parent.width
                  color: Theme.mutedForeground
                  font.family: "JetBrains Mono"
                  font.pixelSize: 12
                  text: pluginRow.modelData.available
                    ? root.versionLabel(pluginRow.modelData.version)
                    : (pluginRow.modelData.error || qsTr("Unavailable"))
                  elide: Text.ElideRight
                }
              }

              Ui.Toggle {
                id: pluginToggle

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: root.toggleChecked(pluginRow.modelData.id)
                enabled: pluginRow.modelData.available && (!PluginHost.busy || root.isPending(pluginRow.modelData.id))
                Accessible.name: qsTr("%1 plugin").arg(pluginRow.modelData.name)
                Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
                onToggled: PluginHost.setEnabled(pluginRow.modelData.id, checked)
              }

              Ui.PanelPill {
                id: configurePill

                visible: pluginRow.modelData.enabled &&
                  pluginRow.modelData.settings !== null &&
                  pluginRow.modelData.settings !== undefined
                anchors.right: pluginToggle.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                label: qsTr("Configure")
                Accessible.name: qsTr("Configure %1").arg(pluginRow.modelData.name)
                onClicked: SettingsPages.select("plugin-" + pluginRow.modelData.id)
              }
            }

            Text {
              visible: !pluginRow.modelData.available
              width: parent.width
              color: Theme.destructive
              font.family: "Inter"
              font.pixelSize: 12
              text: qsTr("Unavailable: %1").arg(pluginRow.modelData.error || "unknown")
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

            Ui.PanelPill {
              iconName: "refresh-cw"
              label: qsTr("Rescan")
              Accessible.name: qsTr("Rescan plugins")
              onClicked: PluginHost.rescan()
            }

            Ui.PanelPill {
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
