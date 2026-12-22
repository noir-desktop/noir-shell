pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/vpn.js" as VpnLogic

// Shared VPN state. Lists the NetworkManager VPN profiles through nmcli
// (Quickshell.Networking exposes Wi-Fi only, so there is no native VPN
// API), merges them with the active map and exposes the connect and
// disconnect actions. The master toggle is session state: turning it off
// disconnects every active VPN profile. The settings process belongs here
// so it outlives the panel. No process starts until a panel asks for a
// refresh, and the poll timer runs only while a panel keeps it alive.
Singleton {
  id: root

  property bool vpnEnabled: true
  property string status: "loading"
  property var profiles: []
  property bool loaded: false
  property int lastCount: -1
  property bool settingsError: false
  property var pendingOps: ({})
  property var rowErrors: ({})
  property bool polling: false
  property bool refreshing: false
  property bool queued: false

  property string profilesText: ""

  function refresh(): void {
    if (root.refreshing) {
      root.queued = true;
      return;
    }
    if (!root.vpnEnabled) {
      return;
    }
    root.refreshing = true;
    root.queued = false;
    profilesProcess.command = ["nmcli", "-t", "-f", "NAME,UUID,TYPE", "connection", "show"];
    profilesProcess.running = true;
  }

  function handleProfilesOutput(exitCode: int, text: string): void {
    if (exitCode !== 0) {
      failService();
      return;
    }
    root.profilesText = text;
    activeProcess.command = ["nmcli", "-t", "-f", "UUID,TYPE,STATE", "connection", "show", "--active"];
    activeProcess.running = true;
  }

  function handleActiveOutput(exitCode: int, text: string): void {
    if (exitCode !== 0) {
      failService();
      return;
    }
    finishRefresh(VpnLogic.mergeProfiles(VpnLogic.parseProfiles(root.profilesText), VpnLogic.parseActive(text)));
  }

  function finishRefresh(merged: var): void {
    root.profiles = merged;
    root.loaded = true;
    root.status = "ready";
    root.refreshing = false;
    if (merged.length !== root.lastCount) {
      root.lastCount = merged.length;
      console.log("noir-shell: vpn profiles " + merged.length);
    }
    if (root.queued) {
      root.refresh();
    }
  }

  function failService(): void {
    if (root.status !== "failed") {
      console.log("noir-shell: vpn service unreachable");
    }
    root.loaded = true;
    root.status = "failed";
    root.refreshing = false;
    if (root.queued) {
      root.refresh();
    }
  }

  function setPolling(active: bool): void {
    root.polling = active;
    if (active) {
      root.refresh();
    }
  }

  function setEnabled(value: bool): void {
    if (value) {
      root.vpnEnabled = true;
      root.status = "loading";
      root.refresh();
      return;
    }
    root.vpnEnabled = false;
    for (let i = 0; i < root.profiles.length; i++) {
      const profile = root.profiles[i];
      if (profile.state === "connected" || profile.state === "connecting") {
        disconnect(profile.uuid);
      }
    }
  }

  function clearRowError(uuid: string): void {
    if (root.rowErrors[uuid] === undefined) {
      return;
    }
    const next = Object.assign({}, root.rowErrors);
    delete next[uuid];
    root.rowErrors = next;
  }

  function connect(uuid: string): void {
    runOp(uuid, "connect");
  }

  function disconnect(uuid: string): void {
    runOp(uuid, "disconnect");
  }

  function runOp(uuid: string, kind: string): void {
    if (!VpnLogic.isValidUuid(uuid) || root.pendingOps[uuid] !== undefined) {
      return;
    }
    const pending = Object.assign({}, root.pendingOps);
    pending[uuid] = kind;
    root.pendingOps = pending;
    clearRowError(uuid);
    console.log("noir-shell: vpn " + kind);
    const child = opRunner.createObject(root, { profileUuid: uuid, opKind: kind });
    child.command = kind === "connect"
      ? ["nmcli", "connection", "up", "uuid", uuid]
      : ["nmcli", "connection", "down", "uuid", uuid];
    child.running = true;
  }

  function handleOpOutput(exitCode: int, uuid: string, kind: string): void {
    const pending = Object.assign({}, root.pendingOps);
    delete pending[uuid];
    root.pendingOps = pending;
    if (exitCode !== 0) {
      const errors = Object.assign({}, root.rowErrors);
      errors[uuid] = kind;
      root.rowErrors = errors;
      console.log("noir-shell: vpn " + kind + " failed");
      return;
    }
    root.refresh();
  }

  function openSettings(): void {
    settingsCommand.run();
  }

  property Component opRunner: Component {
    Process {
      required property string profileUuid
      required property string opKind

      onExited: exitCode => root.handleOpOutput(exitCode, profileUuid, opKind)
    }
  }

  StdioCollector {
    id: profilesOut
  }

  Process {
    id: profilesProcess

    stdout: profilesOut
    onExited: exitCode => root.handleProfilesOutput(exitCode, profilesOut.text)
  }

  StdioCollector {
    id: activeOut
  }

  Process {
    id: activeProcess

    stdout: activeOut
    onExited: exitCode => root.handleActiveOutput(exitCode, activeOut.text)
  }

  SettingsCommand {
    id: settingsCommand

    surface: "vpn"
    commandArguments: Config.vpnSettingsCommand
    onSucceeded: {
      settingsErrorTimer.stop();
      root.settingsError = false;
    }
    onFailed: {
      root.settingsError = true;
      settingsErrorTimer.restart();
    }
  }

  Timer {
    id: settingsErrorTimer

    interval: 3000
    onTriggered: root.settingsError = false
  }

  Timer {
    id: pollTimer

    interval: 5000
    repeat: true
    running: root.polling && root.vpnEnabled
    onTriggered: root.refresh()
  }
}
