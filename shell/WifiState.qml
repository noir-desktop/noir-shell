pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking
import "lib/wifi.js" as WifiLogic

Singleton {
  id: root

  property bool ready: false
  property int retryTick: 0
  property bool settingsError: false

  readonly property bool backendAvailable: Networking.backend !== NetworkBackendType.None
  readonly property var device: {
    const tick = retryTick;
    return Networking.devices.values.find(candidate => candidate?.type === DeviceType.Wifi) ?? null;
  }
  readonly property bool enabled: Networking.wifiEnabled
  readonly property bool hardwareEnabled: Networking.wifiHardwareEnabled
  readonly property var mappedNetworks: {
    const values = device?.networks.values ?? [];
    return values.filter(network => network !== null).map(network => ({
      network: network,
      name: network.name,
      strength: network.signalStrength,
      secured: network.security !== WifiSecurityType.Open,
      connected: network.connected,
      known: network.known,
      connecting: network.state === ConnectionState.Connecting,
      disconnecting: network.state === ConnectionState.Disconnecting
    }));
  }
  readonly property var networks: WifiLogic.sortNetworks(mappedNetworks)
  readonly property var connectedNetwork: mappedNetworks.find(network => network.connected) ?? null
  readonly property var strength: connectedNetwork?.strength
  readonly property string state: WifiLogic.barState({
    ready: ready,
    hasDevice: device !== null && backendAvailable,
    enabled: enabled,
    hardwareEnabled: hardwareEnabled,
    connected: connectedNetwork !== null || device?.connected === true
  })

  function setEnabled(value: bool): void {
    if (device && backendAvailable && hardwareEnabled) {
      Networking.wifiEnabled = value;
    }
  }

  function retry(): void {
    retryTick++;
  }

  function openSettings(): void {
    settingsCommand.run();
  }

  SettingsCommand {
    id: settingsCommand

    surface: "wifi"
    commandArguments: Config.wifiSettingsCommand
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

  function finishStartup(): void {
    if (ready) {
      return;
    }
    startupTimer.stop();
    ready = true;
    console.log("noir-shell: wifi state=" + state);
  }

  onDeviceChanged: {
    if (device) {
      finishStartup();
    }
  }

  Component.onCompleted: {
    if (device) {
      finishStartup();
    }
  }

  Timer {
    id: startupTimer

    interval: 3000
    running: !root.ready
    onTriggered: root.finishStartup()
  }
}
