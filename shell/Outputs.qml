pragma Singleton

import QtQuick
import Quickshell
import "lib/outputs.js" as OutputLogic
import "lib/screens.js" as Screens

Singleton {
  id: root

  property var failureRecords: ({})
  readonly property var failedNames: Object.keys(failureRecords)
  readonly property var barScreens: OutputLogic.withoutNames(
    Screens.select(Quickshell.screens, Config.barMonitor),
    failedNames
  )

  function formatName(name): string {
    return OutputLogic.isValidOutputName(name) ? name : "";
  }

  function logFailure(name, reason): void {
    const validName = formatName(name);
    if (validName === "") {
      return;
    }
    console.log("noir-shell: bar failed " + validName + " " + reason);
  }

  function reportFailure(name, reason): void {
    const validName = formatName(name);
    if (validName === "") {
      return;
    }
    root.failureRecords = OutputLogic.recordFailure(
      root.failureRecords,
      validName,
      Date.now()
    );
    logFailure(validName, reason);
  }

  function reportHealthy(name): void {
    const validName = formatName(name);
    if (validName === "") {
      return;
    }
    if (Object.prototype.hasOwnProperty.call(root.failureRecords, validName)) {
      root.failureRecords = OutputLogic.clearFailure(root.failureRecords, validName);
    }
  }

  Connections {
    target: Quickshell

    function onScreensChanged(): void {
      const names = Quickshell.screens
        .map(screen => screen && screen.name)
        .filter(name => OutputLogic.isValidOutputName(name));
      root.failureRecords = OutputLogic.pruneRecords(root.failureRecords, names);
    }
  }
}
