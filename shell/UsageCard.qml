import QtQuick
import QtQuick.Layouts

// One usage window card: title, percent, progress track with a pace marker
// and the caption. Every text comes from lib/usage.js through properties.
Rectangle {
  id: root

  property string cardTitle: ""
  property real percent: 0
  property string status: "ok"
  property real elapsed: -1
  property string caption: ""
  property bool showMarker: true
  property bool captionMono: false
  property int order: 0

  readonly property color statusColor: root.status === "critical"
    ? Theme.destructive
    : root.status === "ahead" ? Theme.warning : Theme.primary
  readonly property real clamped: Math.min(100, Math.max(0, root.percent))
  property real fillFrac: 1

  function play(): void {
    if (Motion.speed("panel") === 0) {
      fillFrac = 1;
      opacity = 1;
      return;
    }
    fillFrac = 0;
    opacity = 0;
    growAnim.restart();
  }

  Layout.fillWidth: true
  implicitHeight: cardColumn.implicitHeight + 28
  radius: 12
  color: Theme.elevated
  border.width: 1
  border.color: Theme.border

  Accessible.role: Accessible.StaticText

  SequentialAnimation {
    id: growAnim

    PauseAnimation {
      duration: Motion.stagger(root.order, Motion.cascadeStepMs, "panel")
    }
    ParallelAnimation {
      NumberAnimation {
        target: root
        property: "fillFrac"
        from: 0
        to: 1
        duration: Motion.duration(Motion.blendMs, "panel")
      }

      NumberAnimation {
        target: root
        property: "opacity"
        from: 0
        to: 1
        duration: Motion.duration(Motion.blendMs, "panel")
      }
    }
  }

  ColumnLayout {
    id: cardColumn

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.leftMargin: 16
    anchors.rightMargin: 16
    anchors.topMargin: 14
    anchors.bottomMargin: 14
    spacing: 8

    RowLayout {
      Layout.fillWidth: true
      spacing: 8

      Text {
        Layout.fillWidth: true
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 13
        font.weight: Font.Medium
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.cardTitle
      }

      Text {
        id: percentText

        color: root.statusColor
        font.family: "JetBrains Mono"
        font.pixelSize: 14
        font.weight: Font.DemiBold
        text: Math.round(root.percent) + "%"
        onTextChanged: {
          if (Motion.speed("panel") !== 0) {
            percentFade.restart();
          } else {
            percentText.opacity = 1;
          }
        }

        NumberAnimation {
          id: percentFade

          target: percentText
          property: "opacity"
          from: 0.3
          to: 1
          duration: Motion.duration(Motion.blendMs, "panel")
        }
      }
    }

    Rectangle {
      Layout.fillWidth: true
      implicitHeight: 6
      radius: 3
      color: Theme.border

      Rectangle {
        width: root.fillFrac * root.clamped / 100 * parent.width
        height: 6
        radius: 3
        color: root.statusColor

        Behavior on width {
          enabled: Motion.speed("panel") !== 0
          NumberAnimation {
            duration: Motion.duration(Motion.blendMs, "panel")
          }
        }
      }
    }

    Rectangle {
      visible: root.showMarker && root.elapsed >= 0
      Layout.fillWidth: true
      implicitHeight: 3
      radius: 1.5
      color: "transparent"

      Rectangle {
        width: root.fillFrac * Math.min(100, Math.max(0, root.elapsed)) / 100 * parent.width
        height: 3
        radius: 1.5
        color: Qt.alpha(Theme.mutedForeground, 0.6)

        Behavior on width {
          enabled: Motion.speed("panel") !== 0
          NumberAnimation {
            duration: Motion.duration(Motion.blendMs, "panel")
          }
        }
      }
    }

    Text {
      visible: root.caption !== ""
      Layout.fillWidth: true
      color: Theme.mutedForeground
      font.family: root.captionMono ? "JetBrains Mono" : "Inter"
      font.pixelSize: 12
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: root.caption
    }
  }
}
