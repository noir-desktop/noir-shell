import QtQuick
import Quickshell
import Quickshell.Io
import "lib/settings.js" as SettingsLogic
import "ui" as Ui

// Theme and Colors settings page: one card with the theme file row. The
// theme list comes from `ls` on the shipped and user directories, because
// Quickshell has no folder model. A pick writes `config.json` through
// Config.setKey and Theme.qml applies it live.
Item {
  id: root

  property bool saveError: false
  property var shippedNames: []
  property var userNames: []
  property int pendingLoads: 0
  property int loadBatch: 0
  property bool quietRefresh: false

  width: parent.width
  implicitHeight: card.implicitHeight

  function mergedModel(): var {
    return SettingsLogic.mergeThemes(root.shippedNames, root.userNames);
  }

  function requestThemes(quiet: bool): void {
    root.loadBatch++;
    shippedProcess.batch = root.loadBatch;
    userProcess.batch = root.loadBatch;
    root.quietRefresh = quiet;
    root.pendingLoads = 2;
    shippedProcess.running = true;
    userProcess.running = true;
  }

  function finishLoad(names: var, isUser: bool, batch: int): void {
    if (batch !== root.loadBatch) {
      return;
    }
    if (isUser) {
      root.userNames = names;
    } else {
      root.shippedNames = names;
    }
    root.pendingLoads--;
    if (root.pendingLoads === 0 && !root.quietRefresh) {
      console.log("noir-shell: settings themes " + root.mergedModel().length);
    }
  }

  function pick(name: string): void {
    root.saveError = false;
    if (name === Config.theme) {
      return;
    }
    Config.setKey(["theme"], name);
  }

  Component.onCompleted: root.requestThemes(false)

  Connections {
    target: Config

    function onSaveFailed(): void {
      root.saveError = true;
    }
  }

  Connections {
    target: themeSelect

    function onOpenChanged(): void {
      if (themeSelect.open) {
        root.requestThemes(true);
      }
    }
  }

  Ui.Card {
    id: card

    width: parent.width
    title: qsTr("Theme and Colors")

    Ui.Row {
      width: parent.width
      label: qsTr("Theme file")
      description: Config.theme + ".json"
      descriptionMono: true
      errorText: root.saveError ? qsTr("Could not save the setting") : ""

      Ui.Select {
        id: themeSelect

        model: root.mergedModel()
        currentValue: Config.theme
        accessibleName: qsTr("Theme file")
        onActivated: index => root.pick(themeSelect.currentValue)
      }
    }
  }

  Process {
    id: shippedProcess

    property bool exited: false
    property int lastExitCode: -1
    property bool streamDone: false
    property int batch: 0

    function maybeFinish(): void {
      if (!exited || !streamDone) {
        return;
      }
      const names = lastExitCode === 0 ? SettingsLogic.parseThemeNames(shippedOut.text) : [];
      root.finishLoad(names, false, batch);
    }

    command: ["setsid", "ls", "-1", Quickshell.shellDir + "/themes"]
    running: false
    stdout: StdioCollector {
      id: shippedOut

      onStreamFinished: {
        shippedProcess.streamDone = true;
        shippedProcess.maybeFinish();
      }
    }
    onStarted: {
      exited = false;
      lastExitCode = -1;
      streamDone = false;
    }
    onExited: exitCode => {
      exited = true;
      lastExitCode = exitCode;
      maybeFinish();
    }
  }

  Process {
    id: userProcess

    property bool exited: false
    property int lastExitCode: -1
    property bool streamDone: false
    property int batch: 0

    function maybeFinish(): void {
      if (!exited || !streamDone) {
        return;
      }
      const names = lastExitCode === 0 ? SettingsLogic.parseThemeNames(userOut.text) : [];
      root.finishLoad(names, true, batch);
    }

    command: ["setsid", "ls", "-1", Config.configDir + "/themes"]
    running: false
    stdout: StdioCollector {
      id: userOut

      onStreamFinished: {
        userProcess.streamDone = true;
        userProcess.maybeFinish();
      }
    }
    onStarted: {
      exited = false;
      lastExitCode = -1;
      streamDone = false;
    }
    onExited: exitCode => {
      exited = true;
      lastExitCode = exitCode;
      maybeFinish();
    }
  }
}
