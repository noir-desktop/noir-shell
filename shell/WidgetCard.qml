import QtQuick
import QtQuick.Effects
import "ui" as Ui

// Shared desktop widget chrome: a solid elevated card with 16 px padding
// and the Paper drop shadow (blurred from a content-free twin of the card).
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

    Item {
      id: contentSlot

      anchors.fill: parent
      anchors.margins: 16
    }
  }
}
