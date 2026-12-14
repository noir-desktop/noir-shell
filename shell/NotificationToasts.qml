import QtQuick
import Quickshell
import Quickshell.Wayland
import "lib/placement.js" as Placement
import "lib/screens.js" as Screens

PanelWindow {
  id: root

  readonly property var targetScreens: Screens.select(Quickshell.screens, Quickshell.env("NOIR_SHELL_MONITOR"))
  readonly property string edge: Placement.barEdge(Quickshell.env("NOIR_SHELL_BAR_EDGE"))
  readonly property string direction: Placement.panelEdge(edge)

  screen: targetScreens.length > 0 ? targetScreens[0] : null
  visible: Notifications.toastIds.length > 0 && screen !== null

  anchors {
    right: true
    top: edge !== "bottom"
    bottom: edge === "bottom"
  }

  margins {
    right: edge === "right" ? Config.barHeight + 8 : 12
    top: edge === "top" ? Config.barHeight + 8 : 8
    bottom: edge === "bottom" ? Config.barHeight + 8 : 8
  }

  implicitWidth: 424
  implicitHeight: stack.implicitHeight + 24
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "noir-shell-notifications"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  mask: Region {
    Region {
      item: toastRepeater.count > 0 ? toastRepeater.itemAt(0) : null
    }
    Region {
      item: toastRepeater.count > 1 ? toastRepeater.itemAt(1) : null
    }
    Region {
      item: toastRepeater.count > 2 ? toastRepeater.itemAt(2) : null
    }
  }

  Column {
    id: stack

    anchors.right: parent.right
    anchors.rightMargin: 12
    anchors.top: root.edge === "bottom" ? undefined : parent.top
    anchors.topMargin: root.edge === "bottom" ? 0 : 12
    anchors.bottom: root.edge === "bottom" ? parent.bottom : undefined
    anchors.bottomMargin: root.edge === "bottom" ? 12 : 0
    spacing: 8

    Repeater {
      id: toastRepeater

      model: root.edge === "bottom" ? Notifications.toastIds.slice().reverse() : Notifications.toastIds

      delegate: NotificationCard {
        required property int modelData

        entry: Notifications.entryById(modelData)
        isNewest: Notifications.toastIds.length > 0 && modelData === Notifications.toastIds[0]
        startDirection: root.direction
        visible: entry !== null
      }
    }
  }
}
