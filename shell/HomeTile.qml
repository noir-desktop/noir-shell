import QtQuick
import QtQuick.Controls as Controls
import "ui" as Ui

// Settings home tile: horizontal row with a 32 px circular icon slot,
// title and subtitle, plus an optional trailing chevron. Lights up
// accent-primary-soft with no border while its feature is on.
Controls.AbstractButton {
  id: tile

  property real tileWidth: 160
  property string iconName: ""
  property url iconSource: ""
  property string title: ""
  property string subtitle: ""
  property bool on: false
  property bool showChevron: false

  width: tile.tileWidth
  height: 68
  hoverEnabled: true
  focusPolicy: Qt.StrongFocus
  Accessible.role: Accessible.Button
  Accessible.name: title
  Accessible.description: subtitle

  HoverHandler {
    cursorShape: Qt.PointingHandCursor
  }

  background: Rectangle {
    radius: 12
    color: tile.on
      ? (tile.hovered ? Qt.alpha(Theme.primary, 0.20) : Qt.alpha(Theme.primary, 0.15))
      : (tile.hovered ? Qt.tint(Theme.elevated, Qt.alpha(Theme.foreground, 0.06)) : Theme.elevated)
    border.width: tile.visualFocus ? 2 : 0
    border.color: Theme.primary

    Behavior on color {
      Ui.EaseColor {
        kind: "hover"
        surface: "popover"
      }
    }
  }

  contentItem: Item {
    anchors.fill: parent
    anchors.leftMargin: 12
    anchors.rightMargin: 12

    Rectangle {
      id: iconSlot

      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      width: 32
      height: 32
      radius: 16
      color: tile.on ? Theme.primary : Theme.border

      Ui.Icon {
        visible: tile.iconSource.toString() === ""
        anchors.centerIn: parent
        width: 16
        height: 16
        name: tile.iconName
        tint: tile.on ? Theme.onPrimary : Theme.mutedForeground
      }

      ShellIcon {
        visible: tile.iconSource.toString() !== ""
        anchors.centerIn: parent
        width: 16
        height: 16
        source: tile.iconSource
        tint: tile.on ? Theme.onPrimary : Theme.mutedForeground
      }
    }

    Column {
      anchors.left: iconSlot.right
      anchors.leftMargin: 10
      anchors.right: chevron.visible ? chevron.left : parent.right
      anchors.rightMargin: chevron.visible ? 8 : 0
      anchors.verticalCenter: parent.verticalCenter
      spacing: 2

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

    Ui.Icon {
      id: chevron

      visible: tile.showChevron
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      width: 14
      height: 14
      name: "chevron-right"
      tint: Theme.faintForeground
    }
  }
}
