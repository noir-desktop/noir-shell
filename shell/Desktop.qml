pragma Singleton

import QtQuick
import Quickshell

// Desktop context menu requests. WallpaperLayer emits menuRequested
// with its screen name and cursor position; each output's DesktopMenu
// answers only the request for its own screen.
Singleton {
  id: root

  property bool open: false

  signal menuRequested(string outputName, real x, real y)

  function request(outputName: string, x: real, y: real): void {
    if (typeof outputName !== "string" || outputName === "") {
      return;
    }
    open = true;
    menuRequested(outputName, x, y);
  }

  function close(): void {
    open = false;
  }
}
