pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "lib/bluetooth.js" as BluetoothLogic

// Anchored Bluetooth panel: radio toggle, scan control for nearby devices,
// device rows with connect, disconnect and pair actions, and the busy and
// failure states while an action runs.
Panel {
  id: root

  readonly property var adapter: BluetoothState.adapter
  readonly property bool radioOn: adapter !== null && adapter.enabled
  readonly property bool discovering: adapter !== null && adapter.discovering
  readonly property var rows: root.open && radioOn ? BluetoothLogic.visibleDevices(BluetoothState.devices, scanned) : []

  property bool scanned: false
  property var pendingPairs: []
  property var failedPairs: []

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

  function clearRowFailure(name: string): void {
    const kept = [];
    for (let i = 0; i < failedPairs.length; i++) {
      if (failedPairs[i] !== name) {
        kept.push(failedPairs[i]);
      }
    }
    failedPairs = kept;
  }

  function checkPairs(): void {
    const now = Date.now();
    const kept = [];
    let changed = false;
    for (let i = 0; i < pendingPairs.length; i++) {
      const entry = pendingPairs[i];
      const raw = entry.device;
      if (!raw) {
        changed = true;
        continue;
      }
      if (raw.paired === true) {
        clearRowFailure(entry.name);
        changed = true;
        continue;
      }
      if (raw.pairing !== true || now - entry.since > 30000) {
        raw.cancelPair();
        let known = false;
        for (let j = 0; j < failedPairs.length; j++) {
          if (failedPairs[j] === entry.name) {
            known = true;
            break;
          }
        }
        if (!known) {
          failedPairs = failedPairs.concat([entry.name]);
        }
        changed = true;
        continue;
      }
      kept.push(entry);
    }
    if (changed || kept.length !== pendingPairs.length) {
      pendingPairs = kept;
    }
  }

  function stopScan(reason: string): void {
    if (root.adapter && root.adapter.discovering) {
      root.adapter.discovering = false;
    }
    scanTimer.stop();
    if (root._scanLogged) {
      console.log("noir-shell: bluetooth scan stop " + reason);
      root._scanLogged = false;
    }
  }

  property bool _scanLogged: false

  Connections {
    target: BluetoothState
    function onDevicesChanged(): void {
      root.checkPairs();
    }
  }

  onRadioOnChanged: {
    if (!radioOn) {
      stopScan("off");
    }
  }

  onOpenChanged: {
    if (open) {
      scanned = false;
    } else {
      stopScan("closed");
      pendingPairs = [];
      failedPairs = [];
    }
  }

  Timer {
    id: scanTimer

    interval: 30000
    repeat: false
    onTriggered: root.stopScan("timeout")
  }

  Timer {
    id: pairWatch

    interval: 1000
    repeat: true
    running: root.open && root.pendingPairs.length > 0
    onTriggered: root.checkPairs()
  }

  component StateCard: Rectangle {
    id: card

    property string message: ""

    Layout.fillWidth: true
    implicitHeight: stateLabel.implicitHeight + 32
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    Text {
      id: stateLabel

      anchors.centerIn: parent
      width: parent.width - 32
      horizontalAlignment: Text.AlignHCenter
      wrapMode: Text.WordWrap
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 13
      text: card.message
    }
  }

  ColumnLayout {
    width: root.contentWidth
    spacing: 8

    RowLayout {
      visible: root.radioOn
      Layout.fillWidth: true
      spacing: 12

      ColumnLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        spacing: 2

        Text {
          Layout.fillWidth: true
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 13
          text: qsTr("Nearby devices")
        }

        Text {
          Layout.fillWidth: true
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: qsTr("Visible while this panel is open")
        }
      }

      Controls.AbstractButton {
        id: scanButton

        implicitWidth: scanButtonRow.implicitWidth + 24
        implicitHeight: 32
        hoverEnabled: true
        enabled: root.adapter !== null
        opacity: root.discovering ? 0.5 : 1
        Accessible.role: Accessible.Button
        Accessible.name: root.discovering ? qsTr("Scanning") : qsTr("Scan")
        onClicked: {
          if (!root.adapter) {
            return;
          }
          if (root.adapter.discovering) {
            root.stopScan("user");
          } else {
            root.adapter.discovering = true;
            root.scanned = true;
            root._scanLogged = true;
            console.log("noir-shell: bluetooth scan start");
            scanTimer.restart();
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
          id: scanButtonRow

          spacing: 6

          Icon {
            name: "radio"
            tint: Theme.foreground
          }

          Text {
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 13
            text: root.discovering ? qsTr("Scanning") : qsTr("Scan")
            verticalAlignment: Text.AlignVCenter
          }
        }

        background: Rectangle {
          radius: height / 2
          color: scanButton.down ? Theme.neutral : scanButton.hovered ? Qt.lighter(Theme.elevated, 1.15) : Theme.elevated
          border.width: scanButton.visualFocus ? 2 : 1
          border.color: scanButton.visualFocus ? Theme.primary : Theme.border
        }
      }
    }

    StateCard {
      visible: root.radioOn && root.discovering && root.rows.length === 0
      message: qsTr("Scanning for devices...")
    }

    Repeater {
      model: root.rows

      RowLayout {
        id: deviceRow

        required property var modelData
        required property int index

        readonly property string rowName: BluetoothLogic.displayName(modelData)
        readonly property string action: BluetoothLogic.actionFor(modelData)
        readonly property bool busy: action === "none"
        readonly property string busyAction: modelData.state === "Connecting" ? "connect" : modelData.state === "Disconnecting" ? "disconnect" : modelData.pairing === true ? "pair" : ""
        readonly property string shownAction: busy ? busyAction : action
        readonly property bool hasAction: shownAction === "connect" || shownAction === "disconnect" || shownAction === "pair"
        readonly property bool failed: {
          if (busy || modelData.connected === true || modelData.paired === true) {
            return false;
          }
          for (let i = 0; i < failedPairs.length; i++) {
            if (failedPairs[i] === rowName) {
              return true;
            }
          }
          return false;
        }

        Layout.fillWidth: true
        spacing: 12
        opacity: Motion.speed("panel") === 0 ? 1 : 0

        Component.onCompleted: {
          if (Motion.speed("panel") !== 0) {
            appearAnim.start();
          }
        }

        SequentialAnimation {
          id: appearAnim

          PauseAnimation {
            duration: Motion.stagger(deviceRow.index, Motion.cascadeStepMs, "panel")
          }
          NumberAnimation {
            target: deviceRow
            property: "opacity"
            from: 0
            to: 1
            duration: Motion.duration(Motion.blendMs, "panel")
          }
        }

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
            color: deviceRow.failed ? Theme.destructive : Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            elide: Text.ElideRight
            text: deviceRow.failed ? qsTr("Pairing failed") : BluetoothLogic.statusText(modelData)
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
          Accessible.name: (deviceRow.shownAction === "disconnect" ? qsTr("Disconnect %1") : deviceRow.shownAction === "connect" ? qsTr("Connect %1") : qsTr("Pair %1")).arg(deviceRow.rowName)
          onClicked: {
            root.clearRowFailure(deviceRow.rowName);
            if (deviceRow.shownAction === "disconnect") {
              console.log("noir-shell: bluetooth disconnect " + deviceRow.rowName);
              modelData.device.disconnect();
            } else if (deviceRow.shownAction === "connect") {
              console.log("noir-shell: bluetooth connect " + deviceRow.rowName);
              modelData.device.connect();
            } else if (deviceRow.shownAction === "pair") {
              console.log("noir-shell: bluetooth pair " + deviceRow.rowName);
              modelData.device.pair();
              root.pendingPairs = root.pendingPairs.concat([{ device: modelData.device, name: deviceRow.rowName, since: Date.now() }]);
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
              text: deviceRow.shownAction === "disconnect" ? qsTr("Disconnect") : deviceRow.shownAction === "connect" ? qsTr("Connect") : qsTr("Pair")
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
