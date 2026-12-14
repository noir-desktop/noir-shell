pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "lib/wifi.js" as WifiLogic

Panel {
  id: root

  panelId: "wifi"
  title: qsTr("Wi-Fi")
  contentWidth: 320

  readonly property bool radioOn: WifiState.device !== null && WifiState.enabled && WifiState.hardwareEnabled
  readonly property var rows: open && radioOn ? WifiState.networks : []
  readonly property var rowsByNetwork: new Map(rows.map(row => [row.network, row]))
  readonly property bool available: WifiState.backendAvailable && WifiState.device !== null

  trailing: Toggle {
    checked: root.radioOn
    enabled: root.available && WifiState.hardwareEnabled
    Accessible.name: qsTr("Wi-Fi")
    onToggled: WifiState.setEnabled(checked)
  }

  // Keep delegates attached to the same network when the signal order changes.
  function syncRows(): void {
    for (let i = networkModel.count - 1; i >= 0; i--) {
      if (!rowsByNetwork.has(networkModel.get(i).networkRef)) {
        networkModel.remove(i);
      }
    }
    for (let i = 0; i < rows.length; i++) {
      const network = rows[i].network;
      let existing = i;
      while (existing < networkModel.count && networkModel.get(existing).networkRef !== network) {
        existing++;
      }
      if (existing === networkModel.count) {
        networkModel.insert(i, { networkRef: network });
      } else if (existing !== i) {
        networkModel.move(existing, i, 1);
      }
    }
  }

  onRowsByNetworkChanged: syncRows()

  function activate(row: var): void {
    switch (WifiLogic.actionFor(row)) {
    case "connect":
      console.log("noir-shell: wifi connect");
      row.network.connect();
      break;
    case "disconnect":
      console.log("noir-shell: wifi disconnect");
      row.network.disconnect();
      break;
    }
  }

  ListModel {
    id: networkModel
  }

  ColumnLayout {
    width: root.contentWidth
    spacing: 8

    Flickable {
      visible: root.radioOn && networkModel.count > 0
      Layout.fillWidth: true
      implicitHeight: Math.min(networkList.implicitHeight, 360)
      contentWidth: width
      contentHeight: networkList.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      Controls.ScrollBar.vertical: Controls.ScrollBar {}

      ColumnLayout {
        id: networkList

        width: parent.width
        spacing: 8

        Repeater {
          model: networkModel

          Rectangle {
            id: networkRow

            required property var networkRef
            required property int index

            readonly property var row: root.rowsByNetwork.get(networkRef) ?? null
            readonly property string action: row ? WifiLogic.actionFor(row) : "none"
            readonly property string status: row ? WifiLogic.statusText(row) : ""

            visible: row !== null
            Layout.fillWidth: true
            implicitHeight: Math.max(48, rowContent.implicitHeight + 12)
            radius: 12
            color: Theme.elevated
            Accessible.role: Accessible.Grouping
            Accessible.name: row?.name ?? ""
            Accessible.description: status

            Component.onCompleted: {
              if (Motion.speed("panel") !== 0) {
                opacity = 0;
                appear.start();
              }
            }

            SequentialAnimation {
              id: appear

              PauseAnimation {
                duration: Motion.stagger(networkRow.index, Motion.cascadeStepMs, "panel")
              }
              NumberAnimation {
                target: networkRow
                property: "opacity"
                from: 0
                to: 1
                duration: Motion.duration(Motion.blendMs, "panel")
              }
            }

            RowLayout {
              id: rowContent

              anchors.fill: parent
              anchors.margins: 6
              anchors.leftMargin: 8
              anchors.rightMargin: 8
              spacing: 8

              Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                radius: 8
                color: Theme.border

                Icon {
                  anchors.centerIn: parent
                  name: networkRow.row ? WifiLogic.rowIconName(networkRow.row) : ""
                  tint: networkRow.row?.connected ? Theme.success : Theme.mutedForeground
                }
              }

              ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                  Layout.fillWidth: true
                  textFormat: Text.PlainText
                  elide: Text.ElideRight
                  text: networkRow.row?.name ?? ""
                  font.family: "Inter"
                  font.pixelSize: 13
                  font.weight: Font.DemiBold
                  color: Theme.foreground
                  Accessible.ignored: true
                }

                Text {
                  Layout.fillWidth: true
                  text: networkRow.status
                  textFormat: Text.PlainText
                  elide: Text.ElideRight
                  font.family: "Inter"
                  font.pixelSize: 12
                  color: Theme.mutedForeground
                  Accessible.ignored: true
                }
              }

              PanelPill {
                label: networkRow.row?.connected || networkRow.row?.disconnecting ? qsTr("Disconnect") : qsTr("Connect")
                Layout.preferredHeight: 28
                enabled: networkRow.action !== "none"
                opacity: enabled ? 1 : 0.5
                Accessible.name: qsTr("%1 %2").arg(label).arg(networkRow.row?.name ?? "")
                onClicked: root.activate(networkRow.row)
              }
            }
          }
        }
      }
    }
  }
}
