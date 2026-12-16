import QtQuick

// Weather panel on the shared panel frame: the Weather tab content. It
// opens from the weather bar item; the content loads on every open like
// the tab and the reveal replays each time.
Panel {
  id: root

  panelId: "weather"
  title: ""
  contentWidth: 696
  contentPadding: 12
  durationEntry: true
  entryMs: Motion.popoverEnterMs
  motionSurface: "popover"

  onOpenChanged: {
    Weather.setPanelOpen(open);
  }

  Loader {
    active: root.visible
    sourceComponent: weatherTabComponent
    implicitWidth: 696
    implicitHeight: item ? item.implicitHeight : 0
  }

  Component {
    id: weatherTabComponent

    WeatherTab {
    }
  }
}
