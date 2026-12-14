pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell.Networking
import "lib/wifi.js" as WifiLogic
import "ui" as Ui

Panel {
  id: root

  panelId: "wifi"
  title: qsTr("Wi-Fi")
  contentWidth: 320

  readonly property bool radioOn: WifiState.device !== null && WifiState.enabled && WifiState.hardwareEnabled
  readonly property var rows: open && radioOn ? WifiState.networks : []
  readonly property var groups: WifiLogic.groupNetworks(rows)
  readonly property var rowsByNetwork: new Map(rows.map(row => [row.network, row]))
  readonly property bool available: WifiState.backendAvailable && WifiState.device !== null
  readonly property bool scanning: scanTimer.running
  readonly property bool isError: !WifiState.backendAvailable || (WifiState.ready && !available)
  readonly property bool isDisabled: !isError && available && !radioOn
  readonly property bool isLoading: !isError && !isDisabled && (!available || (scanning && rows.length === 0))
  readonly property bool isEmpty: !isError && radioOn && !scanning && rows.length === 0
  property var scanDevice: null
  property var pendingOps: new Map()
  property var failures: new Map()

  trailing: Ui.Toggle {
    checked: root.radioOn
    enabled: root.available && WifiState.hardwareEnabled
    Accessible.name: qsTr("Wi-Fi")
    onToggled: WifiState.setEnabled(checked)
  }

  onRowsByNetworkChanged: {
    checkOps();
    pruneFailures();
  }

  function pruneFailures(): void {
    const keep = new Map();
    for (const [network, failure] of failures) {
      const row = rowsByNetwork.get(network);
      if (row && (failure.kind === "disconnect" ? row.connected : !row.connected)) {
        keep.set(network, failure);
      }
    }
    failures = keep;
  }

  function setFailure(network: var, kind: string, reason: string): void {
    const next = new Map(failures);
    if (reason === "" || !rowsByNetwork.has(network)) {
      next.delete(network);
    } else {
      const message = kind === "disconnect" ? qsTr("Disconnection failed") : WifiLogic.failureText(reason);
      next.set(network, { kind: kind, reason: reason, message: message });
    }
    failures = next;
  }

  function completeOp(network: var, reason: string): void {
    const op = pendingOps.get(network);
    if (!op) {
      return;
    }
    const next = new Map(pendingOps);
    next.delete(network);
    pendingOps = next;
    setFailure(network, op.kind, reason);
    if (reason !== "") {
      console.log("noir-shell: wifi " + op.kind + " failed " + reason);
    }
  }

  function checkOps(): void {
    const now = Date.now();
    for (const [network, op] of pendingOps) {
      const outcome = WifiLogic.opOutcome(op, rowsByNetwork.get(network), now);
      if (outcome !== "pending") {
        completeOp(network, outcome === "failed" ? "timeout" : "");
      }
    }
  }

  function clearOps(): void {
    pendingOps = new Map();
    failures = new Map();
  }

  function failureReason(reason: int): string {
    switch (reason) {
    case ConnectionFailReason.NoSecrets: return "NoSecrets";
    case ConnectionFailReason.WifiAuthTimeout: return "WifiAuthTimeout";
    case ConnectionFailReason.WifiClientDisconnected: return "WifiClientDisconnected";
    case ConnectionFailReason.WifiClientFailed: return "WifiClientFailed";
    case ConnectionFailReason.WifiNetworkLost: return "WifiNetworkLost";
    default: return "Unknown";
    }
  }

  Timer {
    interval: 1000
    repeat: true
    running: root.open && root.pendingOps.size > 0
    onTriggered: root.checkOps()
  }

  function startScan(): void {
    if (!open || !radioOn || scanning) {
      return;
    }
    // NetworkManager drops unconnected entries when this scanner is disabled.
    // Keep the device model live while open; the timer bounds the busy state.
    scanDevice = WifiState.device;
    scanDevice.scannerEnabled = true;
    scanTimer.restart();
    console.log("noir-shell: wifi scan start");
  }

  function stopScan(reason: string): void {
    const wasScanning = scanning;
    scanTimer.stop();
    if (reason !== "timeout" && scanDevice) {
      scanDevice.scannerEnabled = false;
      scanDevice = null;
    }
    if (wasScanning || reason === "timeout") {
      console.log("noir-shell: wifi scan stop " + reason);
    }
  }

  onOpenChanged: {
    if (open) {
      startScan();
    } else {
      stopScan("closed");
      clearOps();
    }
  }

  onRadioOnChanged: {
    if (radioOn) {
      startScan();
    } else {
      stopScan("off");
      clearOps();
    }
  }

  Timer {
    id: scanTimer

    interval: 10000
    onTriggered: root.stopScan("timeout")
  }

  function activate(row: var): void {
    if (!open || !radioOn || !row || pendingOps.has(row.network) || !rowsByNetwork.has(row.network)) {
      return;
    }
    const action = WifiLogic.actionFor(row);
    if (action === "none") {
      return;
    }
    const next = new Map(pendingOps);
    next.set(row.network, { kind: action, since: Date.now() });
    pendingOps = next;
    setFailure(row.network, action, "");
    console.log("noir-shell: wifi " + action);
    if (action === "connect") {
      row.network.connect();
    } else {
      row.network.disconnect();
    }
  }

  component WifiSection: Ui.PanelSection {
    id: section

    required property var entries

    visible: entries.length > 0
    onEntriesChanged: syncRows()
    Component.onCompleted: syncRows()

    ListModel {
      id: networkModel
    }

    // Keep delegates attached to the same network when the signal order changes.
    function syncRows(): void {
      for (let i = networkModel.count - 1; i >= 0; i--) {
        if (!section.entries.some(row => row.network === networkModel.get(i).networkRef)) {
          networkModel.remove(i);
        }
      }
      for (let i = 0; i < section.entries.length; i++) {
        const network = section.entries[i].network;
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

    Repeater {
      model: networkModel

      Rectangle {
        id: networkRow

        required property var networkRef
        required property int index

        readonly property var row: root.rowsByNetwork.get(networkRef) ?? null
        readonly property var op: root.pendingOps.get(networkRef) ?? null
        readonly property var failure: root.failures.get(networkRef) ?? null
        readonly property bool disconnecting: op?.kind === "disconnect" || row?.disconnecting === true
        readonly property string action: row ? WifiLogic.actionFor(row) : "none"
        readonly property string status: {
          if (op) {
            return disconnecting ? qsTr("Disconnecting...") : qsTr("Connecting...");
          }
          if (failure?.reason === "NoSecrets") {
            return qsTr("Use Wi-Fi settings to enter a password.");
          }
          return row ? WifiLogic.statusText(row) : "";
        }

        visible: row !== null
        Layout.fillWidth: true
        implicitHeight: Math.max(48, rowContent.implicitHeight + 12)
        radius: 10
        color: Theme.surface
        border.width: 1
        border.color: Theme.border
        Accessible.role: Accessible.Grouping
        Accessible.name: row?.name ?? ""
        Accessible.description: failure ? failure.message + ". " + status : status

        Connections {
          target: networkRow.networkRef
          function onConnectionFailed(reason): void {
            root.completeOp(networkRow.networkRef, root.failureReason(reason));
          }
        }

        Component.onCompleted: {
          if (Motion.speed("panel") !== 0) {
            opacity = 0;
            appear.start();
          }
        }

        SequentialAnimation {
          id: appear

          PauseAnimation {
            duration: Motion.stagger(Math.max(0, networkRow.index), Motion.cascadeStepMs, "panel")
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
            radius: 16
            color: networkRow.row?.connected ? Qt.alpha(Theme.success, 0.14) : Qt.alpha(Theme.foreground, 0.06)
            border.width: 1
            border.color: networkRow.row?.connected ? Qt.alpha(Theme.success, 0.35) : Theme.border

            Ui.Icon {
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
              id: failureText

              Layout.fillWidth: true
              visible: text !== ""
              text: networkRow.failure?.message ?? ""
              textFormat: Text.PlainText
              wrapMode: Text.Wrap
              font.family: "Inter"
              font.pixelSize: 12
              color: Theme.destructive
              Accessible.ignored: true

              onTextChanged: {
                if (failureText.text !== "" && Motion.speed("panel") !== 0) {
                  failureFade.restart();
                } else {
                  failureText.opacity = 1;
                }
              }

              NumberAnimation {
                id: failureFade

                target: failureText
                property: "opacity"
                from: 0
                to: 1
                duration: Motion.duration(Motion.blendMs, "panel")
              }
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

          Ui.PanelPill {
            label: networkRow.row?.connected || networkRow.disconnecting ? qsTr("Disconnect") : qsTr("Connect")
            Layout.preferredHeight: 28
            enabled: !networkRow.op && networkRow.action !== "none"
            opacity: enabled ? 1 : 0.5
            Accessible.name: qsTr("%1 %2").arg(label).arg(networkRow.row?.name ?? "")
            Accessible.description: networkRow.Accessible.description
            onClicked: root.activate(networkRow.row)
            onActiveFocusChanged: {
              if (!activeFocus) {
                return;
              }
              const top = networkRow.mapToItem(networkList, 0, 0).y;
              const bottom = top + networkRow.height;
              if (top < networkScroll.contentY) {
                networkScroll.contentY = top;
              } else if (bottom > networkScroll.contentY + networkScroll.height) {
                networkScroll.contentY = bottom - networkScroll.height;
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

    Ui.PanelStateCard {
      id: wifiCard

      visible: root.isError || root.isDisabled || root.isLoading || root.isEmpty
      iconName: root.isError ? "circle-alert" : root.isLoading ? "refresh-cw" : "wifi"
      iconTint: root.isError ? Theme.destructive : Theme.mutedForeground
      spinning: root.isLoading
      accentBorder: root.isError
      actionEnabled: !root.isDisabled || WifiState.hardwareEnabled
      message: {
        if (root.isError) {
          return qsTr("Wi-Fi service unreachable");
        }
        if (root.isDisabled) {
          return WifiState.hardwareEnabled ? qsTr("Wi-Fi is off") : qsTr("Wi-Fi is turned off by a hardware switch");
        }
        if (root.isLoading) {
          return qsTr("Scanning for networks...");
        }
        return qsTr("No networks found");
      }
      actionLabel: root.isError ? qsTr("Retry Wi-Fi service") : root.isDisabled
        ? qsTr("Enable Wi-Fi") : root.isEmpty ? qsTr("Scan for networks") : ""
      onActionTriggered: {
        if (root.isError) {
          WifiState.retry();
        } else if (root.isDisabled) {
          WifiState.setEnabled(true);
        } else {
          root.startScan();
        }
      }
      onMessageChanged: {
        if (root.open && Motion.speed("panel") !== 0) {
          stateFade.restart();
        }
      }

      NumberAnimation {
        id: stateFade

        target: wifiCard
        property: "opacity"
        from: 0
        to: 1
        duration: Motion.duration(Motion.fadeMs, "panel")
      }
    }

    Rectangle {
      visible: root.radioOn && !wifiCard.visible
      Layout.fillWidth: true
      implicitHeight: Math.max(48, scanContent.implicitHeight + 12)
      radius: 12
      color: Theme.elevated

      RowLayout {
        id: scanContent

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

          Ui.Icon {
            id: scanIcon

            anchors.centerIn: parent
            name: "refresh-cw"
            tint: Theme.mutedForeground

            NumberAnimation on rotation {
              running: root.scanning && Motion.speed("panel") !== 0
              from: 0
              to: 360
              duration: Motion.duration(900, "panel")
              loops: Animation.Infinite
            }
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 2

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: qsTr("Available networks")
            font.family: "Inter"
            font.pixelSize: 13
            font.weight: Font.DemiBold
            color: Theme.foreground
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: root.scanning ? qsTr("Scanning...") : root.rows.length > 0
              ? root.rows.length === 1 ? qsTr("1 network") : qsTr("%1 networks").arg(root.rows.length)
              : qsTr("No networks")
            font.family: "Inter"
            font.pixelSize: 12
            color: Theme.mutedForeground
          }
        }

        Ui.PanelPill {
          label: qsTr("Scan again")
          Layout.preferredHeight: 28
          enabled: !root.scanning
          opacity: enabled ? 1 : 0.5
          onClicked: root.startScan()
        }
      }
    }

    Flickable {
      id: networkScroll

      visible: root.radioOn && root.rows.length > 0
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

        WifiSection {
          title: qsTr("Connected")
          entries: root.groups.connected
        }

        WifiSection {
          title: qsTr("Saved")
          entries: root.groups.saved
        }

        WifiSection {
          title: qsTr("Available")
          entries: root.groups.available
        }
      }
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: 8

      Ui.PanelPill {
        iconName: "settings"
        label: qsTr("Wi-Fi settings")
        Layout.preferredHeight: 28
        onClicked: {
          WifiState.openSettings();
          root.open = false;
        }
      }

      Ui.PanelPill {
        iconName: "shield"
        label: qsTr("VPN")
        Layout.preferredHeight: 28
        enabled: false
        opacity: 0.5
        Accessible.description: qsTr("The VPN panel is not available yet")
      }
    }
  }
}
