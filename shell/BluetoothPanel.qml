pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "lib/bluetooth.js" as BluetoothLogic

// Anchored Bluetooth panel: radio toggle, device rows with connect and
// disconnect actions, and the busy states while an action runs.
Panel {
  id: root

  readonly property var adapter: BluetoothState.adapter
  readonly property bool radioOn: adapter !== null && adapter.enabled
  readonly property var rows: root.open && radioOn ? BluetoothState.devices : []

  panelId: "bluetooth"
  title: qsTr("Bluetooth")
  contentWidth: 320

  trailing: Toggle {
    checked: root.radioOn
    enabled: root.adapter !== null
    Accessible.name: qsTr("Bluetooth")
    onToggled: {
      if (root.adapter) {
        root.adapter.enabled = checked;
      }
    }
  }

  ColumnLayout {
    width: root.contentWidth
    spacing: 8

    Repeater {
      model: root.rows

      RowLayout {
        id: deviceRow

        required property var modelData
        required property int index

        readonly property string rowName: BluetoothLogic.displayName(modelData)
        readonly property string action: BluetoothLogic.actionFor(modelData)
        readonly property bool busy: action === "none"
        readonly property string busyAction: modelData.state === "Connecting" ? "connect" : modelData.state === "Disconnecting" ? "disconnect" : ""
        readonly property string shownAction: busy ? busyAction : action
        readonly property bool hasAction: shownAction === "connect" || shownAction === "disconnect"

        Layout.fillWidth: true
        spacing: 12

        Icon {
          Layout.alignment: Qt.AlignVCenter
          name: BluetoothLogic.iconName(modelData.icon)
          tint: Theme.foreground
        }

        ColumnLayout {
          Layout.fillWidth: true
          Layout.alignment: Qt.AlignVCenter
          spacing: 2

          Text {
            Layout.fillWidth: true
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 13
            elide: Text.ElideRight
            text: deviceRow.rowName
          }

          Text {
            Layout.fillWidth: true
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            elide: Text.ElideRight
            text: BluetoothLogic.statusText(modelData)
          }
        }

        Controls.AbstractButton {
          id: actionButton

          visible: deviceRow.hasAction
          enabled: !deviceRow.busy
          implicitWidth: actionButtonRow.implicitWidth + 24
          implicitHeight: 32
          hoverEnabled: true
          opacity: deviceRow.busy ? 0.5 : 1
          Accessible.role: Accessible.Button
          Accessible.name: (deviceRow.shownAction === "disconnect" ? qsTr("Disconnect %1") : qsTr("Connect %1")).arg(deviceRow.rowName)
          onClicked: {
            if (deviceRow.shownAction === "disconnect") {
              console.log("noir-shell: bluetooth disconnect " + deviceRow.rowName);
              modelData.device.disconnect();
            } else if (deviceRow.shownAction === "connect") {
              console.log("noir-shell: bluetooth connect " + deviceRow.rowName);
              modelData.device.connect();
            }
          }

          HoverHandler {
            cursorShape: Qt.PointingHandCursor
          }

          Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
              clicked();
              event.accepted = true;
            }
          }

          contentItem: RowLayout {
            id: actionButtonRow

            spacing: 6

            Text {
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 13
              text: deviceRow.shownAction === "disconnect" ? qsTr("Disconnect") : qsTr("Connect")
              verticalAlignment: Text.AlignVCenter
            }
          }

          background: Rectangle {
            radius: height / 2
            color: actionButton.down ? Theme.neutral : actionButton.hovered ? Qt.lighter(Theme.elevated, 1.15) : Theme.elevated
            border.width: actionButton.visualFocus ? 2 : 1
            border.color: actionButton.visualFocus ? Theme.primary : Theme.border
          }
        }
      }
    }
  }
}
