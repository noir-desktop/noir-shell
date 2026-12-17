import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "ui" as Ui

// Plugins panel: one shell-rendered section per enabled plugin
// plugin with plain-text title and detail and host-rendered action buttons.
Panel {
  id: root

  panelId: "plugins"
  contentWidth: 380
  title: PluginHost.localEnabledIds.length === 1 ? PluginHost.enabledPluginNames()[0] : qsTr("Plugins")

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

        width: parent.width
        implicitHeight: Math.max(64, sectionText.implicitHeight + 24)
        radius: 12
        color: Theme.elevated
        border.width: 1
        border.color: Theme.border

        Text {
          id: sectionText

          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.leftMargin: 12
          anchors.rightMargin: 12
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          wrapMode: Text.WordWrap
          color: failure !== "" ? Theme.destructive : Theme.foreground
          font.family: "Inter"
          font.pixelSize: 16
          font.weight: Font.DemiBold
          text: cached ? cached.title : (failure !== "" ? qsTr("Unavailable") : qsTr("Loading..."))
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
      text: qsTr("No plugins enabled. Enable one in Settings, Plugins.")
    }
  }
}
