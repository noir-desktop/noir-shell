import QtQuick

// Settings panel on the shared panel frame: the settings host with its
// navigation and pages. It opens from the gear bar item, a bar middle
// click, or the tray settings entry; the host selects its page on every
// open like the tab did.
Panel {
  id: root

  panelId: "settings"
  title: ""
  contentWidth: 696
  contentPadding: 12
  durationEntry: true
  entryMs: Motion.popoverEnterMs
  motionSurface: "popover"

  Loader {
    active: root.visible
    sourceComponent: hostComponent
    width: 696
    height: item ? item.implicitHeight : 0
  }

  Component {
    id: hostComponent

    SettingsHost {
      maxHeight: root.maxContentHeight
    }
  }
}
