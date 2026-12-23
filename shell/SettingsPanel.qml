import QtQuick

// Settings panel on the shared panel frame: the shared SettingsContent
// with its grouped navigation and pages. It opens from the gear bar item,
// a bar middle click, or the tray settings entry when the presentation
// key selects the attached panel; the content selects its page on every
// open like the tab did. 920x700 outer: the content fills the panel width
// minus the panel padding.
Panel {
  id: root

  panelId: "settings"
  title: ""
  contentWidth: 896
  contentPadding: 12
  durationEntry: true
  entryMs: Motion.popoverEnterMs
  motionSurface: "popover"

  Loader {
    active: root.visible
    sourceComponent: hostComponent
    width: 896
    height: item ? item.implicitHeight : 0
  }

  Component {
    id: hostComponent

    SettingsContent {
      maxHeight: root.maxContentHeight
      onCloseRequested: SettingsPages.close()
    }
  }
}
