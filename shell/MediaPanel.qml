import QtQuick

// Media panel on the shared panel frame: the Media tab content. It opens
// from the media bar item; the content loads on every open like the tab.
Panel {
  id: root

  panelId: "media"
  title: ""
  contentWidth: 696
  contentPadding: 12
  durationEntry: true
  entryMs: Motion.popoverEnterMs
  motionSurface: "popover"

  onOpenChanged: {
    if (!open) {
      Media.untrack();
    }
  }

  Loader {
    active: root.visible
    sourceComponent: mediaTabComponent
    width: 696
    height: item ? item.implicitHeight : 344
  }

  Component {
    id: mediaTabComponent

    MediaTab {
      panelOpen: root.open
      panelToken: root
    }
  }
}
