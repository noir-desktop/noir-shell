import QtQuick
import QtQuick.Controls as Controls
import Qt5Compat.GraphicalEffects
import "ui" as Ui

// One bar item with the Paper states: neutral tint pill on hover and while
// pressed, amber tint while its panel is open, a 2 px focus ring and an
// optional unread dot.
Controls.AbstractButton {
  id: root

  property string iconName: ""
  property url iconSource: ""
  property color iconTint: Theme.foreground
  property color textTint: Theme.foreground
  property bool active: false
  property real progress: -1

  Behavior on iconTint {
    Ui.EaseColor {
      kind: "hover"
      surface: "bar"
    }
  }
  property bool badge: false
  property bool accent: false
  property bool error: false
  property string accessibleName: text

  signal rightClicked()

  leftPadding: 8
  rightPadding: 8
  topPadding: 0
  bottomPadding: 0
  implicitHeight: 24
  implicitWidth: implicitContentWidth + leftPadding + rightPadding
  hoverEnabled: true
  font.family: "Inter"
  font.pixelSize: 13

  Accessible.name: accessibleName
  Accessible.description: ""
  Accessible.role: Accessible.Button

  onHoveredChanged: {
    if (hovered) {
      FrameProbe.begin("bar-hover");
    }
  }

  HoverHandler {
    cursorShape: Qt.PointingHandCursor
  }

  TapHandler {
    acceptedButtons: Qt.RightButton
    onTapped: root.rightClicked()
  }

  // AbstractButton answers Space on its own; Enter needs a handler.
  Keys.onPressed: event => {
    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
      root.clicked();
      event.accepted = true;
    }
  }

  contentItem: Item {
    implicitWidth: contentRow.implicitWidth
    implicitHeight: contentRow.implicitHeight

    Row {
      id: contentRow

      anchors.centerIn: parent
      spacing: 6

      Item {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.iconName !== "" || root.iconSource != ""
        width: 16
        height: 16

        Ui.Icon {
          id: glyph

          anchors.fill: parent
          visible: root.iconName !== "" && root.iconSource == ""
          name: root.iconName
          tint: root.iconTint
        }

        Image {
          id: customGlyphSource

          anchors.fill: parent
          fillMode: Image.PreserveAspectFit
          sourceSize.width: 16
          sourceSize.height: 16
          smooth: true
          source: root.iconSource
          visible: false
        }

        Rectangle {
          id: customGlyphTint

          anchors.fill: parent
          color: root.iconTint
          visible: false
        }

        OpacityMask {
          anchors.fill: parent
          source: customGlyphTint
          maskSource: customGlyphSource
          visible: root.iconSource != "" && customGlyphSource.status === Image.Ready
        }

        Rectangle {
          visible: root.badge
          width: 6
          height: 6
          radius: 3
          color: Theme.primary
          anchors.top: parent.top
          anchors.right: parent.right
        }
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.text !== ""
        color: root.textTint
        font: root.font
        text: root.text
        verticalAlignment: Text.AlignVCenter

        Behavior on color {
          Ui.EaseColor {
            kind: "hover"
            surface: "bar"
          }
        }
      }

      Rectangle {
        visible: root.progress >= 0
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 4
        radius: 2
        color: Theme.border
        Rectangle {
          width: parent.width * Math.min(1, Math.max(0, root.progress))
          height: parent.height
          radius: parent.radius
          color: root.iconTint
        }
      }
    }
  }

  background: Rectangle {
    radius: root.height / 2
    color: (root.active || root.accent || root.hovered || root.down)
      ? Theme.border
      : "transparent"
    border.width: root.visualFocus && !root.error ? 2 : 0
    border.color: Theme.primary

    Behavior on color {
      Ui.EaseColor {
        kind: "hover"
        surface: "bar"
      }
    }
  }

  Rectangle {
    anchors.fill: parent
    radius: root.height / 2
    color: "transparent"
    border.width: root.error ? 2 : 0
    border.color: Theme.destructive
    opacity: root.error ? 1 : 0

    Behavior on opacity {
      Ui.EaseNumber {
        kind: "hover"
        surface: "bar"
      }
    }
  }
}
