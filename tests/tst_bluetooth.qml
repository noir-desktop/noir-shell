import QtQuick
import QtTest
import "../shell/lib/bluetooth.js" as BluetoothLogic

// Unit tests for pure Bluetooth helpers (no compositor needed).
TestCase {
  name: "BluetoothLogic"

  function test_status_text_busy_first() {
    compare(BluetoothLogic.statusText({ state: "Connecting" }), "Connecting...");
    compare(BluetoothLogic.statusText({ state: "Disconnecting" }), "Disconnecting...");
    compare(BluetoothLogic.statusText({ pairing: true }), "Pairing...");
    compare(BluetoothLogic.statusText({ state: "Connecting", connected: true }), "Connecting...");
    compare(BluetoothLogic.statusText({ pairing: true, connected: true }), "Pairing...");
  }

  function test_status_text_lines() {
    compare(BluetoothLogic.statusText({ connected: true }), "Connected");
    compare(BluetoothLogic.statusText({ connected: false, paired: true }), "Paired");
    compare(BluetoothLogic.statusText({ connected: false, paired: false }), "Available");
    compare(BluetoothLogic.statusText({}), "Available");
  }

  function test_action_for() {
    compare(BluetoothLogic.actionFor({ state: "Connecting" }), "none");
    compare(BluetoothLogic.actionFor({ state: "Disconnecting" }), "none");
    compare(BluetoothLogic.actionFor({ pairing: true }), "none");
    compare(BluetoothLogic.actionFor({ connected: true }), "disconnect");
    compare(BluetoothLogic.actionFor({ connected: false, paired: true }), "connect");
    compare(BluetoothLogic.actionFor({ connected: false, paired: false }), "pair");
    compare(BluetoothLogic.actionFor({}), "pair");
  }

  function test_icon_name() {
    compare(BluetoothLogic.iconName("audio-headphones"), "headphones");
    compare(BluetoothLogic.iconName("input-keyboard"), "keyboard");
    compare(BluetoothLogic.iconName("input-mouse"), "mouse");
    compare(BluetoothLogic.iconName("phone"), "smartphone");
    compare(BluetoothLogic.iconName("camera"), "bluetooth");
    compare(BluetoothLogic.iconName(""), "bluetooth");
    compare(BluetoothLogic.iconName(undefined), "bluetooth");
    compare(BluetoothLogic.iconName(null), "bluetooth");
  }

  function test_sort_devices() {
    var devices = [
      { deviceName: "zebra", connected: false, paired: true },
      { deviceName: "Alpha", connected: true, paired: true },
      { deviceName: "mike", connected: false, paired: false },
      { deviceName: "beta", connected: true, paired: true },
      { deviceName: "", connected: true, paired: true },
      { deviceName: "Aaron", connected: false, paired: true }
    ];
    var sorted = BluetoothLogic.sortDevices(devices);
    compare(sorted.length, 6);
    compare(sorted[0].deviceName, "Alpha");
    compare(sorted[1].deviceName, "beta");
    compare(sorted[2].deviceName, "");
    compare(sorted[3].deviceName, "Aaron");
    compare(sorted[4].deviceName, "zebra");
    compare(sorted[5].deviceName, "mike");
  }

  function test_bar_state() {
    compare(BluetoothLogic.barState(null), "unavailable");
    compare(BluetoothLogic.barState(undefined), "unavailable");
    compare(BluetoothLogic.barState({ enabled: true, state: "Blocked", devices: [] }), "blocked");
    compare(BluetoothLogic.barState({ enabled: false, state: "Enabled", devices: [] }), "off");
    compare(BluetoothLogic.barState({ enabled: true, state: "Enabled", devices: [{ connected: true }] }), "connected");
    compare(BluetoothLogic.barState({ enabled: true, state: "Enabled", devices: [] }), "on");
    compare(BluetoothLogic.barState({ enabled: true, state: "Enabling", devices: [] }), "on");
    compare(BluetoothLogic.barState({ enabled: false, state: "Disabling", devices: [] }), "off");
  }

  function test_visible_devices() {
    var devices = [
      { deviceName: "a", connected: true, paired: true },
      { deviceName: "b", connected: false, paired: true },
      { deviceName: "c", connected: false, paired: false }
    ];
    var hidden = BluetoothLogic.visibleDevices(devices, false);
    compare(hidden.length, 2);
    var shown = BluetoothLogic.visibleDevices(devices, true);
    compare(shown.length, 3);
    compare(BluetoothLogic.visibleDevices("nope", false).length, 0);
  }

  function test_connected_label() {
    compare(BluetoothLogic.connectedLabel([{ deviceName: "Pods", connected: true }]), "Connected to Pods");
    compare(BluetoothLogic.connectedLabel("nope"), "");
    var two = [{ deviceName: "a", connected: true }, { deviceName: "b", connected: false }];
    compare(BluetoothLogic.connectedLabel(two), "Connected to a");
    var three = [{ deviceName: "a", connected: true }, { deviceName: "b", connected: true }];
    compare(BluetoothLogic.connectedLabel(three), "Connected to 2 devices");
  }

  function test_bar_icon_name() {
    compare(BluetoothLogic.barIconName("unavailable"), "bluetooth-off");
    compare(BluetoothLogic.barIconName("blocked"), "bluetooth-off");
    compare(BluetoothLogic.barIconName("off"), "bluetooth-off");
    compare(BluetoothLogic.barIconName("connected"), "bluetooth-connected");
    compare(BluetoothLogic.barIconName("on"), "bluetooth");
  }

  function test_group_devices() {
    var empty = BluetoothLogic.groupDevices("nope");
    compare(empty.connected.length, 0);
    compare(empty.paired.length, 0);
    compare(empty.available.length, 0);

    var devices = [
      { deviceName: "Mouse", connected: true, paired: true },
      { deviceName: "Keyboard", connected: false, paired: true },
      { deviceName: "Headphones", connected: true, paired: true },
      { deviceName: "Speaker", connected: false, paired: false }
    ];
    var grouped = BluetoothLogic.groupDevices(devices);
    compare(grouped.connected.length, 2);
    compare(grouped.connected[0].deviceName, "Mouse");
    compare(grouped.connected[1].deviceName, "Headphones");
    compare(grouped.paired.length, 1);
    compare(grouped.paired[0].deviceName, "Keyboard");
    compare(grouped.available.length, 1);
    compare(grouped.available[0].deviceName, "Speaker");
  }
}
