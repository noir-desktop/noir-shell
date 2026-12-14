import QtQuick
import QtTest
import "../shell/lib/wifi.js" as Wifi

TestCase {
  name: "WifiLogic"

  function test_signal_boundaries() {
    compare(Wifi.signalLabel(undefined), "Weak");
    compare(Wifi.signalLabel(0.329), "Weak");
    compare(Wifi.signalLabel(0.33), "Fair");
    compare(Wifi.signalLabel(0.659), "Fair");
    compare(Wifi.signalLabel(0.66), "Strong");
  }

  function test_network_status_and_actions() {
    const connected = { connected: true, strength: 0.9, secured: true };
    const open = { strength: 0.1, secured: false };
    compare(Wifi.statusText({ connecting: true, connected: true }), "Connecting...");
    compare(Wifi.statusText({ disconnecting: true, connected: true }), "Disconnecting...");
    compare(Wifi.statusText(connected), "Connected · Strong");
    compare(Wifi.statusText({ strength: 0.5, secured: true }), "Fair");
    compare(Wifi.statusText(open), "Weak · Open");
    compare(Wifi.actionFor(connected), "disconnect");
    compare(Wifi.actionFor(open), "connect");
    compare(Wifi.actionFor({ connecting: true }), "none");
    compare(Wifi.actionFor({ disconnecting: true }), "none");
    compare(Wifi.rowIconName(connected), "lock");
    compare(Wifi.rowIconName(open), "wifi");
  }

  function test_sort_hides_hidden_and_preserves_input() {
    const networks = [{name: "zebra", strength: 0.7}, {name: "alpha", strength: 0.7},
      {name: "Connected", strength: 0.1, connected: true}, {name: "third", strength: 0.5},
      {name: "", strength: 1}, {strength: 1}];
    compare(Wifi.sortNetworks(networks).map(n => n.name), ["Connected", "alpha", "zebra", "third"]);
    compare(networks[0].name, "zebra");
    compare(Wifi.connectedLabel(networks), "Connected · Connected");
    compare(Wifi.connectedLabel([]), "Not connected");
  }

  function test_network_sections_keep_signal_order() {
    const sorted = Wifi.sortNetworks([
      { name: "Open", strength: 0.9, connected: false, known: false },
      { name: "Saved weak", strength: 0.2, connected: false, known: true },
      { name: "Current", strength: 0.1, connected: true, known: true },
      { name: "Saved strong", strength: 0.8, connected: false, known: true },
      { name: "Unknown profile", strength: 0.4 }
    ]);
    const groups = Wifi.groupNetworks(sorted);
    compare(groups.connected.map(row => row.name), ["Current"]);
    compare(groups.saved.map(row => row.name), ["Saved strong", "Saved weak"]);
    compare(groups.available.map(row => row.name), ["Open", "Unknown profile"]);
    compare(Wifi.groupNetworks([]), {connected: [], saved: [], available: []});
  }

  function test_bar_states_and_icons() {
    const info = { ready: false, hasDevice: false, enabled: false, hardwareEnabled: false, connected: false };
    compare(Wifi.barState(info), "unavailable");
    info.ready = true;
    compare(Wifi.barState(info), "unavailable");
    info.hasDevice = true;
    compare(Wifi.barState(info), "blocked");
    info.hardwareEnabled = true;
    compare(Wifi.barState(info), "off");
    info.enabled = true;
    compare(Wifi.barState(info), "on");
    info.connected = true;
    compare(Wifi.barState(info), "connected");
    for (const state of ["unavailable", "blocked", "off"]) {
      compare(Wifi.barIconName(state, 1), "wifi-off");
    }
    compare(Wifi.barIconName("on", 1), "wifi-zero");
    compare(Wifi.barIconName("connected"), "wifi");
    compare(Wifi.barIconName("connected", 0.66), "wifi");
    compare(Wifi.barIconName("connected", 0.35), "wifi-high");
    compare(Wifi.barIconName("connected", 0.15), "wifi-low");
  }

  function test_operation_deadlines_and_success() {
    const connect = { kind: "connect", since: 1000 };
    const disconnect = { kind: "disconnect", since: 1000 };
    compare(Wifi.opOutcome(connect, { connected: false }, 20999), "pending");
    compare(Wifi.opOutcome(connect, { connected: false }, 21000), "failed");
    compare(Wifi.opOutcome(connect, { connected: true }, 21000), "done");
    compare(Wifi.opOutcome(connect, null, 21000), "failed");
    compare(Wifi.opOutcome(disconnect, { connected: true }, 15999), "pending");
    compare(Wifi.opOutcome(disconnect, { connected: true }, 16000), "failed");
    compare(Wifi.opOutcome(disconnect, { connected: false, disconnecting: true }, 15000), "pending");
    compare(Wifi.opOutcome(disconnect, { connected: false, disconnecting: false }, 16000), "done");
  }

  function test_failure_text() {
    compare(Wifi.failureText("NoSecrets"), "Password needed");
    compare(Wifi.failureText("WifiAuthTimeout"), "Connection timed out");
    compare(Wifi.failureText("timeout"), "Connection failed");
    compare(Wifi.failureText("WifiNetworkLost"), "Connection failed");
  }
}
