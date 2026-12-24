pragma Singleton

import QtQuick
import Quickshell
import "lib/outputs.js" as OutputLogic
import "lib/screens.js" as Screens

Singleton {
  id: root

  property var failureRecords: ({})
  property var failedNames: []
  readonly property var barScreens: OutputLogic.withoutNames(
    Screens.barOutputs(Quickshell.screens, Config.barMonitors),
    failedNames
  )
  readonly property var frameScreens: Screens.excludingMany(
    Quickshell.screens,
    Screens.barOutputs(Quickshell.screens, Config.barMonitors)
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
    if (root.failureRecords[validName].attempts >= 3) {
      if (!root.failedNames.includes(validName)) {
        root.failedNames = root.failedNames.concat([validName]);
      }
      logFailure(validName, reason);
      console.log("noir-shell: bar gave up " + validName);
      return;
    }
    if (!root.failedNames.includes(validName)) {
      root.failedNames = root.failedNames.concat([validName]);
    }
    logFailure(validName, reason);
    retryTimer.restart();
  }

  function reportHealthy(name): void {
    const validName = formatName(name);
    if (validName === "") {
      return;
    }
    if (Object.prototype.hasOwnProperty.call(root.failureRecords, validName)) {
      root.failureRecords = OutputLogic.clearFailure(root.failureRecords, validName);
    }
    root.failedNames = root.failedNames.filter(name => name !== validName);
    if (root.failedNames.length === 0) {
      retryTimer.stop();
    }
  }

  function retryName(name, kind): void {
    const validName = formatName(name);
    if (validName === "" ||
        !Object.prototype.hasOwnProperty.call(root.failureRecords, validName)) {
      return;
    }
    const record = root.failureRecords[validName];
    if (!OutputLogic.retryDue(record, kind)) {
      return;
    }
    root.failureRecords = OutputLogic.recordRetry(
      root.failureRecords,
      validName,
      kind
    );
    root.failedNames = root.failedNames.filter(name => name !== validName);
    console.log("noir-shell: bar retry " + validName);
  }

  Timer {
    id: retryTimer

    interval: 5000
    repeat: false
    running: false

    onTriggered: {
      const names = Quickshell.screens
        .map(screen => screen && screen.name)
        .filter(name => OutputLogic.isValidOutputName(name));
      root.failureRecords = OutputLogic.pruneRecords(root.failureRecords, names);
      root.failedNames = root.failedNames.filter(name => names.includes(name));
      for (const name of root.failedNames.slice()) {
        if (Object.prototype.hasOwnProperty.call(root.failureRecords, name)) {
          root.retryName(name, "timer");
        }
      }
    }
  }

  Connections {
    target: Quickshell

    function onScreensChanged(): void {
      const names = Quickshell.screens
        .map(screen => screen && screen.name)
        .filter(name => OutputLogic.isValidOutputName(name));
      root.failureRecords = OutputLogic.pruneRecords(root.failureRecords, names);
      root.failedNames = root.failedNames.filter(name => names.includes(name));
      for (const name of names) {
        if (root.failedNames.includes(name) &&
            Object.prototype.hasOwnProperty.call(root.failureRecords, name)) {
          root.retryName(name, "change");
        }
      }
      if (root.failedNames.length === 0) {
        retryTimer.stop();
      }
    }
  }
}
