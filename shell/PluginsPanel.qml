import QtQuick
import QtQuick.Layouts
import "ui" as Ui
import "lib/plugins.js" as Plugins

Panel {
  id: root

  required property string pluginId

  readonly property var nativeService: PluginHost.nativeFor(pluginId)
  readonly property var cached: PluginHost.localData[pluginId]
  readonly property string failure: PluginHost.localErrors[pluginId] || ""
  readonly property bool hasProgress: !!cached && cached.durationMs > 0
  readonly property real countdownProgress: hasProgress ? Plugins.countdownProgress(cached, PluginHost.nowMs) : 0
  readonly property string countdown: hasProgress
    ? Plugins.countdownText(Plugins.countdownRemaining(cached, PluginHost.nowMs), 0)
    : PluginHost.countdown(pluginId)
  readonly property string pluginName: {
    const entry = PluginHost.entryFor(pluginId);
    return entry && entry.name ? entry.name : pluginId;
  }

  panelId: "plugins:" + pluginId
  contentWidth: nativeService && nativeService.panelWidth > 0 ? nativeService.panelWidth : 380
  title: root.nativeService && root.nativeService.panelShowsHeader ? "" : pluginName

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

    Loader {
      width: parent.width
      active: !!root.nativeService
      sourceComponent: root.nativeService ? root.nativeService.panelComponent || null : null
      onLoaded: {
        if (item && item.panelOpen !== undefined) {
          item.panelOpen = Qt.binding(() => root.open);
        }
        if (item && (typeof item.closeRequested === "function" || item.closeRequested !== undefined)) {
          item.closeRequested.connect(() => root.open = false);
        }
      }
    }

    Rectangle {
      visible: !root.nativeService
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

        Item {
          Layout.alignment: Qt.AlignHCenter
          Layout.preferredWidth: root.hasProgress ? 190 : content.width
          Layout.preferredHeight: root.hasProgress ? 190 : countdownDigits.implicitHeight
          visible: root.failure === "" && root.countdown !== ""

          Canvas {
            id: ring
            anchors.fill: parent
            visible: root.hasProgress
            antialiasing: true
            readonly property real progress: root.countdownProgress
            readonly property color accent: Theme.primary
            onProgressChanged: requestPaint()
            onAccentChanged: requestPaint()
            onVisibleChanged: if (visible) requestPaint()

            onPaint: {
              const ctx = getContext("2d");
              ctx.reset();
              const stroke = 8;
              const radius = (Math.min(width, height) - stroke) / 2;
              const start = -Math.PI / 2;
              ctx.lineWidth = stroke;
              ctx.lineCap = "round";
              ctx.strokeStyle = Qt.alpha(accent, 0.2);
              ctx.beginPath();
              ctx.arc(width / 2, height / 2, radius, start, start + 2 * Math.PI);
              ctx.stroke();

              if (progress > 0) {
                ctx.strokeStyle = accent;
                ctx.beginPath();
                ctx.arc(width / 2, height / 2, radius, start, start + 2 * Math.PI * progress);
                ctx.stroke();
              }
            }
          }

          Text {
            id: countdownDigits
            anchors.centerIn: parent
            text: root.countdown
            textFormat: Text.PlainText
            font.family: "JetBrains Mono"
            font.pixelSize: 40
            color: Theme.primary
            Accessible.name: qsTr("Time remaining: %1").arg(text)
          }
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
      visible: !root.nativeService && root.failure === "" && !!root.cached && root.cached.actions.length > 0

      Repeater {
        model: root.cached ? root.cached.actions : []

        Ui.Button {
          required property var modelData
          required property int index
          Layout.fillWidth: true
          label: modelData.label
          variant: (index === 0) ? "selected" : "default"
          enabled: !PluginHost.localBusy[root.pluginId]
          onClicked: PluginHost.refreshLocal(root.pluginId, modelData.id)
        }
      }
    }
  }
}
