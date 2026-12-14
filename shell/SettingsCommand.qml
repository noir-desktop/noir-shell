import QtQuick
import Quickshell.Io

QtObject {
  id: root

  required property string surface
  required property list<string> commandArguments
  property bool failOnAnyError: false

  signal succeeded()
  signal failed(string program)

  function run(): void {
    if (commandArguments.length === 0) {
      failed("");
      return;
    }
    const executable = commandArguments[0];
    const baseName = executable.slice(executable.lastIndexOf("/") + 1);
    const program = baseName.replace(/[\x00-\x1f\x7f]/g, "?");
    const child = runner.createObject(root, {
      command: ["setsid", ...commandArguments],
      program: program
    });
    console.log("noir-shell: " + surface + " settings " + program);
    child.running = true;
  }

  property Component runner: Component {
    Process {
      required property string program
      property bool didStart: false

      onStarted: didStart = true
      onRunningChanged: {
        if (!running && !didStart) {
          destroy();
        }
      }
      onExited: exitCode => {
        if (exitCode === 0) {
          root.succeeded();
        } else if (exitCode === 127 || root.failOnAnyError) {
          console.warn("noir-shell: " + root.surface + " settings failed " + program);
          root.failed(program);
        }
        destroy();
      }
    }
  }
}
