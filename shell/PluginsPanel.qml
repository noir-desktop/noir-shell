import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "ui" as Ui

// Personal plugins panel: one shell-rendered section per enabled local
// plugin with plain-text title and detail and host-rendered action buttons.
Panel {
  id: root

  panelId: "plugins"
  contentWidth: 380
  title: qsTr("Plugins")

  onOpenChanged: {
    if (open) {
      PluginHost.openPanels++;
      PluginHost.notePanelsChanged();
    } else if (PluginHost.openPanels > 0) {
      PluginHost.openPanels--;
      if (PluginHost.openPanels === 0) {
        PluginHost.cancelAllLocal();
      }
    }
  }

  Column {
    width: parent.width
    spacing: 12

    Repeater {
      model: PluginHost.localEnabledIds

      Rectangle {
        required property string modelData
        readonly property string pluginId: modelData
        readonly property var cached: PluginHost.localData[pluginId]
        readonly property string failure: PluginHost.localErrors[pluginId] || ""
        readonly property bool running: Boolean(PluginHost.localBusy[pluginId])

        width: parent.width
        implicitHeight: sectionColumn.implicitHeight + 24
        radius: 12
        color: Theme.elevated
        border.width: 1
        border.color: Theme.border

        Column {
          id: sectionColumn

          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.margins: 12
          spacing: 8

          Text {
            width: parent.width
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.DemiBold
            text: cached ? cached.title : (failure !== "" ? qsTr("Unavailable") : qsTr("Loading..."))
          }

          Text {
            visible: cached && cached.detail !== ""
            width: parent.width
            wrapMode: Text.WordWrap
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            text: cached ? cached.detail : ""
          }

          Text {
            visible: failure !== ""
            width: parent.width
            wrapMode: Text.WordWrap
            color: Theme.destructive
            font.family: "Inter"
            font.pixelSize: 12
            text: qsTr("The plugin could not be loaded")
          }

          Flow {
            visible: cached && cached.actions && cached.actions.length > 0
            width: parent.width
            spacing: 8

            Repeater {
              model: cached ? cached.actions : []

              Ui.PanelPill {
                required property var modelData
                label: modelData.label
                iconTint: Theme.foreground
                enabled: !parent.parent.parent.parent.parent.running
                opacity: enabled ? 1 : 0.5
                Accessible.name: modelData.label
                onClicked: PluginHost.refreshLocal(pluginId, modelData.id)
              }
            }
          }

          Ui.PanelPill {
            iconName: "refresh-cw"
            label: qsTr("Refresh")
            iconTint: Theme.foreground
            enabled: !parent.parent.running
            opacity: enabled ? 1 : 0.5
            Accessible.name: qsTr("Refresh %1").arg(pluginId)
            onClicked: PluginHost.refreshLocal(pluginId, "refresh")
          }
        }
      }
    }

    Text {
      visible: PluginHost.localEnabledIds.length === 0
      width: parent.width
      wrapMode: Text.WordWrap
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      text: qsTr("No personal plugins enabled. Enable one in Settings, Plugins.")
    }
  }
}
