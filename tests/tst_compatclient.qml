import QtQuick
import QtTest

import "../shell/lib/compat.js" as CompatLogic

// Frame builders and the line router the CompatClient singleton uses
// to keep every protocol detail in unit-tested JavaScript.
TestCase {
  name: "CompatClient"

  function test_hello_frame_has_snapshot_and_newline() {
    const frame = CompatLogic.helloFrame();
    verify(frame.endsWith("\n"));
    const decoded = JSON.parse(frame);
    compare(decoded.op, "hello");
    compare(decoded.proto, CompatLogic.PROTO);
  }

  function test_req_frame_carries_id_cmd_args() {
    const decoded = JSON.parse(CompatLogic.reqFrame(7, "workspace-switch", { target: 3 }));
    compare(decoded.id, 7);
    compare(decoded.op, "req");
    compare(decoded.cmd, "workspace-switch");
    compare(decoded.args.target, 3);
  }

  function test_req_frame_defaults_args() {
    compare(JSON.parse(CompatLogic.reqFrame(1, "focused-window", undefined)).args, {});
  }

  function test_sub_frame_topics() {
    compare(JSON.parse(CompatLogic.subFrame(0, "workspaces")).topic, "workspaces");
    compare(JSON.parse(CompatLogic.subFrame(0, "outputs")).topic, "outputs");
  }

  function test_enqueue_offline_caps_at_32() {
    const queue = [];
    for (let i = 0; i < 32; i++) {
      verify(CompatLogic.enqueueOffline(queue, { cmd: "workspace-switch" }), "slot " + i);
    }
    compare(queue.length, 32);
    verify(!CompatLogic.enqueueOffline(queue, { cmd: "workspace-switch" }));
    compare(queue.length, 32);
  }

  function test_enqueue_offline_rejects_non_array() {
    verify(!CompatLogic.enqueueOffline(null, { cmd: "x" }));
  }

  function test_route_hello() {
    const routed = CompatLogic.routeMessage({ op: "hello", proto: 1, backend: "umbriel" });
    compare(routed.kind, "hello");
  }

  function test_route_snapshots_by_topic() {
    compare(CompatLogic.routeMessage({ topic: "workspaces" }).kind, "snapshot");
    compare(CompatLogic.routeMessage({ topic: "outputs" }).kind, "snapshot");
  }

  function test_route_tagged_daemon_lines() {
    const workspaces = CompatLogic.routeMessage(
      { topic: "workspaces", event: "workspaces", data: [{ id: "ws-1", index: 1 }] });
    compare(workspaces.kind, "snapshot");
    compare(workspaces.topic, "workspaces");
    const outputs = CompatLogic.routeMessage(
      { topic: "outputs", event: "outputs", data: [] });
    compare(outputs.kind, "snapshot");
    compare(outputs.topic, "outputs");
  }

  function test_route_reply_ok() {
    const routed = CompatLogic.routeMessage({ id: 4, ok: true, data: { a: 1 } });
    compare(routed.kind, "reply");
    compare(routed.id, 4);
    verify(routed.ok);
    compare(routed.data.a, 1);
  }

  function test_route_reply_error_carries_code() {
    const routed = CompatLogic.routeMessage({ id: 5, ok: false, code: "E_USAGE", message: "bad" });
    compare(routed.kind, "reply");
    verify(!routed.ok);
    compare(routed.code, "E_USAGE");
    compare(routed.message, "bad");
  }

  function test_route_invalid_lines() {
    compare(CompatLogic.routeMessage(null).kind, "invalid");
    compare(CompatLogic.routeMessage([1, 2]).kind, "invalid");
    compare(CompatLogic.routeMessage({ no: "keys" }).kind, "invalid");
    compare(CompatLogic.routeMessage({ topic: "unknown" }).kind, "invalid");
    compare(CompatLogic.routeMessage({ op: "hello-wrong-proto" }).kind, "invalid");
  }

  // The client dials again until the daemon has greeted it: a connect that
  // fails because the socket is not there yet raises no signal of its own.
  function test_redial_until_greeted() {
    verify(CompatLogic.redialDue(false, "/run/user/1000/noir-compat/noir-compat.sock"));
    verify(CompatLogic.redialDue(undefined, "/run/user/1000/noir-compat/noir-compat.sock"));
    verify(!CompatLogic.redialDue(true, "/run/user/1000/noir-compat/noir-compat.sock"));
    verify(!CompatLogic.redialDue(false, ""));
  }

  // A frame goes out only on a connected socket, as a non-empty string.
  function test_can_write() {
    verify(CompatLogic.canWrite(true, "{}\n"));
    verify(!CompatLogic.canWrite(false, "{}\n"));
    verify(!CompatLogic.canWrite(true, ""));
    verify(!CompatLogic.canWrite(true, null));
    verify(!CompatLogic.canWrite(undefined, "{}\n"));
  }
}
