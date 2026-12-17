import QtQuick

// One panel per plugin: the response title centered, nothing else. A failed
// plugin shows a short error instead. The host keeps one open-panel count
// across outputs; the last close cancels in-flight work.
Panel {
  id: root

  required property string pluginId

  readonly property var cached: PluginHost.localData[pluginId]
  readonly property string failure: PluginHost.localErrors[pluginId] || ""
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

  Rectangle {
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
      color: root.failure !== "" ? Theme.destructive : Theme.foreground
      font.family: "Inter"
      font.pixelSize: 16
      font.weight: Font.DemiBold
      text: root.cached ? root.cached.title : (root.failure !== "" ? qsTr("Unavailable") : qsTr("Loading..."))
    }
  }
}
