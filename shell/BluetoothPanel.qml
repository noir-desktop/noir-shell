pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "lib/bluetooth.js" as BluetoothLogic

// Anchored Bluetooth panel: radio toggle, scan control for nearby devices,
// device rows with connect, disconnect and pair actions, the Loading, Empty,
// Error and Disabled states, and the Bluetooth settings button.
Panel {
  id: root

  readonly property var adapter: BluetoothState.adapter
  readonly property bool blocked: BluetoothState.state === "blocked"
  readonly property bool radioOn: adapter !== null && adapter.enabled
  readonly property bool discovering: adapter !== null && adapter.discovering
  readonly property var rows: root.open && radioOn ? BluetoothLogic.visibleDevices(BluetoothState.devices, scanned) : []
  readonly property var groupedRows: BluetoothLogic.groupDevices(rows)
  readonly property bool isError: root.adapter === null
  readonly property bool isDisabled: !isError && !radioOn
  readonly property bool isLoading: !isError && !isDisabled && discovering && rows.length === 0
  readonly property bool isEmpty: !isError && !isDisabled && !discovering && rows.length === 0

  property bool scanned: false
  property var pendingOps: []
  property var failedOps: []
  property var editingDevice: null

  panelId: "bluetooth"
  title: qsTr("Bluetooth")
  contentWidth: 380

  trailing: Toggle {
    checked: root.radioOn
    enabled: root.adapter !== null && !root.blocked
    Accessible.name: qsTr("Bluetooth")
    onToggled: {
      if (root.adapter) {
        root.adapter.enabled = checked;
      }
    }
  }

  function clearRowFailure(name: string): void {
    const kept = [];
    for (let i = 0; i < failedOps.length; i++) {
      if (failedOps[i].name !== name) {
        kept.push(failedOps[i]);
      }
    }
    if (kept.length !== failedOps.length) {
      failedOps = kept;
    }
  }

  function rowFailure(name: string): string {
    for (let i = 0; i < failedOps.length; i++) {
      if (failedOps[i].name === name) {
        return failedOps[i].kind;
      }
    }
    return "";
  }

  function mappedFor(raw: var): var {
    const list = BluetoothState.mappedDevices;
    for (let i = 0; i < list.length; i++) {
      if (list[i].device === raw) {
        return list[i];
      }
    }
    return null;
  }

  function failOp(entry: var): void {
    if (entry.kind === "pair" && entry.device) {
      entry.device.cancelPair();
    }
    if (rowFailure(entry.name) === "") {
      failedOps = failedOps.concat([{ name: entry.name, kind: entry.kind }]);
    }
  }

  function checkOps(): void {
    const now = Date.now();
    const kept = [];
    for (let i = 0; i < pendingOps.length; i++) {
      const entry = pendingOps[i];
      const mapped = entry.device ? mappedFor(entry.device) : null;
      if (!mapped) {
        continue;
      }
      const elapsed = now - entry.since;
      if (entry.kind === "pair") {
        if (mapped.paired === true) {
          clearRowFailure(entry.name);
          continue;
        }
        if ((mapped.pairing !== true && elapsed > 2000) || elapsed > 30000) {
          failOp(entry);
          continue;
        }
        kept.push(entry);
      } else if (entry.kind === "connect") {
        if (mapped.connected === true) {
          clearRowFailure(entry.name);
          continue;
        }
        if ((mapped.state !== "Connecting" && mapped.state !== "Connected" && elapsed > 2000) || elapsed > 15000) {
          failOp(entry);
          continue;
        }
        kept.push(entry);
      } else if (entry.kind === "disconnect") {
        if (mapped.connected !== true) {
          clearRowFailure(entry.name);
          continue;
        }
        if (elapsed > 15000) {
          failOp(entry);
          continue;
        }
        kept.push(entry);
      }
    }
    if (kept.length !== pendingOps.length) {
      pendingOps = kept;
    }
  }

  function startScan(): void {
    if (!root.adapter) {
      return;
    }
    root.adapter.discovering = true;
    root.scanned = true;
    root._scanLogged = true;
    console.log("noir-shell: bluetooth scan start");
    scanTimer.restart();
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
      root.checkOps();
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
      pendingOps = [];
      failedOps = [];
      editingDevice = null;
    }
  }

  Timer {
    id: scanTimer

    interval: 30000
    repeat: false
    onTriggered: root.stopScan("timeout")
  }

  Timer {
    id: opsWatch

    interval: 1000
    repeat: true
    running: root.open && root.pendingOps.length > 0
    onTriggered: root.checkOps()
  }

  component DeviceSection: Rectangle {
    id: section

    property string title: ""
    property var devices: []

    visible: devices.length > 0
    Layout.fillWidth: true
    implicitHeight: sectionColumn.implicitHeight + 20
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    ColumnLayout {
      id: sectionColumn

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: 10
      spacing: 8

      Text {
        Layout.fillWidth: true
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        font.weight: Font.Medium
        text: section.title
      }

      Repeater {
        model: section.devices

        Rectangle {
          id: deviceRow

          required property var modelData
          required property int index

          readonly property string rowName: BluetoothLogic.displayName(modelData)
          readonly property string action: BluetoothLogic.actionFor(modelData)
          readonly property bool busy: action === "none"
          readonly property string busyAction: modelData.state === "Connecting" ? "connect" : modelData.state === "Disconnecting" ? "disconnect" : modelData.pairing === true ? "pair" : ""
          readonly property string shownAction: busy ? busyAction : action
          readonly property bool hasAction: shownAction === "connect" || shownAction === "disconnect" || shownAction === "pair"
          readonly property bool canRename: modelData.connected === true || modelData.paired === true
          readonly property string failure: {
            if (busy || modelData.connected === true || modelData.paired === true) {
              return "";
            }
            return rowFailure(rowName);
          }
          readonly property string failureText: failure === "pair" ? qsTr("Pairing failed") : failure === "connect" ? qsTr("Connection failed") : failure === "disconnect" ? qsTr("Disconnection failed") : ""

          Layout.fillWidth: true
          implicitHeight: deviceRowLayout.implicitHeight + 16
          radius: 10
          color: Theme.surface
          border.width: 1
          border.color: Theme.border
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

          RowLayout {
            id: deviceRowLayout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 8
            spacing: 10

            Rectangle {
              Layout.alignment: Qt.AlignVCenter
              implicitWidth: 32
              implicitHeight: 32
              radius: 16
              color: deviceRow.modelData.connected === true ? Qt.alpha(Theme.success, 0.14) : Qt.alpha(Theme.foreground, 0.06)
              border.width: 1
              border.color: deviceRow.modelData.connected === true ? Qt.alpha(Theme.success, 0.35) : Theme.border

              Icon {
                anchors.centerIn: parent
                name: BluetoothLogic.iconName(deviceRow.modelData.icon)
                tint: deviceRow.modelData.connected === true ? Theme.success : Theme.mutedForeground
              }
            }

            ColumnLayout {
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter
              spacing: 2

              readonly property bool editing: deviceRow.canRename && root.editingDevice === modelData.device

              function commitRename(): void {
                if (!editing) {
                  return;
                }
                const trimmed = nameInput.text.trim();
                root.editingDevice = null;
                if (trimmed !== deviceRow.rowName) {
                  console.log("noir-shell: bluetooth rename " + deviceRow.rowName + " -> " + (trimmed === "" ? "(default)" : trimmed));
                  modelData.device.name = trimmed;
                }
              }

              Text {
                visible: !parent.editing
                Layout.fillWidth: true
                color: Theme.foreground
                font.family: "Inter"
                font.pixelSize: 13
                elide: Text.ElideRight
                text: deviceRow.rowName

                MouseArea {
                  anchors.fill: parent
                  enabled: deviceRow.canRename
                  cursorShape: deviceRow.canRename ? Qt.IBeamCursor : Qt.ArrowCursor
                  onClicked: {
                    root.editingDevice = modelData.device;
                    nameInput.text = deviceRow.rowName;
                    nameInput.forceActiveFocus();
                    nameInput.selectAll();
                  }
                }
              }

              Rectangle {
                visible: parent.editing
                Layout.fillWidth: true
                implicitHeight: 24
                radius: 6
                color: Theme.elevated
                border.width: 1
                border.color: Theme.primary

                TextInput {
                  id: nameInput

                  anchors.fill: parent
                  anchors.leftMargin: 6
                  anchors.rightMargin: 6
                  verticalAlignment: TextInput.AlignVCenter
                  color: Theme.foreground
                  selectionColor: Theme.primary
                  selectedTextColor: Theme.background
                  font.family: "Inter"
                  font.pixelSize: 13
                  clip: true
                  Accessible.role: Accessible.EditableText
                  Accessible.name: qsTr("Rename %1").arg(deviceRow.rowName)
                  onAccepted: parent.parent.commitRename()
                  onActiveFocusChanged: {
                    if (!activeFocus && parent.parent.editing) {
                      parent.parent.commitRename();
                    }
                  }
                  Keys.onEscapePressed: event => {
                    root.editingDevice = null;
                    event.accepted = true;
                  }
                }
              }

              Text {
                Layout.fillWidth: true
                color: deviceRow.failure !== "" ? Theme.destructive : Theme.mutedForeground
                font.family: "Inter"
                font.pixelSize: 11
                elide: Text.ElideRight
                text: deviceRow.failure !== "" ? deviceRow.failureText : BluetoothLogic.statusText(deviceRow.modelData)
              }
            }

            PanelPill {
              id: actionButton

              visible: deviceRow.hasAction
              enabled: !deviceRow.busy
              opacity: deviceRow.busy ? 0.5 : 1
              label: deviceRow.shownAction === "disconnect" ? qsTr("Disconnect") : deviceRow.shownAction === "connect" ? qsTr("Connect") : qsTr("Pair")
              Accessible.name: (deviceRow.shownAction === "disconnect" ? qsTr("Disconnect %1") : deviceRow.shownAction === "connect" ? qsTr("Connect %1") : qsTr("Pair %1")).arg(deviceRow.rowName)
              onClicked: {
                root.clearRowFailure(deviceRow.rowName);
                if (deviceRow.shownAction === "disconnect") {
                  console.log("noir-shell: bluetooth disconnect " + deviceRow.rowName);
                  modelData.device.disconnect();
                  root.pendingOps = root.pendingOps.concat([{ device: modelData.device, name: deviceRow.rowName, kind: "disconnect", since: Date.now() }]);
                } else if (deviceRow.shownAction === "connect") {
                  console.log("noir-shell: bluetooth connect " + deviceRow.rowName);
                  modelData.device.connect();
                  root.pendingOps = root.pendingOps.concat([{ device: modelData.device, name: deviceRow.rowName, kind: "connect", since: Date.now() }]);
                } else if (deviceRow.shownAction === "pair") {
                  console.log("noir-shell: bluetooth pair " + deviceRow.rowName);
                  modelData.device.pair();
                  root.pendingOps = root.pendingOps.concat([{ device: modelData.device, name: deviceRow.rowName, kind: "pair", since: Date.now() }]);
                }
              }
            }

            PanelPill {
              id: forgetButton

              visible: deviceRow.modelData.paired === true && deviceRow.modelData.connected !== true && !deviceRow.busy
              iconName: "trash-2"
              iconTint: forgetButton.hovered ? Theme.destructive : Theme.mutedForeground
              Accessible.name: qsTr("Forget %1").arg(deviceRow.rowName)
              onClicked: {
                root.clearRowFailure(deviceRow.rowName);
                console.log("noir-shell: bluetooth forget " + deviceRow.rowName);
                modelData.device.forget();
              }
            }
          }
        }
      }
    }
  }

  ColumnLayout {
    width: root.contentWidth
    spacing: 8

    PanelStateCard {
      visible: root.isError
      iconName: "circle-alert"
      iconTint: Theme.destructive
      message: qsTr("Bluetooth service unreachable")
      actionLabel: qsTr("Retry Bluetooth service")
      accentBorder: true
      onActionTriggered: BluetoothState.retry()
    }

    PanelStateCard {
      visible: root.isLoading
      iconName: "refresh-cw"
      message: qsTr("Scanning for devices...")
    }

    PanelStateCard {
      visible: root.isEmpty
      iconName: "bluetooth"
      message: qsTr("No devices found")
      actionLabel: qsTr("Scan for devices")
      onActionTriggered: root.startScan()
    }

    PanelStateCard {
      visible: root.isDisabled
      iconName: "bluetooth"
      message: root.blocked ? qsTr("Bluetooth radio is blocked") : qsTr("Bluetooth is off")
      actionLabel: qsTr("Enable Bluetooth")
      actionEnabled: !root.blocked && root.adapter !== null
      onActionTriggered: {
        if (root.adapter) {
          root.adapter.enabled = true;
        }
      }
    }

    Rectangle {
      visible: root.radioOn && root.rows.length > 0
      Layout.fillWidth: true
      implicitHeight: nearbyRow.implicitHeight + 20
      radius: 12
      color: Theme.elevated
      border.width: 1
      border.color: Theme.border

      RowLayout {
        id: nearbyRow

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10
        spacing: 10

        Rectangle {
          Layout.alignment: Qt.AlignVCenter
          implicitWidth: 32
          implicitHeight: 32
          radius: 16
          color: Qt.alpha(Theme.foreground, 0.06)
          border.width: 1
          border.color: Theme.border

          Icon {
            anchors.centerIn: parent
            name: "radio"
            tint: Theme.mutedForeground
          }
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
            text: qsTr("Nearby devices")
          }

          Text {
            Layout.fillWidth: true
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 11
            text: qsTr("Visible while this panel is open")
          }
        }

        PanelPill {
          id: scanButton

          enabled: root.adapter !== null
          opacity: root.discovering ? 0.65 : 1
          iconName: "refresh-cw"
          label: root.discovering ? qsTr("Scanning") : qsTr("Scan")
          onClicked: {
            if (!root.adapter) {
              return;
            }
            if (root.adapter.discovering) {
              root.stopScan("user");
            } else {
              root.startScan();
            }
          }
        }
      }
    }

    Flickable {
      visible: root.radioOn && root.rows.length > 0
      Layout.fillWidth: true
      implicitHeight: Math.min(sectionsColumn.implicitHeight, 440)
      contentWidth: width
      contentHeight: sectionsColumn.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      ColumnLayout {
        id: sectionsColumn

        width: parent.width
        spacing: 8

        DeviceSection {
          title: qsTr("Connected")
          devices: root.groupedRows.connected
        }

        DeviceSection {
          title: qsTr("Paired")
          devices: root.groupedRows.paired
        }

        DeviceSection {
          title: qsTr("Available")
          devices: root.groupedRows.available
        }
      }
    }

    PanelPill {
      id: settingsButton

      visible: !root.isError
      iconName: "settings"
      label: qsTr("Bluetooth settings")
      onClicked: {
        BluetoothState.openSettings();
        root.open = false;
      }
    }
  }
}
