pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/screenshot.js" as Shot

// Owns native screenshot capture through grim and wl-copy, plus the region
// overlay and annotation editor state. Region capture opens the overlay;
// fullscreen and window captures copy straight to the clipboard. Pixels only
// reach the clipboard through a fixed `sh -c` pipeline whose script never
// changes: every path travels as a positional parameter, never interpolated
// into shell code (Quickshell Process stdin is text-only, so a pipe needs a
// shell and grim cannot write to wl-copy directly).
Singleton {
  id: root

  property bool overlayOpen: false
  property bool editorOpen: false
  property string editorPath: ""
  property var editorRect: null
  property real editorViewW: 0
  property real editorViewH: 0

  readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
  readonly property string homeDir: Quickshell.env("HOME") || ""

  function start(): void {
    console.log("noir-shell: screenshot ready");
  }

  function tmpPath(): string {
    return runtimeDir + "/noir-shot-" + Date.now() + ".png";
  }

  function expandedDirectory(): string {
    return Shot.expandDirectory(Config.screenshotDirectory, homeDir);
  }

  function setSaveToDisk(enabled: bool): void {
    Config.setKey(["screenshot", "save_to_disk"], enabled);
  }

  function setDirectory(dir: string): void {
    const clean = typeof dir === "string" ? dir.trim() : "";
    if (clean === "" || Shot.expandDirectory(clean, homeDir) === "") {
      return;
    }
    Config.setKey(["screenshot", "directory"], clean);
  }

  function setFormat(format: string): void {
    if (format !== "png" && format !== "jpg" && format !== "webp") {
      return;
    }
    Config.setKey(["screenshot", "format"], format);
  }

  function browseDirectory(): void {
    if (browseProcess.running) {
      return;
    }
    const startDir = expandedDirectory() !== "" ? expandedDirectory() : homeDir;
    browseProcess.command = startDir !== ""
      ? ["zenity", "--file-selection", "--directory", "--filename=" + startDir + "/", "--title=Select screenshot directory"]
      : ["zenity", "--file-selection", "--directory", "--title=Select screenshot directory"];
    browseProcess.running = true;
  }

  function focusedScreen(outputName: string): var {
    const screens = Quickshell.screens;
    for (let i = 0; i < screens.length; i++) {
      if (screens[i].name === outputName) {
        return screens[i];
      }
    }
    return screens.length > 0 ? screens[0] : null;
  }

  function run(command: var, callback: var): void {
    const child = processComponent.createObject(root, { command: command });
    child.done = callback || null;
    child.running = true;
  }

  function removeFile(path: string): void {
    if (path === "") {
      return;
    }
    run(["rm", "-f", path], null);
  }

  function notify(title: string, body: string): void {
    run(["notify-send", "-a", "Screenshot", title, body], null);
  }

  // Captures with grim straight to a temp file, then hands it to deliver().
  function captureToFile(args: var, callback: var): void {
    const path = tmpPath();
    run(args.concat([path]), (code) => {
      if (code !== 0) {
        console.warn("noir-shell: screenshot failed (grim)");
        removeFile(path);
        return;
      }
      callback(path);
    });
  }

  function runWlCopy(path: string, callback: var): void {
    run(["sh", "-c", "wl-copy -t image/png < \"$1\"", "noir-screenshot", path], (code) => {
      if (code !== 0) {
        console.warn("noir-shell: screenshot failed (wl-copy)");
        callback(false);
        return;
      }
      callback(true);
    });
  }

  // Copies path into the screenshot directory as a timestamped PNG, then
  // calls callback(dest). callback("") signals failure; path is removed then.
  function persistCopy(path: string, callback: var): void {
    const dir = expandedDirectory();
    if (dir === "") {
      console.warn("noir-shell: screenshot failed (bad screenshot.directory)");
      removeFile(path);
      callback("");
      return;
    }
    const format = Config.screenshotFormat;
    const dest = dir + "/" + Shot.buildFilename(Date.now(), format);
    run(["mkdir", "-p", dir], (code) => {
      if (code !== 0) {
        console.warn("noir-shell: screenshot failed (mkdir)");
        removeFile(path);
        callback("");
        return;
      }
      run(Shot.saveCommand(path, dest, format), (copyCode) => {
        if (copyCode !== 0) {
          console.warn("noir-shell: screenshot failed (save)");
          removeFile(path);
          callback("");
          return;
        }
        callback(dest);
      });
    });
  }

  // Shared tail: optionally persist to disk, then copy to the clipboard,
  // notify, log and remove the temp file. word is "copied" for captures and
  // the editor Copy action, "saved" for an explicit editor Save.
  function finishCapture(path: string, saveExplicit: bool, word: string, onDone: var): void {
    const finish = (savedDest) => {
      runWlCopy(path, (ok) => {
        removeFile(path);
        if (!ok) {
          if (onDone) {
            onDone();
          }
          return;
        }
        notify(word === "saved" ? "Screenshot saved" : "Screenshot copied",
          savedDest !== "" ? savedDest : "Image is on the clipboard");
        console.log("noir-shell: screenshot " + word);
        if (onDone) {
          onDone();
        }
      });
    };
    if (saveExplicit || Config.screenshotSaveToDisk) {
      persistCopy(path, (dest) => {
        if (dest !== "") {
          finish(dest);
        } else if (onDone) {
          onDone();
        }
      });
    } else {
      finish("");
    }
  }

  // Always copies to the clipboard; also saves to disk when configured.
  // Removes the temp file afterwards.
  function deliver(path: string, saveExplicit: bool): void {
    finishCapture(path, saveExplicit, "copied", null);
  }

  // Editor export: same pipeline as deliver(), then drops the editor state
  // and the original region file.
  function deliverExport(path: string, saveExplicit: bool): void {
    const original = editorPath;
    closeEditor();
    finishCapture(path, saveExplicit, saveExplicit ? "saved" : "copied", () => removeFile(original));
  }

  function cancelEditor(): void {
    removeFile(editorPath);
    closeEditor();
  }

  function closeEditor(): void {
    editorOpen = false;
    editorPath = "";
    editorRect = null;
    editorViewW = 0;
    editorViewH = 0;
  }

  function region(): void {
    if (editorOpen) {
      return;
    }
    overlayOpen = true;
  }

  function cancelOverlay(): void {
    overlayOpen = false;
  }

  function openEditor(path: string, rect: var, viewW: real, viewH: real): void {
    editorPath = path;
    editorRect = rect;
    editorViewW = viewW;
    editorViewH = viewH;
    overlayOpen = false;
    editorOpen = true;
  }

  function fullscreen(): void {
    if (overlayOpen || editorOpen) {
      return;
    }
    run(["umbriel", "workspaces"], (code, text) => {
      let name = "";
      if (code === 0) {
        name = Shot.parseFocusedOutput(text);
      } else {
        console.warn("noir-shell: screenshot failed (umbriel workspaces)");
      }
      const screen = focusedScreen(name);
      if (screen === null) {
        console.warn("noir-shell: screenshot failed (no screen)");
        return;
      }
      captureToFile(["grim", "-o", screen.name], (path) => deliver(path, false));
    });
  }

  function window(): void {
    if (overlayOpen || editorOpen) {
      return;
    }
    run(["umbriel", "focused-window"], (code, text) => {
      if (code !== 0) {
        console.warn("noir-shell: screenshot failed (umbriel focused-window)");
        return;
      }
      const rect = Shot.parseWindowGeometry((text || "").trim());
      if (rect === null) {
        console.warn("noir-shell: screenshot failed (no focused window)");
        return;
      }
      const geometry = rect.x + "," + rect.y + " " + rect.width + "x" + rect.height;
      captureToFile(["grim", "-g", geometry], (path) => deliver(path, false));
    });
  }

  Process {
    id: browseProcess

    stdout: StdioCollector {
      id: browseCollector
    }

    onExited: (exitCode) => {
      if (exitCode === 0) {
        const chosen = browseCollector.text.trim();
        if (chosen !== "") {
          root.setDirectory(chosen);
        }
      }
    }
  }

  Component {
    id: processComponent

    Process {
      property var done: null

      stdout: StdioCollector {
      }

      onExited: (exitCode) => {
        const callback = done;
        done = null;
        const text = stdout ? stdout.text : "";
        if (callback) {
          callback(exitCode, text);
        }
        destroy();
      }
    }
  }

  IpcHandler {
    target: "screenshot"

    function region(): void {
      root.region();
    }

    function fullscreen(): void {
      root.fullscreen();
    }

    function window(): void {
      root.window();
    }
  }
}
