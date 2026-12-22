pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Runs the configured launcher command. One short-lived Process per
// activation through setsid, so the launcher outlives the shell and a new
// activation never waits for the previous one.
Singleton {
  id: root

  signal succeeded
  signal failed(string program)

  function baseName(path: string): string {
    const parts = path.split("/");
    return parts[parts.length - 1];
  }

  function run(): void {
    const configured = Config.launcherCommand;
    const command = [];
    for (let i = 0; i < configured.length; i++) {
      command.push(configured[i]);
    }
    if (command.length === 0) {
      console.warn("noir-shell: launcher failed (empty command)");
      root.failed("");
      return;
    }
    const program = root.baseName(command[0]);
    const child = processComponent.createObject(root, {
      command: ["systemd-run", "--user", "--scope", "--quiet"].concat(command)
    });
    console.log("noir-shell: launcher run " + program);
    child.program = program;
    child.running = true;
  }

  Component {
    id: processComponent

    Process {
      property string program: ""
      running: false
      onExited: (exitCode) => {
        if (exitCode === 0) {
          root.succeeded();
        } else {
          console.warn("noir-shell: launcher failed " + program);
          root.failed(program);
        }
        destroy();
      }
    }
  }
}
