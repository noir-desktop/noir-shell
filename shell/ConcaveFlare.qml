import QtQuick

// Concave quarter-circle fillet rendered as an SDF border ring clipped to an
// r x r square (same technique as Mandara Shell's concave_flare), avoiding
// Shape/PathArc tessellation jaggies.
Item {
  id: root

  // Which corner of the r x r square the arc center sits on: "tl", "tr", "br", "bl".
  // The filled region hugs the opposite corner.
  required property string arcCenter
  property real radius: 0
  property color fillColor: "transparent"

  readonly property real ringWidth: radius > 0 ? radius * (Math.SQRT2 - 1) + 1.5 : 0
  readonly property real outerRadius: radius + ringWidth
  readonly property real centerX: (arcCenter === "tr" || arcCenter === "br") ? radius : 0
  readonly property real centerY: (arcCenter === "br" || arcCenter === "bl") ? radius : 0

  visible: radius > 0 && fillColor.a > 0
  width: radius
  height: radius
  clip: true

  Rectangle {
    x: root.centerX - root.outerRadius
    y: root.centerY - root.outerRadius
    width: root.outerRadius * 2
    height: root.outerRadius * 2
    radius: root.outerRadius
    color: "transparent"
    border.color: root.fillColor
    border.width: root.ringWidth
  }
}
