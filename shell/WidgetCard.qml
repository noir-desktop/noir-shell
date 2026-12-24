import QtQuick
import QtQuick.Effects
import "lib/widgetlimits.js" as WidgetLimits
import "ui" as Ui

// Shared desktop widget chrome: a solid elevated card with 16 px padding
// and the Paper drop shadow (blurred from a content-free twin of the card).
// The look comes from cardStyle ({background, opacity, scale}): solid is
// today's elevated fill with border and shadow, translucent is the same
// fill at the opacity with the border kept and no shadow, and none draws
// no fill, border or shadow while the scaled content casts a soft shadow
// so text stays readable on any wallpaper. The content is laid out at the
// unscaled size inside a clipped slot and scaled about the top-left
// corner; the chrome itself is never scaled.
Item {
  id: root

  property string title: ""
  property string iconName: ""
  property var cardStyle: WidgetLimits.STYLE_DEFAULTS
  property string cardId: ""
  default property alias content: contentSlot.data

  readonly property string bgMode: root.cardStyle && root.cardStyle.background
    ? root.cardStyle.background : "solid"
  readonly property real bgOpacity: root.cardStyle && typeof root.cardStyle.opacity === "number"
    ? root.cardStyle.opacity : 0.6
  readonly property real contentScale: root.cardStyle && typeof root.cardStyle.scale === "number"
    ? root.cardStyle.scale : 1
  readonly property bool cardShadow: root.bgMode === "solid"
  readonly property bool contentShadow: root.bgMode === "none"
  // The plate the compositor blurs behind a translucent card, or null for
  // solid and none cards; DesktopWidgets feeds it to a blur region.
  readonly property Item blurPlate: root.bgMode === "translucent" ? card : null

  Accessible.role: Accessible.Grouping
  Accessible.name: root.title

  // The shadow blurs this content-free twin of the card, so a change inside
  // the card never repeats the blur passes. The card paints over it. Only
  // the solid card casts one; translucent and none skip the passes.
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
    visible: root.cardShadow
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
    visible: root.bgMode !== "none"
    radius: Ui.Tokens.radiusCard
    color: root.bgMode === "translucent" ? Qt.alpha(Theme.elevated, root.bgOpacity) : Theme.elevated
    border.width: root.bgMode === "none" ? 0 : 1
    border.color: Theme.border
  }

  // Viewport in chrome coordinates, sibling to card so bgMode "none"
  // hides the card fill/border without hiding the content slot.
  // Anything the scale pushes past the card edge is clipped and the
  // user resolves it by enlarging.
  Item {
    id: viewPort

    anchors.fill: parent
    anchors.margins: 16
    clip: true
    layer.enabled: root.contentShadow
    layer.effect: MultiEffect {
      autoPaddingEnabled: true
      shadowEnabled: true
      shadowColor: "black"
      shadowOpacity: 0.7
      shadowBlur: 0.5
      shadowVerticalOffset: 1
    }

    Item {
      id: contentSlot

      width: viewPort.width / root.contentScale
      height: viewPort.height / root.contentScale
      scale: root.contentScale
      transformOrigin: Item.TopLeft
    }
  }
}
