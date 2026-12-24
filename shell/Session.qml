pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/session.js" as SessionLogic

// Runs the five session commands. One persistent Process per action
// through setsid, so the lock screen outlives the menu and a missing
// program reports 127 instead of hanging the shell.
Singleton {
  id: root

  signal succeeded(string action)
  signal failed(string action, string program)

  property var processes: ({})

  function baseName(path: string): string {
    const parts = path.split("/");
    return parts[parts.length - 1];
  }

  function run(action: string): void {
    const configured = Config.sessionCommands[action] ?? [];
    const command = [];
    for (let i = 0; i < configured.length; i++) {
      command.push(configured[i]);
    }
    if (command.length === 0) {
      console.warn("noir-shell: session failed " + action + " (empty command)");
      root.failed(action, "");
      return;
    }
    console.log("noir-shell: session run " + action);
    if (action === "logout" && SessionLogic.isDefaultLogout(command)) {
      CompatClient.req("session-quit", {}, (ok) => {
        if (ok) {
          root.succeeded(action);
        } else {
          console.warn("noir-shell: session failed " + action);
          root.failed(action, command[0]);
        }
      });
      return;
    }
    let child = processes[action] ?? null;
    if (child === null) {
      child = processComponent.createObject(root, {
        actionName: action
      });
      processes[action] = child;
    }
    if (child.running) {
      return;
    }
    child.program = root.baseName(command[0]);
    child.command = ["setsid"].concat(command);
    child.running = true;
  }

  Component {
    id: processComponent

    Process {
      property string actionName: ""
      property string program: ""

      running: false
      onExited: (exitCode) => {
        if (exitCode === 0) {
          root.succeeded(actionName);
        } else {
          console.warn("noir-shell: session failed " + actionName);
          root.failed(actionName, program);
        }
      }
    }
  }
}
