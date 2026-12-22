import QtQuick
import QtTest
import "../shell/lib/vpn.js" as Vpn

TestCase {
  name: "VpnLogic"

  function test_parse_profiles_keeps_vpn_and_wireguard() {
    const text = "Home Wifi:aaaabbbb-cccc-dddd-eeee-ffffffffffff:802-11-wireless\n"
      + "Work VPN:11111111-2222-3333-4444-555555555555:vpn\n"
      + "Tunnel:66666666-7777-8888-9999-aaaaaaaaaaaa:wireguard\n";
    const profiles = Vpn.parseProfiles(text);
    compare(profiles.length, 2);
    compare(profiles[0].name, "Work VPN");
    compare(profiles[0].uuid, "11111111-2222-3333-4444-555555555555");
    compare(profiles[0].type, "vpn");
    compare(profiles[1].type, "wireguard");
  }

  function test_parse_profiles_unescapes_and_drops_bad_uuid() {
    const text = "Work\\:VPN:11111111-2222-3333-4444-555555555555:vpn\n"
      + "Back\\\\Slash:66666666-7777-8888-9999-aaaaaaaaaaaa:vpn\n"
      + "Bad:xxxx:wireguard\n"
      + "Broken line without colons\n";
    const profiles = Vpn.parseProfiles(text);
    compare(profiles.length, 2);
    compare(profiles[0].name, "Work:VPN");
    compare(profiles[1].name, "Back\\Slash");
  }

  function test_parse_profiles_empty_input() {
    compare(Vpn.parseProfiles(""), []);
    compare(Vpn.parseProfiles(null), []);
    compare(Vpn.parseProfiles(undefined), []);
    compare(Vpn.parseProfiles(42), []);
  }

  function test_parse_active_maps_vpn_uuids() {
    const text = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee:vpn:activated\n"
      + "11111111-2222-3333-4444-555555555555:802-11-wireless:activated\n"
      + "66666666-7777-8888-9999-aaaaaaaaaaaa:wireguard:activating\n";
    const active = Vpn.parseActive(text);
    compare(active["aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"], "activated");
    compare(active["66666666-7777-8888-9999-aaaaaaaaaaaa"], "activating");
    compare(active["11111111-2222-3333-4444-555555555555"], undefined);
    compare(Vpn.parseActive(""), {});
  }

  function test_merge_profiles_sorts_and_states() {
    const profiles = [
      { name: "zebra", uuid: "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee", type: "vpn" },
      { name: "Alpha", uuid: "11111111-2222-3333-4444-555555555555", type: "vpn" },
      { name: "mid", uuid: "66666666-7777-8888-9999-aaaaaaaaaaaa", type: "wireguard" }
    ];
    const merged = Vpn.mergeProfiles(profiles, {
      "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee": "activated",
      "66666666-7777-8888-9999-aaaaaaaaaaaa": "activating"
    });
    compare(merged.map(p => p.name), ["zebra", "mid", "Alpha"]);
    compare(merged.map(p => p.state), ["connected", "connecting", "ready"]);
    compare(Vpn.mergeProfiles([], {}), []);
  }

  function test_actions_and_status_text() {
    compare(Vpn.actionFor({ state: "connected" }), "disconnect");
    compare(Vpn.actionFor({ state: "connecting" }), "none");
    compare(Vpn.actionFor({ state: "ready" }), "connect");
    compare(Vpn.statusText({ state: "connected" }), "Connected");
    compare(Vpn.statusText({ state: "connecting" }), "Connecting...");
    compare(Vpn.statusText({ state: "ready" }), "Ready");
  }

  function test_panel_state_precedence() {
    compare(Vpn.panelState({ enabled: false, failed: true, loaded: false, count: 5 }), "disabled");
    compare(Vpn.panelState({ enabled: true, failed: true, loaded: false, count: 5 }), "error");
    compare(Vpn.panelState({ enabled: true, failed: false, loaded: false, count: 0 }), "loading");
    compare(Vpn.panelState({ enabled: true, failed: false, loaded: true, count: 0 }), "empty");
    compare(Vpn.panelState({ enabled: true, failed: false, loaded: true, count: 2 }), "list");
  }

  function test_parse_tailscale_running() {
    const text = '{"BackendState":"Running","Self":{"HostName":"cachyos","Online":true}}';
    const tailscale = Vpn.parseTailscaleStatus(text);
    compare(tailscale.available, true);
    compare(tailscale.connected, true);
    compare(tailscale.name, "Tailscale");
  }

  function test_parse_tailscale_stopped_and_bad_input() {
    const stopped = Vpn.parseTailscaleStatus('{"BackendState":"Stopped","Self":{"HostName":"cachyos"}}');
    compare(stopped.available, true);
    compare(stopped.connected, false);
    compare(Vpn.parseTailscaleStatus(""), {available: false, connected: false, name: "Tailscale"});
    compare(Vpn.parseTailscaleStatus("failed to connect to local tailscaled"), {available: false, connected: false, name: "Tailscale"});
    compare(Vpn.parseTailscaleStatus(null).available, false);
  }

  function test_merge_tailscale_appends_and_sorts() {
    const profiles = [{ name: "zebra", uuid: "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee", type: "vpn" }];
    const withUp = Vpn.mergeTailscale(Vpn.mergeProfiles(profiles, {}),
      {available: true, connected: true, name: "Tailscale"});
    compare(withUp.map(p => p.uuid), ["tailscale", "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"]);
    compare(withUp[0].state, "connected");
    const down = Vpn.mergeTailscale(Vpn.mergeProfiles(profiles, {}),
      {available: true, connected: false, name: "Tailscale"});
    compare(down.map(p => p.name), ["Tailscale", "zebra"]);
    compare(Vpn.mergeTailscale(profiles, {available: false}), profiles);
    compare(Vpn.isTailscaleId("tailscale"), true);
    compare(Vpn.isTailscaleId("aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"), false);
  }

  function test_tailscale_failure_hint() {
    compare(Vpn.tailscaleFailureHint("Error: changing settings via the CLI requires root or an operator"), "operator");
    compare(Vpn.tailscaleFailureHint("failed to connect: permission denied"), "operator");
    compare(Vpn.tailscaleFailureHint("Connection reset by peer"), "");
    compare(Vpn.tailscaleFailureHint(""), "");
    compare(Vpn.tailscaleFailureHint(null), "");
  }

  function test_is_valid_uuid() {
    compare(Vpn.isValidUuid("11111111-2222-3333-4444-555555555555"), true);
    compare(Vpn.isValidUuid("11111111-2222-3333-4444-55555555555"), false);
    compare(Vpn.isValidUuid("not-a-uuid"), false);
    compare(Vpn.isValidUuid(""), false);
    compare(Vpn.isValidUuid(null), false);
    compare(Vpn.isValidUuid("11111111_2222_3333_4444_555555555555"), false);
  }
}
