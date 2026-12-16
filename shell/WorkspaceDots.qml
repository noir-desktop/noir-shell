import QtQuick
import "lib/workspaces.js" as WorkspacesLogic

// One row of workspace marks for a single output, right of the launcher
// button. Hidden until the first snapshot, after the stream ends, when
// the output has no workspaces, or when bar.workspaces is false. A hidden
// row keeps a zero area so the input mask holds no hole.
FocusScope {
  id: root

  required property string outputName
  property bool vertical: false

  readonly property var entries: WorkspacesLogic.forOutput(Workspaces.workspaces, outputName)
  readonly property int count: entries.length
  readonly property bool shown: Config.barWorkspaces && Workspaces.available && count > 0
  readonly property int activeEntryIndex: {
    for (let i = 0; i < entries.length; i++) {
      if (entries[i].active) {
        return entries[i].index;
      }
    }
    return 0;
  }
  // Position of the active dot, or of the first dot when the output has
  // no active workspace. Only that dot is a Tab stop.
  readonly property int tabStop: {
    for (let i = 0; i < entries.length; i++) {
      if (entries[i].active) {
        return i;
      }
    }
    return 0;
  }

  property int loggedCount: -1
  property int loggedActive: -1
  property int failedIndex: -1
  property int failedActive: -1

  visible: shown
  implicitWidth: shown ? grid.width : 0
  implicitHeight: shown ? grid.height : 0
  width: implicitWidth
  height: implicitHeight

  function maybeLog(): void {
    if (!Config.barWorkspaces || !Workspaces.available) {
      return;
    }
    if (failedIndex !== -1 && activeEntryIndex !== failedActive) {
      failedIndex = -1;
    }
    if (count === loggedCount && activeEntryIndex === loggedActive) {
      return;
    }
    loggedCount = count;
    loggedActive = activeEntryIndex;
    console.log("noir-shell: workspaces snapshot " + outputName + " " + count + " active=" + activeEntryIndex);
  }

  function setFailed(index: int): void {
    failedIndex = index;
    failedActive = activeEntryIndex;
    failureClearTimer.restart();
  }

  function focusedPos(): int {
    for (let i = 0; i < repeater.count; i++) {
      const dot = repeater.itemAt(i);
      if (dot !== null && dot.activeFocus) {
        return i;
      }
    }
    return -1;
  }

  function focusDot(pos: int): void {
    const dot = repeater.itemAt(pos);
    if (dot !== null) {
      dot.forceActiveFocus();
    }
  }

  Keys.onPressed: event => {
    const pos = root.focusedPos();
    if (pos === -1) {
      return;
    }
    if (!root.vertical && event.key === Qt.Key_Left && pos > 0) {
      root.focusDot(pos - 1);
      event.accepted = true;
    } else if (!root.vertical && event.key === Qt.Key_Right && pos < repeater.count - 1) {
      root.focusDot(pos + 1);
      event.accepted = true;
    } else if (root.vertical && event.key === Qt.Key_Up && pos > 0) {
      root.focusDot(pos - 1);
      event.accepted = true;
    } else if (root.vertical && event.key === Qt.Key_Down && pos < repeater.count - 1) {
      root.focusDot(pos + 1);
      event.accepted = true;
    }
  }

  Connections {
    target: Workspaces
    function onWorkspacesChanged(): void {
      root.maybeLog();
    }
  }

  Timer {
    id: failureClearTimer

    interval: 2000
    repeat: false
    onTriggered: root.failedIndex = -1
  }

  Grid {
    id: grid

    anchors.centerIn: parent
    flow: root.vertical ? Grid.TopToBottom : Grid.LeftToRight
    columns: root.vertical ? 1 : Math.max(1, root.count)
    rows: root.vertical ? Math.max(1, root.count) : 1
    spacing: 0

    Repeater {
      id: repeater

      model: root.count
      delegate: WorkspaceDot {
        required property int index

        readonly property var wsData: index < root.entries.length ? root.entries[index] : null

        ws: wsData
        outputName: root.outputName
        vertical: root.vertical
        showFailure: wsData !== null && root.failedIndex === wsData.index
        activeFocusOnTab: index === root.tabStop
        onFailed: {
          if (wsData !== null) {
            root.setFailed(wsData.index);
          }
        }
      }
    }
  }
}
