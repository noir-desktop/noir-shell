pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import "lib/bluetooth.js" as BluetoothLogic

// Shared Bluetooth radio state. Reads Bluetooth.defaultAdapter so the bar
// item and the panel stay in sync, and exposes the devices as plain objects
// for the logic helpers. The settings process belongs here so it outlives
// the panel.
Singleton {
  id: root

  property bool logged: false
  property int retryTick: 0

  signal settingsSucceeded
  signal settingsFailed(string program)

  readonly property var adapter: Bluetooth.defaultAdapter

  readonly property var mappedDevices: {
    const _tick = retryTick;
    const adapter = root.adapter;
    if (!adapter || !adapter.devices) {
      return [];
    }
    const values = adapter.devices.values;
    const out = [];
    for (let i = 0; i < values.length; i++) {
      const device = values[i];
      if (!device) {
        continue;
      }
      out.push({
        device: device,
        deviceName: device.name || device.deviceName || "",
        icon: device.icon || "",
        connected: device.connected,
        paired: device.paired,
        state: BluetoothDeviceState.toString(device.state),
        pairing: device.pairing
      });
    }
    return out;
  }

  readonly property string state: {
    const _tick = retryTick;
    const adapter = root.adapter;
    if (!adapter) {
      return "unavailable";
    }
    return BluetoothLogic.barState({
      enabled: adapter.enabled,
      state: BluetoothAdapterState.toString(adapter.state),
      devices: root.mappedDevices
    });
  }

  readonly property var devices: BluetoothLogic.sortDevices(root.mappedDevices)

  function deviceLabel(device: var): string {
    return BluetoothLogic.displayName(device);
  }

  function logState(): void {
    if (logged) {
      return;
    }
    logged = true;
    startupTimer.stop();
    console.log("noir-shell: bluetooth state=" + root.state);
  }

  function retry(): void {
    retryTick++;
  }

  function openSettings(): void {
    const configured = Config.bluetoothSettingsCommand;
    const command = [];
    for (let i = 0; i < configured.length; i++) {
      command.push(configured[i]);
    }
    if (command.length === 0) {
      settingsFailed("");
      return;
    }
    const parts = command[0].split("/");
    const program = parts[parts.length - 1];
    const child = settingsProcessComponent.createObject(root, {
      command: ["setsid"].concat(command),
      program: program
    });
    console.log("noir-shell: bluetooth settings " + program);
    child.running = true;
  }

  Component {
    id: settingsProcessComponent

    Process {
      property string program: ""
      running: false
      onExited: exitCode => {
        if (exitCode === 0) {
          root.settingsSucceeded();
        } else if (exitCode === 127) {
          console.warn("noir-shell: bluetooth settings failed " + program);
          root.settingsFailed(program);
        }
        destroy();
      }
    }
  }

  Connections {
    target: Bluetooth
    function onDefaultAdapterChanged(): void {
      if (Bluetooth.defaultAdapter !== null) {
        root.logState();
      }
    }
  }

  Timer {
    id: startupTimer

    interval: 2000
    running: true
    repeat: false
    onTriggered: root.logState()
  }

  Component.onCompleted: {
    if (root.adapter !== null) {
      logState();
    }
  }
}
