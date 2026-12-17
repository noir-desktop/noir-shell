import QtQuick
import "lib/visualizer.js" as Visualizer

// Reusable spectrum for one placement. The 24-band Cava frame is
// shared; the bar item shows six peak-grouped bars and the Media panel
// shows all 24 bands. Shape picks solid bars or a thin line, both in
// the configured color. Heights recompute from the intensity gain
// without touching the Cava process. No pointer handlers or focus target.
Item {
  id: root

  property var spectrum: []
  property int bands: 24
  property real intensity: 100
  property string colorStyle: "accent"
  property string shape: "bars"

  readonly property color resolvedColor: colorStyle === "foreground" ? Theme.foreground
    : (colorStyle === "secondary" ? Theme.secondary : Theme.primary)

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
    visible: root.shape !== "line"

    Repeater {
      model: root.levels

      Rectangle {
        required property real modelData
        required property int index

        y: barsRow.height - height
        width: Math.max(1, (barsRow.width - barsRow.spacing * (root.levels.length - 1)) / Math.max(1, root.levels.length))
        height: Math.round(modelData * barsRow.height)
        radius: 1
        color: root.resolvedColor
      }
    }
  }

  Canvas {
    anchors.fill: parent
    visible: root.shape === "line"

    property var values: root.levels

    onValuesChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onVisibleChanged: {
      if (visible) {
        requestPaint();
      }
    }
    Component.onCompleted: requestPaint()

    onPaint: {
      const ctx = getContext("2d");
      ctx.clearRect(0, 0, width, height);
      const points = values;
      if (!Array.isArray(points) || points.length === 0 || width <= 0 || height <= 0) {
        return;
      }
      ctx.strokeStyle = root.resolvedColor;
      ctx.lineWidth = 2;
      ctx.lineJoin = "round";
      ctx.lineCap = "round";
      ctx.beginPath();
      for (let i = 0; i < points.length; i++) {
        const clamped = Math.max(0, Math.min(1, points[i]));
        const x = (i + 0.5) * width / points.length;
        const y = height - clamped * height;
        if (i === 0) {
          ctx.moveTo(x, y);
        } else {
          ctx.lineTo(x, y);
        }
      }
      ctx.stroke();
    }
  }
}
