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

  property bool showSettings: false

  function diskPrimaryText(): string {
    const text = MetricsLogic.formatDiskPrimary(Metrics.disk, Config.systemDiskMode);
    return text !== null ? text : qsTr("n/a");
  }

  function spanFull(card: string): bool {
    const on = {
      cpu: Config.systemCardsCpu,
      memory: Config.systemCardsMemory,
      network: Config.systemCardsNetwork,
      disk: Config.systemCardsDisk
    };
    let count = 0;
    let last = "";
    for (const key of ["cpu", "memory", "network", "disk"]) {
      if (on[key]) {
        count++;
        last = key;
      }
    }
    return count % 2 === 1 && card === last;
  }

  function diskBarFraction(): real {
    if (Metrics.disk === null || Metrics.disk === undefined || !(Metrics.disk.total > 0)) {
      return 0;
    }
    if (Config.systemDiskMode === "free") {
      return Math.max(0, Math.min(1, (Metrics.disk.total - Metrics.disk.used) / Metrics.disk.total));
    }
    return Math.max(0, Math.min(1, Metrics.disk.used / Metrics.disk.total));
  }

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

  trailing: RowLayout {
    anchors.verticalCenter: parent.verticalCenter
    spacing: 4

    Text {
      Layout.alignment: Qt.AlignVCenter
      color: Theme.mutedForeground
      font.family: "JetBrains Mono"
      font.pixelSize: 12
      text: Metrics.uptime !== null ? qsTr("up %1").arg(MetricsLogic.formatUptime(Metrics.uptime)) : qsTr("up n/a")
    }

    Controls.AbstractButton {
      id: settingsButton

      implicitWidth: 28
      implicitHeight: 28
      hoverEnabled: true
      focusPolicy: Qt.StrongFocus
      Accessible.role: Accessible.Button
      Accessible.name: qsTr("Display settings")
      Accessible.description: root.showSettings ? qsTr("Hide display settings") : qsTr("Show display settings")
      onClicked: root.showSettings = !root.showSettings
      Keys.onReturnPressed: clicked()
      Keys.onEnterPressed: clicked()

      HoverHandler {
        cursorShape: Qt.PointingHandCursor
      }

      contentItem: Item {
        Ui.Icon {
          anchors.centerIn: parent
          width: 18
          height: width
          name: "settings"
          tint: root.showSettings ? Theme.foreground : Theme.mutedForeground
        }
      }

      background: Rectangle {
        radius: 8
        color: settingsButton.down ? Theme.border : (settingsButton.hovered || root.showSettings) ? Theme.elevated : "transparent"
        border.width: settingsButton.visualFocus ? 2 : 0
        border.color: Theme.primary
      }
    }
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

  component PillButton: Controls.AbstractButton {
    id: pill

    property string label: ""
    property bool selected: false
    property int textAlignment: Text.AlignHCenter
    property string iconName: ""

    implicitWidth: 52
    implicitHeight: 28
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()

    HoverHandler {
      cursorShape: Qt.PointingHandCursor
    }

    contentItem: Item {
      Ui.Icon {
        visible: pill.iconName !== ""
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14
        name: pill.iconName
        tint: pill.selected ? Theme.background : Theme.mutedForeground
      }

      Text {
        anchors.fill: parent
        anchors.leftMargin: pill.iconName !== "" ? 26 : 8
        anchors.rightMargin: 8
        horizontalAlignment: pill.textAlignment
        verticalAlignment: Text.AlignVCenter
        color: pill.selected ? Theme.background : Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        font.weight: Font.Medium
        elide: Text.ElideRight
        text: pill.label
      }
    }

    background: Rectangle {
      radius: 8
      color: pill.selected ? Theme.primary : pill.hovered ? Theme.elevated : "transparent"
      border.width: pill.visualFocus ? 2 : 0
      border.color: Theme.primary
    }
  }

  ColumnLayout {
    width: root.contentWidth
    spacing: 8

    GridLayout {
      visible: !root.showSettings
      Layout.fillWidth: true
      columns: 2
      rowSpacing: 8
      columnSpacing: 8

      MetricCard {
        visible: Config.systemCardsCpu
        Layout.fillHeight: true
        Layout.columnSpan: root.spanFull("cpu") ? 2 : 1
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
        visible: Config.systemCardsMemory
        Layout.fillHeight: true
        Layout.columnSpan: root.spanFull("memory") ? 2 : 1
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
        visible: Config.systemCardsNetwork
        Layout.fillHeight: true
        Layout.columnSpan: root.spanFull("network") ? 2 : 1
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
        visible: Config.systemCardsDisk
        Layout.fillHeight: true
        Layout.columnSpan: root.spanFull("disk") ? 2 : 1
        iconName: "hard-drive"
        heading: qsTr("Disk")

        PrimaryValue {
          text: root.diskPrimaryText()
        }

        Bar {
          fraction: root.diskBarFraction()
        }

        SecondaryLine {
          maximumLineCount: 1
          elide: Text.ElideRight
          text: Config.systemDiskMount
        }
      }
    }

    Rectangle {
      visible: root.showSettings
      Layout.fillWidth: true
      implicitHeight: settingsColumn.implicitHeight + 24
      radius: 12
      color: Theme.elevated
      border.width: 1
      border.color: Theme.border

      ColumnLayout {
        id: settingsColumn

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
          text: qsTr("Display settings")
          Accessible.role: Accessible.Heading
          Accessible.name: text
        }

        Text {
          Layout.fillWidth: true
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: qsTr("Disk")
        }

        Repeater {
          model: Metrics.diskMounts

          PillButton {
            required property string modelData

            Layout.fillWidth: true
            label: modelData
            textAlignment: Text.AlignLeft
            selected: modelData === Config.systemDiskMount
            Accessible.role: Accessible.RadioButton
            Accessible.name: modelData
            Accessible.checked: modelData === Config.systemDiskMount
            onClicked: Config.setKey(["system", "disk", "mount"], modelData)
          }
        }

        Text {
          visible: Metrics.diskMounts.length === 0
          Layout.fillWidth: true
          color: Theme.mutedForeground
          font.family: "JetBrains Mono"
          font.pixelSize: 12
          text: Metrics.disk !== null ? qsTr("Using %1").arg(Config.systemDiskMount) : qsTr("Disk list unavailable")
        }

        Text {
          Layout.fillWidth: true
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: qsTr("Show disk as")
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: 4

          PillButton {
            Layout.fillWidth: true
            label: qsTr("Percent")
            selected: Config.systemDiskMode === "percent"
            Accessible.role: Accessible.RadioButton
            Accessible.name: qsTr("Show disk as percent")
            Accessible.checked: Config.systemDiskMode === "percent"
            onClicked: Config.setKey(["system", "disk", "mode"], "percent")
          }

          PillButton {
            Layout.fillWidth: true
            label: qsTr("Used")
            selected: Config.systemDiskMode === "used"
            Accessible.role: Accessible.RadioButton
            Accessible.name: qsTr("Show disk used bytes")
            Accessible.checked: Config.systemDiskMode === "used"
            onClicked: Config.setKey(["system", "disk", "mode"], "used")
          }

          PillButton {
            Layout.fillWidth: true
            label: qsTr("Free")
            selected: Config.systemDiskMode === "free"
            Accessible.role: Accessible.RadioButton
            Accessible.name: qsTr("Show disk free bytes")
            Accessible.checked: Config.systemDiskMode === "free"
            onClicked: Config.setKey(["system", "disk", "mode"], "free")
          }
        }

        Text {
          Layout.fillWidth: true
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: qsTr("Cards")
        }

        GridLayout {
          Layout.fillWidth: true
          columns: 2
          rowSpacing: 4
          columnSpacing: 4

          PillButton {
            Layout.fillWidth: true
            label: qsTr("CPU")
            selected: Config.systemCardsCpu
            Accessible.role: Accessible.CheckBox
            Accessible.name: qsTr("CPU card")
            Accessible.checked: Config.systemCardsCpu
            onClicked: Config.setKey(["system", "cards", "cpu"], !Config.systemCardsCpu)
          }

          PillButton {
            Layout.fillWidth: true
            label: qsTr("Memory")
            selected: Config.systemCardsMemory
            Accessible.role: Accessible.CheckBox
            Accessible.name: qsTr("Memory card")
            Accessible.checked: Config.systemCardsMemory
            onClicked: Config.setKey(["system", "cards", "memory"], !Config.systemCardsMemory)
          }

          PillButton {
            Layout.fillWidth: true
            label: qsTr("Network")
            selected: Config.systemCardsNetwork
            Accessible.role: Accessible.CheckBox
            Accessible.name: qsTr("Network card")
            Accessible.checked: Config.systemCardsNetwork
            onClicked: Config.setKey(["system", "cards", "network"], !Config.systemCardsNetwork)
          }

          PillButton {
            Layout.fillWidth: true
            label: qsTr("Disk")
            selected: Config.systemCardsDisk
            Accessible.role: Accessible.CheckBox
            Accessible.name: qsTr("Disk card")
            Accessible.checked: Config.systemCardsDisk
            onClicked: Config.setKey(["system", "cards", "disk"], !Config.systemCardsDisk)
          }
        }
      }
    }

    Rectangle {
      visible: !root.showSettings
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

          PillButton {
            id: cpuSortButton

            implicitWidth: 76
            label: qsTr("CPU")
            iconName: "cpu"
            selected: Metrics.processSort === "cpu"
            Accessible.role: Accessible.RadioButton
            Accessible.name: qsTr("Sort by CPU")
            Accessible.checked: Metrics.processSort === "cpu"
            onClicked: Metrics.setProcessSort("cpu")
          }

          PillButton {
            id: rssSortButton

            implicitWidth: 76
            label: qsTr("Mem")
            iconName: "memory-stick"
            selected: Metrics.processSort === "rss"
            Accessible.role: Accessible.RadioButton
            Accessible.name: qsTr("Sort by memory")
            Accessible.checked: Metrics.processSort === "rss"
            onClicked: Metrics.setProcessSort("rss")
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
