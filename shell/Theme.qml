pragma Singleton

import QtQuick
import Quickshell

// Noir tokens from docs/DESIGN.md. The JSON theme loader (F5) will replace
// these constants; components must read colors from here, never hard-code them.
Singleton {
  readonly property color background: "#0B0B0C"
  readonly property color surface: "#121214"
  readonly property color border: "#222226"
  readonly property color foreground: "#F4F4F5"
  readonly property color mutedForeground: "#A1A1AA"

  readonly property int barHeight: 26
}
