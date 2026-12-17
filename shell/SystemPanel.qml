pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "lib/metrics.js" as MetricsLogic
import "ui" as Ui

// Anchored System panel: uptime next to the title, a 2 by 2 grid of CPU,
// memory, network and disk cards, and a Top processes card. Values come
// from the Metrics singleton, so they refresh on its tick.
Panel {
  id: root

  panelId: "system"
  title: qsTr("System")
  contentWidth: 400

  trailing: Text {
    anchors.verticalCenter: parent.verticalCenter
    color: Theme.mutedForeground
    font.family: "JetBrains Mono"
    font.pixelSize: 12
    text: Metrics.uptime !== null ? qsTr("up %1").arg(MetricsLogic.formatUptime(Metrics.uptime)) : qsTr("up n/a")
  }

  onOpenChanged: {
    if (open) {
      Metrics.openPanels++;
    } else if (Metrics.openPanels > 0) {
      Metrics.openPanels--;
    }
  }

  component MetricCard: Rectangle {
    id: card

    property string iconName: ""
    property string heading: ""
    default property alias content: contentSlot.data

    Layout.fillWidth: true
    implicitHeight: cardColumn.implicitHeight + 24
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    ColumnLayout {
      id: cardColumn

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: 12
      spacing: 6

      RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Ui.Icon {
          visible: card.iconName !== ""
          Layout.alignment: Qt.AlignVCenter
          name: card.iconName
          tint: Theme.mutedForeground
        }

        Text {
          Layout.fillWidth: true
          Layout.alignment: Qt.AlignVCenter
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          font.weight: Font.Medium
          text: card.heading
        }
      }

      ColumnLayout {
        id: contentSlot

        Layout.fillWidth: true
        spacing: 6
      }
    }
  }

  component Bar: Rectangle {
    id: bar

    property real fraction: 0

    Layout.fillWidth: true
    implicitHeight: 4
    radius: 2
    color: Theme.border

    Rectangle {
      width: Math.max(0, Math.min(1, bar.fraction)) * parent.width
      height: parent.height
      radius: parent.radius
      color: Theme.primary

      Behavior on width {
        Ui.EaseNumber {
          kind: "enter"
          surface: "panel"
        }
      }
    }
  }

  component PrimaryValue: Text {
    Layout.fillWidth: true
    color: Theme.foreground
    font.family: "Inter"
    font.pixelSize: 22
    font.weight: Font.DemiBold
  }

  component SecondaryLine: Text {
    Layout.fillWidth: true
    color: Theme.mutedForeground
    font.family: "JetBrains Mono"
    font.pixelSize: 12
  }

  ColumnLayout {
    width: root.contentWidth
    spacing: 8

    GridLayout {
      Layout.fillWidth: true
      columns: 2
      rowSpacing: 8
      columnSpacing: 8

      MetricCard {
        iconName: "cpu"
        heading: qsTr("CPU")

        PrimaryValue {
          text: Metrics.cpu !== null ? Metrics.cpu + "%" : qsTr("n/a")
        }

        Bar {
          fraction: Metrics.cpu !== null ? Metrics.cpu / 100 : 0
        }

        SecondaryLine {
          text: Metrics.temperature !== null ? Metrics.temperature + "°C" : qsTr("n/a")
        }
      }

      MetricCard {
        iconName: "memory-stick"
        heading: qsTr("Memory")

        PrimaryValue {
          text: Metrics.memory !== null ? MetricsLogic.formatBytes(Metrics.memory.used) : qsTr("n/a")
        }

        Bar {
          fraction: Metrics.memory !== null ? Metrics.memory.percent / 100 : 0
        }

        SecondaryLine {
          text: Metrics.memory !== null ? qsTr("of %1").arg(MetricsLogic.formatTotal(Metrics.memory.total)) : qsTr("n/a")
        }
      }

      MetricCard {
        iconName: "arrow-down-up"
        heading: qsTr("Network")

        SecondaryLine {
          text: Metrics.network !== null ? MetricsLogic.formatRate(Metrics.network.down) + qsTr(" down") : qsTr("n/a")
        }

        SecondaryLine {
          text: Metrics.network !== null ? MetricsLogic.formatRate(Metrics.network.up) + qsTr(" up") : qsTr("n/a")
        }
      }

      MetricCard {
        iconName: "hard-drive"
        heading: qsTr("Disk")

        PrimaryValue {
          text: Metrics.disk !== null ? Metrics.disk.percent + "%" : qsTr("n/a")
        }

        Bar {
          fraction: Metrics.disk !== null ? Metrics.disk.percent / 100 : 0
        }
      }
    }

    Rectangle {
      Layout.fillWidth: true
      implicitHeight: topColumn.implicitHeight + 24
      radius: 12
      color: Theme.elevated
      border.width: 1
      border.color: Theme.border

      ColumnLayout {
        id: topColumn

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 8

        Text {
          Layout.fillWidth: true
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          font.weight: Font.Medium
          text: qsTr("Top processes")
        }

        Text {
          visible: Metrics.topProcesses.length === 0
          Layout.fillWidth: true
          color: Theme.mutedForeground
          font.family: "JetBrains Mono"
          font.pixelSize: 12
          text: qsTr("n/a")
        }

        Repeater {
          model: Metrics.topProcesses

          RowLayout {
            required property var modelData

            Layout.fillWidth: true
            spacing: 8

            Text {
              Layout.fillWidth: true
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 13
              elide: Text.ElideRight
              text: modelData.name
            }

            Text {
              color: Theme.mutedForeground
              font.family: "JetBrains Mono"
              font.pixelSize: 12
              text: modelData.cpu !== null && modelData.cpu !== undefined ? (Math.round(modelData.cpu * 10) / 10) + "%" : "—"
            }

            Text {
              color: Theme.mutedForeground
              font.family: "JetBrains Mono"
              font.pixelSize: 12
              text: modelData.rssBytes !== null && modelData.rssBytes !== undefined ? MetricsLogic.formatBytes(modelData.rssBytes) : qsTr("n/a")
            }
          }
        }
      }
    }
  }
}
