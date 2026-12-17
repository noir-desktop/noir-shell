pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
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
  contentWidth: Math.min(400, Math.max(0, frameGeom.freeWidth - padLeft - padRight))

  function handleKey(event: var): void {
    if (event.key === Qt.Key_C) {
      Metrics.setProcessSort("cpu");
      cpuSortButton.forceActiveFocus(Qt.ShortcutFocusReason);
      event.accepted = true;
    } else if (event.key === Qt.Key_M) {
      Metrics.setProcessSort("rss");
      rssSortButton.forceActiveFocus(Qt.ShortcutFocusReason);
      event.accepted = true;
    }
  }

  trailing: Text {
    anchors.verticalCenter: parent.verticalCenter
    color: Theme.mutedForeground
    font.family: "JetBrains Mono"
    font.pixelSize: 12
    text: Metrics.uptime !== null ? qsTr("up %1").arg(MetricsLogic.formatUptime(Metrics.uptime)) : qsTr("up n/a")
  }

  onOpenChanged: {
    if (open) {
      Metrics.addProcessConsumer(root);
    } else {
      Metrics.removeProcessConsumer(root);
    }
  }

  Component.onDestruction: {
    Metrics.removeProcessConsumer(root);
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

        RowLayout {
          Layout.fillWidth: true
          spacing: 4

          Text {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            font.weight: Font.Medium
            text: qsTr("Top processes")
          }

          Controls.AbstractButton {
            id: cpuSortButton

            implicitWidth: 52
            implicitHeight: 28
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            Accessible.role: Accessible.RadioButton
            Accessible.name: qsTr("Sort by CPU")
            Accessible.checked: Metrics.processSort === "cpu"
            onClicked: Metrics.setProcessSort("cpu")
            Keys.onReturnPressed: clicked()
            Keys.onEnterPressed: clicked()

            HoverHandler {
              cursorShape: Qt.PointingHandCursor
            }

            contentItem: Text {
              anchors.fill: parent
              horizontalAlignment: Text.AlignHCenter
              verticalAlignment: Text.AlignVCenter
              color: Metrics.processSort === "cpu" ? Theme.background : Theme.mutedForeground
              font.family: "Inter"
              font.pixelSize: 12
              font.weight: Font.Medium
              text: qsTr("CPU")
            }

            background: Rectangle {
              radius: 8
              color: Metrics.processSort === "cpu" ? Theme.primary : cpuSortButton.hovered ? Theme.elevated : "transparent"
              border.width: cpuSortButton.visualFocus ? 2 : 0
              border.color: Theme.primary
            }
          }

          Controls.AbstractButton {
            id: rssSortButton

            implicitWidth: 52
            implicitHeight: 28
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            Accessible.role: Accessible.RadioButton
            Accessible.name: qsTr("Sort by memory")
            Accessible.checked: Metrics.processSort === "rss"
            onClicked: Metrics.setProcessSort("rss")
            Keys.onReturnPressed: clicked()
            Keys.onEnterPressed: clicked()

            HoverHandler {
              cursorShape: Qt.PointingHandCursor
            }

            contentItem: Text {
              anchors.fill: parent
              horizontalAlignment: Text.AlignHCenter
              verticalAlignment: Text.AlignVCenter
              color: Metrics.processSort === "rss" ? Theme.background : Theme.mutedForeground
              font.family: "Inter"
              font.pixelSize: 12
              font.weight: Font.Medium
              text: qsTr("Mem")
            }

            background: Rectangle {
              radius: 8
              color: Metrics.processSort === "rss" ? Theme.primary : rssSortButton.hovered ? Theme.elevated : "transparent"
              border.width: rssSortButton.visualFocus ? 2 : 0
              border.color: Theme.primary
            }
          }
        }

        Text {
          visible: !Metrics.processReady && !Metrics.processError
          Layout.fillWidth: true
          color: Theme.mutedForeground
          font.family: "JetBrains Mono"
          font.pixelSize: 12
          text: qsTr("Loading processes…")
          Accessible.role: Accessible.StaticText
          Accessible.name: text
        }

        Text {
          visible: Metrics.processError
          Layout.fillWidth: true
          color: Theme.mutedForeground
          font.family: "JetBrains Mono"
          font.pixelSize: 12
          text: qsTr("Processes unavailable")
          Accessible.role: Accessible.StaticText
          Accessible.name: text
        }

        Text {
          visible: Metrics.processReady && !Metrics.processError && Metrics.topProcesses.length === 0
          Layout.fillWidth: true
          color: Theme.mutedForeground
          font.family: "JetBrains Mono"
          font.pixelSize: 12
          text: qsTr("No processes")
          Accessible.role: Accessible.StaticText
          Accessible.name: text
        }

        Repeater {
          model: Metrics.topProcesses

          RowLayout {
            required property var modelData

            Layout.fillWidth: true
            spacing: 8
            Accessible.role: Accessible.ListItem
            Accessible.name: modelData.name
            Accessible.description: qsTr("PID %1, CPU %2, RSS %3").arg(modelData.pid).arg(modelData.cpu !== null && modelData.cpu !== undefined ? (Math.round(modelData.cpu * 10) / 10) + "%" : "—").arg(modelData.rssBytes !== null && modelData.rssBytes !== undefined ? MetricsLogic.formatBytes(modelData.rssBytes) : qsTr("n/a"))

            Text {
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 13
              elide: Text.ElideRight
              text: modelData.name
            }

            Text {
              Layout.alignment: Qt.AlignVCenter
              color: Theme.mutedForeground
              font.family: "JetBrains Mono"
              font.pixelSize: 12
              text: modelData.cpu !== null && modelData.cpu !== undefined ? (Math.round(modelData.cpu * 10) / 10) + "%" : "—"
            }

            Text {
              Layout.alignment: Qt.AlignVCenter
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
