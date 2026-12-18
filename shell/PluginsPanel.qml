import QtQuick
import QtQuick.Layouts
import "ui" as Ui

Panel {
  id: root

  required property string pluginId

  readonly property var cached: PluginHost.localData[pluginId]
  readonly property string failure: PluginHost.localErrors[pluginId] || ""
  readonly property string countdown: PluginHost.countdown(pluginId)
  readonly property string pluginName: {
    const entry = PluginHost.entryFor(pluginId);
    return entry && entry.name ? entry.name : pluginId;
  }

  panelId: "plugins:" + pluginId
  contentWidth: 380
  title: pluginName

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

    Rectangle {
      width: parent.width
      implicitHeight: Math.max(64, content.implicitHeight + 24)
      radius: 12
      color: Theme.elevated
      border.width: 1
      border.color: Theme.border

      ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: 12
        spacing: 8

        Text {
          Layout.fillWidth: true
          horizontalAlignment: Text.AlignHCenter
          wrapMode: Text.WordWrap
          textFormat: Text.PlainText
          color: root.failure !== "" ? Theme.destructive : Theme.foreground
          font.family: "Inter"
          font.pixelSize: 16
          font.weight: Font.DemiBold
          text: root.failure !== "" ? qsTr("Unavailable") : root.cached ? root.cached.title : qsTr("Loading...")
        }

        Text {
          Layout.fillWidth: true
          visible: root.failure === "" && root.countdown !== ""
          text: root.countdown
          textFormat: Text.PlainText
          horizontalAlignment: Text.AlignHCenter
          font.family: "JetBrains Mono"
          font.pixelSize: 40
          color: Theme.primary
          Accessible.name: qsTr("Time remaining: %1").arg(text)
        }

        Text {
          Layout.fillWidth: true
          visible: root.failure === "" && text !== ""
          text: root.cached ? root.cached.detail : ""
          textFormat: Text.PlainText
          wrapMode: Text.WordWrap
          horizontalAlignment: Text.AlignHCenter
          font.family: "Inter"
          font.pixelSize: 13
          color: Theme.mutedForeground
        }
      }
    }

    GridLayout {
      width: parent.width
      columns: 2
      uniformCellWidths: true
      columnSpacing: 8
      rowSpacing: 8
      visible: root.failure === "" && !!root.cached && root.cached.actions.length > 0

      Repeater {
        model: root.cached ? root.cached.actions : []

        Ui.PanelPill {
          required property var modelData
          required property int index
          Layout.fillWidth: true
          label: modelData.label
          accentBorder: index === 0
          enabled: !PluginHost.localBusy[root.pluginId]
          onClicked: PluginHost.refreshLocal(root.pluginId, modelData.id)
        }
      }
    }
  }
}
