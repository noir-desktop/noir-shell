pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "lib/widgets.js" as WidgetsLogic
import "lib/metrics.js" as MetricsLogic
import "ui" as Ui

// Desktop System card at the Paper position: CPU, Memory and Disk rows
// with an icon, a label, a 116 px bar and the percent in mono.
// It is a Metrics reader while visible and never asks for the process list.
WidgetCard {
  id: root

  title: qsTr("System")
  iconName: "cpu"
  anchors.fill: parent

  readonly property var cpuValue: Metrics.cpu
  readonly property var memoryValue: Metrics.memory !== null && Metrics.memory !== undefined ? Metrics.memory.percent : null
  readonly property var visibleCards: MetricsLogic.visibleMetricIds({
    cpu: Config.systemCardsCpu,
    memory: Config.systemCardsMemory,
    network: Config.systemCardsNetwork,
    disk: Config.systemCardsDisk
  })
  readonly property real animMs: Motion.speed("panel") === 0 ? 0 : Motion.duration(Motion.fadeMs, "panel")

  function rowFraction(value: var): real {
    if (typeof value !== "number" || !isFinite(value)) {
      return 0;
    }
    return Math.max(0, Math.min(1, value / 100));
  }

  onVisibleChanged: {
    if (visible) {
      Metrics.addReader(root);
    } else {
      Metrics.removeReader(root);
    }
  }

  Component.onCompleted: {
    if (visible) {
      Metrics.addReader(root);
    }
  }

  Component.onDestruction: Metrics.removeReader(root)

  Column {
    width: parent.width
    spacing: Math.max(0, Math.min(24,
      (parent.height - (cpuRow.visible ? cpuRow.implicitHeight : 0)
        - (memoryRow.visible ? memoryRow.implicitHeight : 0)
        - (networkRow.visible ? networkRow.implicitHeight : 0)
        - (diskRow.visible ? diskRow.implicitHeight : 0)) / Math.max(1, root.visibleCards.length - 1)))

    component MetricRow: RowLayout {
      id: row

      property string iconName: ""
      property string label: ""
      property var value: null
      property bool showBar: true
      property real fraction: root.rowFraction(row.value)
      property string valueText: WidgetsLogic.percentText(row.value)
      property string valueDescription: row.valueText

      width: parent.width
      spacing: 10

      Ui.Icon {
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: 16
        Layout.preferredHeight: 16
        name: row.iconName
        tint: Theme.mutedForeground
      }

      Text {
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: 60
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 12
        text: row.label
        elide: Text.ElideRight
        Accessible.role: Accessible.StaticText
        Accessible.name: row.label
      }

      Rectangle {
        visible: row.showBar
        Layout.alignment: Qt.AlignVCenter
        Layout.fillWidth: true
        Layout.preferredWidth: 116
        Layout.preferredHeight: 6
        radius: 3
        color: Theme.border

        Rectangle {
          anchors.left: parent.left
          anchors.top: parent.top
          anchors.bottom: parent.bottom
          width: Math.max(0, parent.width * row.fraction)
          radius: 3
          color: Theme.mutedForeground

          Behavior on width {
            NumberAnimation {
              duration: root.animMs
              easing.type: Easing.OutCubic
            }
          }
        }
      }

      Text {
        Layout.alignment: Qt.AlignVCenter
        Layout.fillWidth: !row.showBar
        Layout.minimumWidth: 0
        Layout.preferredWidth: Math.max(38, implicitWidth)
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        color: Theme.mutedForeground
        font.family: "JetBrains Mono"
        font.pixelSize: 12
        text: row.valueText
        Accessible.role: Accessible.StaticText
        Accessible.name: row.label + " " + row.valueDescription
      }
    }

    MetricRow {
      id: cpuRow

      visible: Config.systemCardsCpu
      iconName: "cpu"
      label: qsTr("CPU")
      value: root.cpuValue
    }

    MetricRow {
      id: memoryRow

      visible: Config.systemCardsMemory
      iconName: "memory-stick"
      label: qsTr("Memory")
      value: root.memoryValue
    }

    MetricRow {
      id: networkRow

      visible: Config.systemCardsNetwork
      iconName: "arrow-down-up"
      label: qsTr("Network")
      showBar: false
      readonly property string down: Metrics.network !== null ? MetricsLogic.formatRate(Metrics.network.down) || "--" : "--"
      readonly property string up: Metrics.network !== null ? MetricsLogic.formatRate(Metrics.network.up) || "--" : "--"
      valueText: "↓ " + down + "  ↑ " + up
      valueDescription: qsTr("Download %1, upload %2").arg(down).arg(up)
    }

    MetricRow {
      id: diskRow

      visible: Config.systemCardsDisk
      iconName: "hard-drive"
      label: qsTr("Disk")
      value: Metrics.disk !== null ? Metrics.disk.percent : null
      fraction: MetricsLogic.diskBarFraction(Metrics.disk, Config.systemDiskMode)
      valueText: MetricsLogic.formatDiskPrimary(Metrics.disk, Config.systemDiskMode) || "--"
      valueDescription: Config.systemDiskMount + " " + valueText
    }

    Text {
      visible: root.visibleCards.length === 0
      width: parent.width
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      text: qsTr("No metrics selected")
      Accessible.role: Accessible.StaticText
    }
  }
}
