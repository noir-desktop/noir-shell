import QtQuick
import Quickshell
import Quickshell.Io

// Test-only harness for `tests/display_arrangement_smoke.sh`.
// Exposes `arrangementTest` IPC methods calling the Displays controller.
ShellRoot {
  id: root

  property var displays: null

  Component.onCompleted: {
    const modDir = Quickshell.env("NOIR_SHELL_MOD");
    const obj = Qt.createQmlObject(
      'import QtQuick; import "file://' + modDir + '" as Shell; Item { readonly property var api: Shell.Displays }',
      root,
      "displaysBridge"
    );
    if (obj && obj.api) {
      root.displays = obj.api;
      root.displays.openEditor("");
    }
  }

  IpcHandler {
    target: "arrangementTest"

    function preview(name: string, x: int, y: int): string {
      if (!root.displays || !root.displays.available || root.displays.draft.length < 2) {
        return "not-ready";
      }
      root.displays.select(name);
      root.displays.dropDraftPos(name, x, y, 0.2);
      if (!root.displays.canApply) {
        return "invalid:" + root.displays.validation.reason + ":" + root.displays.applyError;
      }
      root.displays.applyLayout();
      return "applying";
    }

    function keep(): string {
      if (!root.displays || !root.displays.confirming) {
        return "not-confirming";
      }
      root.displays.keepLayout();
      return "kept";
    }

    function revert(): string {
      if (!root.displays || !root.displays.confirming) {
        return "not-confirming";
      }
      root.displays.revertLayout();
      return "reverting";
    }

    function state(): string {
      if (!root.displays) {
        return JSON.stringify({ available: false, error: "displays-null" });
      }
      return JSON.stringify({
        available: root.displays.available,
        confirming: root.displays.confirming,
        busy: root.displays.busy,
        applyError: root.displays.applyError,
        wlrRandrAvailable: root.displays.wlrRandrAvailable,
        draft: root.displays.draft
      });
    }
  }
}
