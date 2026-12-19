pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "lib/widgets.js" as WidgetsLogic
import "ui" as Ui

// Desktop System card at the Paper position: CPU, Memory and Disk rows
// with an icon, a label, a 116 px bar and the percent in mono.
// Registers as a Metrics consumer only while it is visible.
WidgetCard {
  id: root

  title: qsTr("System")
  iconName: "cpu"
  width: 336
  height: 180

  readonly property var cpuValue: Metrics.cpu
  readonly property var memoryValue: Metrics.memory !== null && Metrics.memory !== undefined ? Metrics.memory.percent : null
  readonly property var diskValue: Metrics.disk !== null && Metrics.disk !== undefined ? Metrics.disk.percent : null
  readonly property real animMs: Motion.speed("panel") === 0 ? 0 : Motion.duration(Motion.fadeMs, "panel")

  function rowFraction(value: var): real {
    if (typeof value !== "number" || !isFinite(value)) {
      return 0;
    }
    return Math.max(0, Math.min(1, value / 100));
  }

  function register(): void {
    Metrics.addProcessConsumer(root);
  }

  function unregister(): void {
    Metrics.removeProcessConsumer(root);
  }

  onVisibleChanged: {
    if (visible) {
      register();
    } else {
      unregister();
    }
  }

  Component.onCompleted: {
    if (visible) {
      register();
    }
  }

  Component.onDestruction: {
    unregister();
  }

  Column {
    width: parent.width
    topPadding: 12
    spacing: 24

    component MetricRow: RowLayout {
      id: row

      property string iconName: ""
      property string label: ""
      property var value: null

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

      Item {
        Layout.fillWidth: true
      }

      Rectangle {
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: 116
        Layout.preferredHeight: 6
        radius: 3
        color: Theme.border

        Rectangle {
          anchors.left: parent.left
          anchors.top: parent.top
          anchors.bottom: parent.bottom
          width: Math.max(0, parent.width * root.rowFraction(row.value))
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
        Layout.preferredWidth: 38
        horizontalAlignment: Text.AlignRight
        color: Theme.mutedForeground
        font.family: "JetBrains Mono"
        font.pixelSize: 12
        text: WidgetsLogic.percentText(row.value)
        Accessible.role: Accessible.StaticText
        Accessible.name: row.label + " " + WidgetsLogic.percentText(row.value)
      }
    }

    MetricRow {
      iconName: "cpu"
      label: qsTr("CPU")
      value: root.cpuValue
    }

    MetricRow {
      iconName: "memory-stick"
      label: qsTr("Memory")
      value: root.memoryValue
    }

    MetricRow {
      iconName: "hard-drive"
      label: qsTr("Disk")
      value: root.diskValue
    }
  }
}
