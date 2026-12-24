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

  function sendFrame(value) {
    if (!socket.connected) {
      return false;
    }
    var frame = CompatLogic.encodeFrame(value);
    if (frame === "") {
      return false;
    }
    socket.write(frame + "\n");
    return true;
  }

  function subscribeTopics() {
    root.sendFrame({ op: "hello", proto: CompatLogic.PROTO });
  }

  function sendReq(cmd, args, callback) {
    var id = root.nextRequestId++;
    root.pendingRequests[id] = callback || null;
    if (!root.sendFrame({ id: id, op: "req", cmd: cmd, args: args || {} })) {
      delete root.pendingRequests[id];
      if (callback) {
        callback(false, null, "E_UNREACHABLE", "noir-compat is not connected");
      }
    }
  }

  // Fire-and-forget request: callback gets (ok, data, code, message).
  // While the socket is down the request waits for the next hello.
  function req(cmd, args, callback) {
    if (root.socket.connected) {
      root.sendReq(cmd, args, callback);
      return;
    }
    if (root.offlineQueue.length < 32) {
      root.offlineQueue.push({ cmd: cmd, args: args, callback: callback });
      return;
    }
    if (callback) {
      callback(false, null, "E_UNREACHABLE", "noir-compat is not connected");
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
    var message = CompatLogic.decodeFrame(line);
    if (message === null) {
      return;
    }
    if (message.op === "hello") {
      const caps = CompatLogic.parseCapabilities(message);
      if (caps === null) {
        return;
      }
      root.capabilities = caps;
      root.sendFrame({ id: 0, op: "sub", topic: "workspaces" });
      root.sendFrame({ id: 0, op: "sub", topic: "outputs" });
      return;
    }
    if (CompatLogic.isSnapshot(message)) {
      if (message.topic === "workspaces") {
        root.lastWorkspacesLine = line;
        root.workspacesLine(line);
      } else {
        root.lastOutputsLine = line;
        root.outputsLine(line);
      }
      return;
    }
    if (message.id !== undefined && message.ok !== undefined) {
      const callback = root.pendingRequests[message.id];
      if (callback !== undefined) {
        delete root.pendingRequests[message.id];
        callback(message.ok === true, message.data !== undefined ? message.data : null,
          message.code !== undefined ? message.code : "", message.message !== undefined ? message.message : "");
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

  Component.onCompleted: {
    if (root.socketPath !== "") {
      socket.connected = true;
    }
  }
}
