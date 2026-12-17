import QtQuick
import Quickshell
import Quickshell.Io
import "../shell" as Shell

// Test-only harness for `tests/display_arrangement_smoke.sh`.
// Exposes `arrangementTest` IPC methods calling the same Displays singleton
// controller methods used by DisplayEditor.qml.
ShellRoot {
  id: root

  Component.onCompleted: {
    Shell.Displays.openEditor("");
  }

  IpcHandler {
    target: "arrangementTest"

    function preview(name: string, x: int, y: int): string {
      if (!Shell.Displays.available || Shell.Displays.draft.length < 2) {
        return "not-ready";
      }
      Shell.Displays.select(name);
      Shell.Displays.dropDraftPos(name, x, y, 0.2);
      if (!Shell.Displays.canApply) {
        return "invalid:" + Shell.Displays.validation.reason + ":" + Shell.Displays.applyError;
      }
      Shell.Displays.applyLayout();
      return "applying";
    }

    function keep(): string {
      if (!Shell.Displays.confirming) {
        return "not-confirming";
      }
      Shell.Displays.keepLayout();
      return "kept";
    }

    function revert(): string {
      if (!Shell.Displays.confirming) {
        return "not-confirming";
      }
      Shell.Displays.revertLayout();
      return "reverting";
    }

    function state(): string {
      return JSON.stringify({
        available: Shell.Displays.available,
        confirming: Shell.Displays.confirming,
        busy: Shell.Displays.busy,
        applyError: Shell.Displays.applyError,
        draft: Shell.Displays.draft
      });
    }
  }
}
