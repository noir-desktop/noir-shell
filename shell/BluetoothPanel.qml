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
  readonly property bool isError: root.adapter === null
  readonly property bool isDisabled: !isError && !radioOn
  readonly property bool isLoading: !isError && !isDisabled && discovering && rows.length === 0
  readonly property bool isEmpty: !isError && !isDisabled && !discovering && rows.length === 0

  property bool scanned: false
  property var pendingOps: []
  property var failedOps: []

  panelId: "bluetooth"
  title: qsTr("Bluetooth")
  contentWidth: 320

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

  component StateCard: Rectangle {
    id: card

    property string iconName: ""
    property color iconTint: Theme.mutedForeground
    property string message: ""
    property string actionLabel: ""
    property bool actionEnabled: true
    signal actionTriggered

    Layout.fillWidth: true
    implicitHeight: stateColumn.implicitHeight + 24
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    ColumnLayout {
      id: stateColumn

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: 12
      spacing: 12

      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Icon {
          visible: card.iconName !== ""
          Layout.alignment: Qt.AlignVCenter
          name: card.iconName
          tint: card.iconTint
        }

        Text {
          Layout.fillWidth: true
          Layout.alignment: Qt.AlignVCenter
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 13
          wrapMode: Text.WordWrap
          text: card.message
        }
      }

      Controls.AbstractButton {
        id: stateButton

        visible: card.actionLabel !== ""
        enabled: card.actionEnabled
        implicitWidth: stateButtonRow.implicitWidth + 24
        implicitHeight: 32
        hoverEnabled: true
        opacity: card.actionEnabled ? 1 : 0.5
        Accessible.role: Accessible.Button
        Accessible.name: card.actionLabel
        onClicked: card.actionTriggered()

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
          id: stateButtonRow

          spacing: 6

          Text {
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 13
            text: card.actionLabel
            verticalAlignment: Text.AlignVCenter
          }
        }

        background: Rectangle {
          radius: height / 2
          color: stateButton.down ? Theme.neutral : stateButton.hovered ? Qt.lighter(Theme.elevated, 1.15) : Theme.elevated
          border.width: stateButton.visualFocus ? 2 : 1
          border.color: stateButton.visualFocus ? Theme.primary : Theme.border
        }
      }
    }
  }

  ColumnLayout {
    width: root.contentWidth
    spacing: 8

    StateCard {
      visible: root.isError
      iconName: "circle-alert"
      iconTint: Theme.destructive
      message: qsTr("Bluetooth service unreachable")
      actionLabel: qsTr("Retry Bluetooth service")
      onActionTriggered: BluetoothState.retry()
    }

    StateCard {
      visible: root.isLoading
      iconName: "refresh-cw"
      message: qsTr("Scanning for devices...")
    }

    StateCard {
      visible: root.isEmpty
      iconName: "bluetooth"
      message: qsTr("No devices found")
      actionLabel: qsTr("Scan for devices")
      onActionTriggered: root.startScan()
    }

    StateCard {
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
            root.startScan();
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
        readonly property string failure: {
          if (busy || modelData.connected === true || modelData.paired === true) {
            return "";
          }
          return rowFailure(rowName);
        }
        readonly property string failureText: failure === "pair" ? qsTr("Pairing failed") : failure === "connect" ? qsTr("Connection failed") : failure === "disconnect" ? qsTr("Disconnection failed") : ""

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
            color: deviceRow.failure !== "" ? Theme.destructive : Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            elide: Text.ElideRight
            text: deviceRow.failure !== "" ? deviceRow.failureText : BluetoothLogic.statusText(modelData)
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

    Controls.AbstractButton {
      id: settingsButton

      visible: !root.isError
      leftPadding: 12
      rightPadding: 12
      topPadding: 0
      bottomPadding: 0
      implicitWidth: implicitContentWidth + leftPadding + rightPadding
      implicitHeight: 32
      hoverEnabled: true
      Accessible.role: Accessible.Button
      Accessible.name: qsTr("Bluetooth settings")
      onClicked: {
        BluetoothState.openSettings();
        root.open = false;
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
        spacing: 8

        Icon {
          name: "settings"
          tint: Theme.foreground
        }

        Text {
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 13
          text: qsTr("Bluetooth settings")
          verticalAlignment: Text.AlignVCenter
        }
      }

      background: Rectangle {
        radius: height / 2
        color: settingsButton.down ? Theme.neutral : settingsButton.hovered ? Qt.lighter(Theme.elevated, 1.15) : Theme.elevated
        border.width: settingsButton.visualFocus ? 2 : 1
        border.color: settingsButton.visualFocus ? Theme.primary : Theme.border
      }
    }
  }
}
