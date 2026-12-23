import QtQuick
import Quickshell

// Creates the desktop context menu window for one output only while a menu
// is requested for that output. Desktop keeps the last request, so the menu
// reads it when it loads.
Scope {
  id: root

  required property var screenObj
  property var outputCoordinator: null

  readonly property string outputName: screenObj ? screenObj.name : ""

  WindowGate {
    id: gate

    open: Desktop.open && Desktop.pendingOutput === root.outputName
  }

  Loader {
    active: gate.keep
    sourceComponent: DesktopMenu {
      screenObj: root.screenObj
      outputCoordinator: root.outputCoordinator
    }
  }
}
