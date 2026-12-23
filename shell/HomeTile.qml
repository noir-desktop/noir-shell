import QtQuick
import QtQuick.Controls as Controls
import "ui" as Ui

// Settings home tile: icon, title and subtitle in a card that lights up
// amber while its feature is on and stays elevated while off.
Controls.AbstractButton {
  id: tile

  property real tileWidth: 160
  property string iconName: ""
  property string title: ""
  property string subtitle: ""
  property bool on: false

  width: tile.tileWidth
  height: 96
  hoverEnabled: true
  focusPolicy: Qt.StrongFocus
  Accessible.role: Accessible.Button
  Accessible.name: title
  Accessible.description: subtitle

  HoverHandler {
    cursorShape: Qt.PointingHandCursor
  }

  background: Rectangle {
    radius: 16
    color: tile.on ? Qt.alpha(Theme.warning, 0.15) : (tile.hovered ? Qt.tint(Theme.elevated, Qt.alpha(Theme.foreground, 0.06)) : Theme.elevated)
    border.width: tile.on ? 1 : 0
    border.color: Theme.warning

    Behavior on color {
      Ui.EaseColor {
        kind: "hover"
        surface: "popover"
      }
    }

    Rectangle {
      anchors.fill: parent
      color: "transparent"
      radius: 16
      border.width: 2
      border.color: Theme.primary
      visible: tile.visualFocus
    }
  }

  contentItem: Column {
    spacing: 4

    Ui.Icon {
      width: 20
      height: 20
      name: tile.iconName
      tint: tile.on ? Theme.warning : Theme.mutedForeground
    }

    Text {
      width: parent.width
      color: Theme.foreground
      font.family: "Inter"
      font.pixelSize: 13
      font.weight: Font.DemiBold
      text: tile.title
      elide: Text.ElideRight
    }

    Text {
      width: parent.width
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      text: tile.subtitle
      elide: Text.ElideRight
    }
  }
}
