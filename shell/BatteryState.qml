pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "lib/battery.js" as BatteryLogic

// Shared battery state. Reads UPower.displayDevice so the bar item and the
// panel stay in sync, and holds the power-profiles probe so it outlives the
// panel. Cycle counts come from sysfs, which Quickshell does not expose.
Singleton {
  id: root

  property bool logged: false
  property bool unavailableLogged: false
  property bool cyclesLogged: false
  property bool profilesLogDone: false
  property bool defaultApplied: false
  property string prevState: ""

  readonly property var displayDevice: UPower.displayDevice
  readonly property var detailDevice: {
    const values = UPower.devices ? UPower.devices.values : [];
    for (let i = 0; i < values.length; i++) {
      if (values[i] && values[i].isLaptopBattery) {
        return values[i];
      }
    }
    return root.displayDevice;
  }

  readonly property bool present: root.displayDevice.ready && root.displayDevice.isPresent
  readonly property string stateName: {
    switch (root.displayDevice.state) {
    case UPowerDeviceState.Charging: return "Charging";
    case UPowerDeviceState.Discharging: return "Discharging";
    case UPowerDeviceState.Empty: return "Empty";
    case UPowerDeviceState.FullyCharged: return "FullyCharged";
    case UPowerDeviceState.PendingCharge: return "PendingCharge";
    case UPowerDeviceState.PendingDischarge: return "PendingDischarge";
    default: return "Unknown";
    }
  }
  readonly property int percent: Math.round(root.displayDevice.percentage * 100)
  readonly property string state: BatteryLogic.batteryState(
    root.present, root.stateName, root.percent, Config.batteryLowWarning)
  readonly property string remaining: BatteryLogic.remainingText(
    root.state, root.displayDevice.timeToEmpty, root.displayDevice.timeToFull)
  readonly property string badge: BatteryLogic.badgeText(root.state)
  readonly property string health: BatteryLogic.healthText(
    root.detailDevice.healthSupported, root.detailDevice.healthPercentage)
  readonly property string draw: BatteryLogic.drawText(root.detailDevice.changeRate)
  readonly property string cyclePath: BatteryLogic.cyclePath(root.detailDevice.nativePath) ?? ""
  readonly property int cycles: {
    const raw = parseInt(cycleView.text().trim(), 10);
    return isFinite(raw) && raw >= 0 ? raw : -1;
  }

  readonly property string profileId: {
    switch (PowerProfiles.profile) {
    case PowerProfile.PowerSaver: return "saver";
    case PowerProfile.Performance: return "performance";
    default: return "balanced";
    }
  }
  readonly property string degradation: {
    switch (PowerProfiles.degradationReason) {
    case PerformanceDegradationReason.LapDetected: return "LapDetected";
    case PerformanceDegradationReason.HighTemperature: return "HighTemperature";
    default: return "None";
    }
  }

  property bool profilesChecked: false
  property bool profilesAvailable: false

  function logState(): void {
    if (!root.present || root.logged) {
      return;
    }
    root.logged = true;
    startupTimer.stop();
    console.log("noir-shell: battery state=" + root.state + " percent=" + root.percent);
  }

  function logUnavailable(): void {
    if (root.unavailableLogged) {
      return;
    }
    root.unavailableLogged = true;
    console.warn("noir-shell: battery unavailable");
  }

  function applyDefaultProfile(): void {
    if (!root.profilesAvailable || root.defaultApplied) {
      return;
    }
    root.defaultApplied = true;
    let id = Config.batteryDefaultProfile;
    if (id === "performance" && !PowerProfiles.hasPerformanceProfile) {
      id = "balanced";
    }
    if (id === "saver") {
      PowerProfiles.profile = PowerProfile.PowerSaver;
    } else if (id === "performance") {
      PowerProfiles.profile = PowerProfile.Performance;
    } else {
      PowerProfiles.profile = PowerProfile.Balanced;
    }
    console.log("noir-shell: power profile default " + id);
  }

  function setProfile(id: string): void {
    if (id === "saver") {
      PowerProfiles.profile = PowerProfile.PowerSaver;
    } else if (id === "performance") {
      PowerProfiles.profile = PowerProfile.Performance;
    } else {
      PowerProfiles.profile = PowerProfile.Balanced;
    }
    console.log("noir-shell: power profile " + id);
  }

  onStateChanged: {
    root.logState();
    if (BatteryLogic.enteredLow(root.prevState, root.state)) {
      console.log("noir-shell: battery low " + root.percent);
    }
    root.prevState = root.state;
  }

  // BatteryPanel closes itself when present flips to false.

  Timer {
    id: startupTimer

    interval: 3000
    running: !root.displayDevice.ready
    onTriggered: {
      if (!root.displayDevice.ready) {
        root.logUnavailable();
      }
    }
  }

  Connections {
    target: root.displayDevice
    function onReadyChanged(): void {
      if (root.displayDevice.ready) {
        if (root.present) {
          root.logState();
        } else {
          root.logUnavailable();
        }
      }
    }
  }

  FileView {
    id: cycleView

    path: root.cyclePath
    blockAllReads: true
    printErrors: false
    onLoadFailed: {
      if (!root.cyclesLogged) {
        root.cyclesLogged = true;
        console.warn("noir-shell: battery cycles unavailable");
      }
    }
  }

  Process {
    id: profilesProbe

    property bool exited: false
    command: ["setsid", "powerprofilesctl", "get"]
    running: true
    stdout: StdioCollector {
    }
    // Quickshell 0.3.2 emits runningChanged(false), without exited, on start failure.
    onRunningChanged: {
      if (!running && !exited) {
        root.profilesChecked = true;
        root.profilesAvailable = false;
        if (!root.profilesLogDone) {
          root.profilesLogDone = true;
          console.warn("noir-shell: power profiles unavailable");
        }
      }
    }
    onExited: exitCode => {
      exited = true;
      probeTimer.stop();
      root.profilesChecked = true;
      root.profilesAvailable = exitCode === 0;
      if (exitCode === 0) {
        root.applyDefaultProfile();
      } else if (!root.profilesLogDone) {
        root.profilesLogDone = true;
        console.warn("noir-shell: power profiles unavailable");
      }
    }
  }

  Timer {
    id: probeTimer

    interval: 3000
    running: true
    repeat: false
    onTriggered: {
      profilesProbe.running = false;
      root.profilesChecked = true;
      root.profilesAvailable = false;
      if (!root.profilesLogDone) {
        root.profilesLogDone = true;
        console.warn("noir-shell: power profiles unavailable");
      }
    }
  }

  Connections {
    target: Config
    function onBatteryDefaultProfileChanged(): void {
      root.defaultApplied = false;
      root.applyDefaultProfile();
    }
  }

  Component.onCompleted: {
    root.prevState = root.state;
    if (root.displayDevice.ready) {
      if (root.present) {
        root.logState();
      } else {
        root.logUnavailable();
      }
    }
  }
}
