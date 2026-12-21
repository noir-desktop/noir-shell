import QtQuick
import QtQuick.Effects
import "ui" as Ui

// Shared desktop widget chrome: a solid elevated card with a title row
// and the Paper drop shadow (blurred from a content-free twin of the card). Sizes come from the card; padding is 16 px
// and the title row carries the decorative icon at the right.
Item {
  id: root

  property string title: ""
  property string iconName: ""
  default property alias content: contentSlot.data

  Accessible.role: Accessible.Grouping
  Accessible.name: root.title

  // The shadow blurs this content-free twin of the card, so a change inside
  // the card never repeats the blur passes. The card paints over it.
  Rectangle {
    id: shadowSource

    anchors.fill: card
    visible: false
    radius: card.radius
    color: card.color
    border.width: card.border.width
    border.color: card.border.color
  }

  MultiEffect {
    anchors.fill: card
    source: shadowSource
    autoPaddingEnabled: true
    shadowEnabled: true
    shadowColor: "black"
    shadowOpacity: 0.4
    shadowBlur: 0.75
    shadowVerticalOffset: 8
  }

  Rectangle {
    id: card

    anchors.fill: parent
    radius: Ui.Tokens.radiusCard
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    Column {
      anchors.fill: parent
      anchors.leftMargin: 16
      anchors.rightMargin: 16
      anchors.topMargin: 16
      anchors.bottomMargin: 16
      spacing: 8

      Row {
        width: parent.width
        height: 20
        spacing: 8

        Text {
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width - deco.width - parent.spacing
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 16
          font.weight: Font.DemiBold
          text: root.title
          elide: Text.ElideRight
          Accessible.role: Accessible.StaticText
          Accessible.name: root.title
        }

        Ui.Icon {
          id: deco

          anchors.verticalCenter: parent.verticalCenter
          width: 18
          height: 18
          name: root.iconName
          tint: Theme.mutedForeground
        }
      }

      Item {
        id: contentSlot

        width: parent.width
        height: childrenRect.height
      }
    }
  }
}
