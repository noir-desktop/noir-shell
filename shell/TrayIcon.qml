import QtQuick
import QtQuick.Controls as Controls
import "ui" as Ui

// One 28 x 28 tray slot: an app icon (Image for provider-resolved sources,
// Lucide fallback otherwise), an 8 px attention dot and a focus ring.
Controls.AbstractButton {
  id: root

  property string iconSource: ""
  property string fallbackIcon: "app-window"
  property bool attention: false
  property bool open: false
  property int focusRingWidth: 2
  property string accessibleName: text

  signal secondaryClicked()
  signal menuRequested()
  signal menuKeyPressed()

  implicitWidth: 28
  implicitHeight: 28
  hoverEnabled: true
  focusPolicy: Qt.StrongFocus

  Accessible.name: root.accessibleName
  Accessible.role: Accessible.Button

  Keys.onPressed: event => {
    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
      root.clicked();
      event.accepted = true;
    } else if (event.key === Qt.Key_Menu
      || ((event.modifiers & Qt.ShiftModifier) && event.key === Qt.Key_F10)) {
      root.menuKeyPressed();
      event.accepted = true;
    }
  }

  contentItem: Item {
    Image {
      id: appImage

      anchors.centerIn: parent
      width: 18
      height: 18
      fillMode: Image.PreserveAspectFit
      source: root.iconSource
    }

    Ui.Icon {
      anchors.centerIn: parent
      width: 18
      height: 18
      name: root.fallbackIcon
      tint: Theme.foreground
      visible: appImage.status !== Image.Ready
    }

    Rectangle {
      visible: root.attention
      width: 8
      height: 8
      radius: 4
      color: Theme.primary
      anchors.top: parent.top
      anchors.right: parent.right
    }
  }

  background: Rectangle {
    radius: 6
    color: root.down
      ? Theme.border
      : (root.open || root.hovered)
        ? Theme.elevated
        : "transparent"
    border.width: root.visualFocus ? root.focusRingWidth : 0
    border.color: Theme.primary

    Behavior on color {
      enabled: Motion.speed("bar") !== 0
      ColorAnimation {
        duration: Motion.duration(Motion.blendMs, "bar")
      }
    }
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.MiddleButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    onClicked: mouse => {
      if (mouse.button === Qt.MiddleButton) {
        root.secondaryClicked();
      } else if (mouse.button === Qt.RightButton) {
        root.menuRequested();
      }
    }
  }

  HoverHandler {
    cursorShape: Qt.PointingHandCursor
  }
}
