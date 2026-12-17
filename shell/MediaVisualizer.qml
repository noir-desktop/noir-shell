import QtQuick
import "lib/visualizer.js" as Visualizer

// Reusable spectrum bars for one placement. The 24-band Cava frame is
// shared; the bar item shows six peak-grouped bars and the Media panel
// shows all 24 bands. Heights recompute from the intensity gain without
// touching the Cava process. No pointer handlers or focus target.
Item {
  id: root

  property var spectrum: []
  property int bands: 24
  property real intensity: 100
  property color barColor: Theme.foreground

  readonly property var levels: {
    let base = root.spectrum;
    if (root.bands === 6) {
      base = Visualizer.groupPeaks(Array.isArray(base) ? base : null) || [];
    }
    if (!Array.isArray(base) || base.length !== root.bands) {
      return [];
    }
    return Visualizer.applyIntensity(base, root.intensity) || [];
  }

  Row {
    id: barsRow

    anchors.fill: parent
    spacing: root.bands === 6 ? 2 : 3

    Repeater {
      model: root.levels

      Rectangle {
        required property real modelData
        required property int index

        y: barsRow.height - height
        width: Math.max(1, (barsRow.width - barsRow.spacing * (root.levels.length - 1)) / Math.max(1, root.levels.length))
        height: Math.round(modelData * barsRow.height)
        radius: 1
        color: root.barColor
      }
    }
  }
}
