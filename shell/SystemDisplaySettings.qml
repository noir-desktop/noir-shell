pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

ColumnLayout {
  id: root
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

    SystemPillButton {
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

    SystemPillButton {
      Layout.fillWidth: true
      label: qsTr("Percent")
      selected: Config.systemDiskMode === "percent"
      Accessible.role: Accessible.RadioButton
      Accessible.name: qsTr("Show disk as percent")
      Accessible.checked: Config.systemDiskMode === "percent"
      onClicked: Config.setKey(["system", "disk", "mode"], "percent")
    }

    SystemPillButton {
      Layout.fillWidth: true
      label: qsTr("Used")
      selected: Config.systemDiskMode === "used"
      Accessible.role: Accessible.RadioButton
      Accessible.name: qsTr("Show disk used bytes")
      Accessible.checked: Config.systemDiskMode === "used"
      onClicked: Config.setKey(["system", "disk", "mode"], "used")
    }

    SystemPillButton {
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

    SystemPillButton {
      Layout.fillWidth: true
      label: qsTr("CPU")
      selected: Config.systemCardsCpu
      Accessible.role: Accessible.CheckBox
      Accessible.name: qsTr("CPU card")
      Accessible.checked: Config.systemCardsCpu
      onClicked: Config.setKey(["system", "cards", "cpu"], !Config.systemCardsCpu)
    }

    SystemPillButton {
      Layout.fillWidth: true
      label: qsTr("Memory")
      selected: Config.systemCardsMemory
      Accessible.role: Accessible.CheckBox
      Accessible.name: qsTr("Memory card")
      Accessible.checked: Config.systemCardsMemory
      onClicked: Config.setKey(["system", "cards", "memory"], !Config.systemCardsMemory)
    }

    SystemPillButton {
      Layout.fillWidth: true
      label: qsTr("Network")
      selected: Config.systemCardsNetwork
      Accessible.role: Accessible.CheckBox
      Accessible.name: qsTr("Network card")
      Accessible.checked: Config.systemCardsNetwork
      onClicked: Config.setKey(["system", "cards", "network"], !Config.systemCardsNetwork)
    }

    SystemPillButton {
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
