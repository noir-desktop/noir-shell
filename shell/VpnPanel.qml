pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "lib/vpn.js" as VpnLogic
import "ui" as Ui

// Anchored VPN panel: opens from the Wi-Fi panel footer, lists the
// NetworkManager VPN profiles with connect and disconnect actions, and
// shows the Loading, Empty, Error and Disabled states.
Panel {
  id: root

  readonly property string vpnState: VpnLogic.panelState({
    enabled: VpnState.vpnEnabled,
    failed: VpnState.status === "failed",
    loaded: VpnState.loaded,
    count: VpnState.profiles.length
  })
  readonly property bool isError: root.vpnState === "error"
  readonly property bool isLoading: root.vpnState === "loading"
  readonly property bool isEmpty: root.vpnState === "empty"
  readonly property bool isDisabled: root.vpnState === "disabled"
  readonly property var listed: root.open && root.vpnState === "list" ? VpnState.profiles : []
  readonly property var topRows: root.listed.filter(profile => profile.state !== "ready")
  readonly property var readyRows: root.listed.filter(profile => profile.state === "ready")

  panelId: "vpn"
  title: qsTr("VPN")
  contentWidth: 352

  trailing: Ui.Toggle {
    checked: VpnState.vpnEnabled
    Accessible.name: qsTr("VPN")
    Accessible.description: checked ? qsTr("Turn the VPN off") : qsTr("Turn the VPN on")
    onToggled: VpnState.setEnabled(checked)
  }

  onOpenChanged: VpnState.setPolling(open)

  component VpnRow: Rectangle {
    id: row

    required property var modelData
    required property int index

    readonly property string uuid: modelData.uuid
    readonly property string op: VpnState.pendingOps[uuid] ?? ""
    readonly property string rowError: VpnState.rowErrors[uuid] ?? ""
    readonly property string rowHint: VpnState.rowHints[uuid] ?? ""
    readonly property string action: op !== "" ? "none" : VpnLogic.actionFor(modelData)
    readonly property bool isConnected: modelData.state === "connected"
    readonly property string failureText: rowHint === "operator" ? qsTr("Needs Tailscale operator permission")
      : rowError === "connect" ? qsTr("Could not connect")
      : rowError === "disconnect" ? qsTr("Could not disconnect") : ""
    readonly property string rowStatus: op !== ""
      ? (op === "disconnect" ? qsTr("Disconnecting...") : qsTr("Connecting..."))
      : VpnLogic.statusText(modelData)

    Layout.fillWidth: true
    implicitHeight: Math.max(48, rowContent.implicitHeight + 12)
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border
    Accessible.role: Accessible.Grouping
    Accessible.name: modelData.name
    Accessible.description: (failureText !== "" ? failureText + ". " : "") + rowStatus

    Ui.Reveal {
      anchors.fill: parent
      shown: false
      surface: "panel"
      delayIndex: Math.min(Math.max(0, row.index), 8)
      Component.onCompleted: shown = true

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
          color: row.isConnected ? Qt.alpha(Theme.success, 0.14) : Qt.alpha(Theme.foreground, 0.06)
          border.width: 1
          border.color: row.isConnected ? Qt.alpha(Theme.success, 0.35) : Theme.border

          Ui.Icon {
            anchors.centerIn: parent
            name: "shield"
            tint: row.isConnected ? Theme.success : Theme.mutedForeground
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 2

          Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            elide: Text.ElideRight
            text: row.modelData.name
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.DemiBold
            color: Theme.foreground
            Accessible.ignored: true
          }

          Text {
            Layout.fillWidth: true
            visible: text !== ""
            text: row.failureText
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.family: "Inter"
            font.pixelSize: 12
            color: Theme.destructive
            Accessible.ignored: true
          }

          Text {
            Layout.fillWidth: true
            text: row.rowStatus
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.family: "Inter"
            font.pixelSize: 12
            color: Theme.mutedForeground
            Accessible.ignored: true
          }
        }

        Ui.Button {
          label: row.isConnected || row.op === "disconnect" ? qsTr("Disconnect") : qsTr("Connect")
          Layout.preferredHeight: 28
          enabled: row.op === "" && row.action !== "none"
          opacity: enabled ? 1 : 0.5
          Accessible.name: qsTr("%1 %2").arg(label).arg(row.modelData.name)
          Accessible.description: row.Accessible.description
          onClicked: {
            if (row.action === "disconnect") {
              VpnState.disconnect(row.uuid);
            } else if (row.action === "connect") {
              VpnState.connect(row.uuid);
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
      visible: root.isLoading || root.isEmpty || root.isError || root.isDisabled
      iconName: root.isError ? "circle-alert" : root.isLoading ? "refresh-cw" : "shield"
      iconTint: root.isError ? Theme.destructive : Theme.mutedForeground
      spinning: root.isLoading
      accentBorder: root.isError
      message: {
        if (root.isError) {
          return qsTr("VPN service unreachable");
        }
        if (root.isDisabled) {
          return qsTr("VPN is off");
        }
        if (root.isLoading) {
          return qsTr("Loading VPN profiles...");
        }
        return qsTr("No VPN profiles found");
      }
      actionLabel: root.isError ? qsTr("Retry VPN service") : root.isEmpty
        ? qsTr("Refresh VPN profiles") : root.isDisabled ? qsTr("Enable VPN") : ""
      onActionTriggered: {
        if (root.isDisabled) {
          VpnState.setEnabled(true);
        } else {
          VpnState.refresh();
        }
      }
    }

    Repeater {
      model: root.topRows

      VpnRow {
      }
    }

    Text {
      visible: root.topRows.length > 0 && root.readyRows.length > 0
      Layout.fillWidth: true
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      font.weight: Font.Medium
      text: qsTr("Other profiles")
      Accessible.role: Accessible.Heading
    }

    Repeater {
      model: root.readyRows

      VpnRow {
      }
    }

    Ui.Button {
      iconName: "settings"
      label: qsTr("VPN settings")
      variant: (VpnState.settingsError) ? "selected" : "default"
      Accessible.description: VpnState.settingsError ? qsTr("VPN settings failed to open") : ""
      onClicked: {
        VpnState.openSettings();
        root.open = false;
      }
    }
  }

  Connections {
    target: VpnState

    // The panel closes on activation, so a failed settings command
    // reopens it with the error pill visible instead of failing silently.
    function onSettingsFailed(): void {
      if (!root.open) {
        root.open = true;
      }
    }
  }
}
