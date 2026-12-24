pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/compat.js" as CompatLogic

// The one `noir-compat serve` connection for the whole shell. It says
// hello on every connect, subscribes to both topics, routes pushed
// snapshots to the signals below and reconnects with a backoff when
// the socket drops. Consumers read the last line caches to resolve
// their first state without waiting for the next push.
Singleton {
  id: root

  property string socketPath: Compat.socketPath

  property bool connected: socket.connected
  property bool everConnected: false
  property var capabilities: null
  // True once the daemon answered hello on this connection.
  property bool greeted: false

  property string lastWorkspacesLine: ""
  property string lastOutputsLine: ""

  signal workspacesLine(string line)
  signal outputsLine(string line)

  property int backoffAttempt: 0
  property int nextRequestId: 1
  property var pendingRequests: ({})
  // Requests made while offline wait here and go out on the next
  // hello, so an early settings sync never fails on a cold daemon.
  property var offlineQueue: []

  function writeFrame(frame) {
    if (root.socket === undefined || !socket.connected
      || typeof frame !== "string" || frame === "") {
      return false;
    }
    socket.write(frame);
    return true;
  }

  function subscribeTopics() {
    root.writeFrame(CompatLogic.helloFrame());
  }

  function sendReq(cmd, args, callback) {
    var id = root.nextRequestId++;
    root.pendingRequests[id] = callback || null;
    if (!root.writeFrame(CompatLogic.reqFrame(id, cmd, args))) {
      delete root.pendingRequests[id];
      if (callback) {
        callback(false, null, "E_UNREACHABLE", "noir-compat is not connected");
      }
    }
  }

  // Fire-and-forget request: callback gets (ok, data, code, message).
  // While the socket is down the request waits for the next hello.
  function req(cmd, args, callback) {
    if (root.socket !== undefined && root.socket.connected) {
      root.sendReq(cmd, args, callback);
      return;
    }
    if (!CompatLogic.enqueueOffline(root.offlineQueue, { cmd: cmd, args: args, callback: callback })) {
      if (callback) {
        callback(false, null, "E_UNREACHABLE", "noir-compat is not connected");
      }
    }
  }

  function flushQueue() {
    const queued = root.offlineQueue;
    root.offlineQueue = [];
    for (let i = 0; i < queued.length; i++) {
      root.sendReq(queued[i].cmd, queued[i].args, queued[i].callback);
    }
  }

  function handleLine(line) {
    const routed = CompatLogic.routeMessage(CompatLogic.decodeFrame(line));
    if (routed.kind === "hello") {
      const caps = CompatLogic.parseCapabilities(routed.message);
      if (caps === null) {
        return;
      }
      root.capabilities = caps;
      root.greeted = true;
      root.writeFrame(CompatLogic.subFrame(0, "workspaces"));
      root.writeFrame(CompatLogic.subFrame(0, "outputs"));
      return;
    }
    if (routed.kind === "snapshot") {
      if (routed.topic === "workspaces") {
        root.lastWorkspacesLine = line;
        root.workspacesLine(line);
      } else {
        root.lastOutputsLine = line;
        root.outputsLine(line);
      }
      return;
    }
    if (routed.kind === "reply") {
      const callback = root.pendingRequests[routed.id];
      if (callback !== undefined) {
        delete root.pendingRequests[routed.id];
        callback(routed.ok, routed.data, routed.code, routed.message);
      }
    }
  }

  function onOnline() {
    root.everConnected = true;
    root.backoffAttempt = 0;
    root.subscribeTopics();
    root.flushQueue();
  }

  function onOffline() {
    root.greeted = false;
    reconnectTimer.interval = CompatLogic.backoffFor(root.backoffAttempt++);
    reconnectTimer.restart();
  }

  Socket {
    id: socket

    path: root.socketPath
    parser: SplitParser {
      onRead: line => root.handleLine(line)
    }

    onConnectedChanged: {
      if (socket.connected) {
        root.onOnline();
      } else {
        root.onOffline();
      }
    }
  }

  Timer {
    id: reconnectTimer

    interval: 500
    repeat: false
    onTriggered: {
      if (root.socketPath !== "" && !socket.connected) {
        socket.connected = true;
      }
    }
  }

  // A connect to a socket that is not there yet (the daemon is still
  // starting, for instance after a reload) fails without any signal, so
  // the backoff timer never starts. This watchdog dials again every few
  // seconds until the daemon has greeted the client.
  Timer {
    interval: 3000
    repeat: true
    running: CompatLogic.redialDue(root.greeted, root.socketPath)
    onTriggered: {
      socket.connected = false;
      socket.connected = true;
    }
  }

  Component.onCompleted: {
    if (root.socketPath !== "") {
      socket.connected = true;
    }
  }
}
