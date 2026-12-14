import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "lib/media.js" as MediaLogic
import "ui" as Ui

// Compact media card for the Overview: art, title, artist and controls.
Rectangle {
  id: root

  signal openMedia

  width: 252
  implicitHeight: cardColumn.implicitHeight + 24
  radius: 12
  color: Theme.elevated
  border.width: 1
  border.color: cardFocus.hovered ? Theme.mutedForeground : (cardFocus.visualFocus ? Theme.primary : Theme.border)

  Accessible.role: Accessible.Button
  Accessible.name: qsTr("Media")
  Accessible.description: Media.available ? MediaLogic.describe(Media.state, Media.title, Media.artist) : qsTr("No media playing")

  Controls.AbstractButton {
    id: cardFocus
    anchors.fill: parent
    hoverEnabled: true
    Accessible.ignored: true

    HoverHandler {
      cursorShape: Qt.PointingHandCursor
    }
    onClicked: {
      if (Media.available) {
        root.openMedia();
      }
    }
    Keys.onPressed: event => {
      if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && Media.available) {
        root.openMedia();
        event.accepted = true;
      }
    }
    background: Item {}
    contentItem: Item {}
  }

  Behavior on border.color {
    enabled: Motion.speed("popover") !== 0
    ColorAnimation {
      duration: Motion.duration(Motion.fadeMs, "popover")
    }
  }

  Component.onCompleted: {
    if (Motion.speed("popover") !== 0) {
      opacity = 0;
      enterAnim.restart();
    }
  }

  SequentialAnimation {
    id: enterAnim
    PauseAnimation {
      duration: Motion.stagger(3, Motion.cascadeStepMs, "popover")
    }
    ParallelAnimation {
      NumberAnimation {
        target: root
        property: "opacity"
        to: 1
        duration: Motion.duration(Motion.popoverEnterMs, "popover")
      }
      NumberAnimation {
        target: root
        property: "y"
        from: 8
        to: 0
        duration: Motion.duration(Motion.popoverEnterMs, "popover")
      }
    }
  }

  // Empty state
  Column {
    id: emptyState
    visible: !Media.available
    anchors.centerIn: parent
    spacing: 10

    Ui.Icon {
      anchors.horizontalCenter: parent.horizontalCenter
      width: 28
      height: 28
      name: "music"
      tint: Theme.mutedForeground
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 13
      text: qsTr("No media playing")
    }
  }

  // Playing state
  RowLayout {
    id: cardColumn
    visible: Media.available
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: 12
    spacing: 8

    MediaArt {
      artUrl: Media.artUrl
      artSize: 96
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 4

      Text {
        Layout.fillWidth: true
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 14
        font.weight: Font.DemiBold
        elide: Text.ElideRight
        maximumLineCount: 1
        text: MediaLogic.displayTitle(Media.title)
        textFormat: Text.PlainText
      }

      Text {
        visible: Media.artist !== ""
        Layout.fillWidth: true
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        elide: Text.ElideRight
        maximumLineCount: 1
        text: Media.artist
        textFormat: Text.PlainText
      }

      MediaControls {
        buttonSize: 36
      }
    }
  }
}
