import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "lib/media.js" as MediaLogic
import "lib/audio.js" as AudioLogic
import "ui" as Ui

// Previous / play / next controls shared by the tab and the card.
RowLayout {
  id: root

  property real buttonSize: 56
  property bool showFocus: false

  spacing: 12

  function glyphOpacity(can: bool): real {
    return can ? 1 : 0.4;
  }

  Controls.AbstractButton {
    Layout.preferredWidth: 32
    Layout.preferredHeight: 32
    enabled: Media.canPrevious
    opacity: root.glyphOpacity(Media.canPrevious)
    hoverEnabled: true
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Previous track")
    onClicked: {
      if (Media.player) {
        Media.player.previous();
        console.log("noir-shell: media previous");
      }
    }

    HoverHandler {
      cursorShape: Qt.PointingHandCursor
    }

    contentItem: Item {
      Ui.Icon {
        anchors.centerIn: parent
        width: 22
        height: 22
        name: "skip-back"
        tint: Theme.foreground
      }
    }

    background: Rectangle {
      radius: 16
      color: parent.down ? Theme.border : (parent.hovered ? Theme.elevated : "transparent")
      border.width: parent.visualFocus ? 2 : 0
      border.color: Theme.primary

      Behavior on color {
        enabled: Motion.speed("popover") !== 0
        ColorAnimation {
          duration: Motion.duration(Motion.fadeMs, "popover")
        }
      }
    }
  }

  Controls.AbstractButton {
    id: playButton

    Layout.preferredWidth: root.buttonSize
    Layout.preferredHeight: root.buttonSize
    enabled: Media.canToggle
    opacity: Media.canToggle ? 1 : 0.4
    hoverEnabled: true
    Accessible.role: Accessible.Button
    Accessible.name: MediaLogic.playLabel(Media.state)
    onClicked: {
      if (Media.player) {
        Media.player.togglePlaying();
        console.log("noir-shell: media toggle");
      }
    }
    Component.onCompleted: {
      if (root.showFocus) {
        forceActiveFocus();
      }
    }

    HoverHandler {
      cursorShape: Qt.PointingHandCursor
    }

    contentItem: Item {
      Ui.Icon {
        anchors.centerIn: parent
        width: 22
        height: 22
        name: MediaLogic.playIconName(Media.state)
        tint: Theme.background
      }
    }

    background: Rectangle {
      radius: root.buttonSize / 2
      color: Theme.primary
      border.width: playButton.visualFocus ? 2 : 0
      border.color: Theme.foreground

      Behavior on color {
        enabled: Motion.speed("popover") !== 0
        ColorAnimation {
          duration: Motion.duration(Motion.fadeMs, "popover")
        }
      }

      scale: playButton.pressed ? 0.96 : 1
      Behavior on scale {
        enabled: Motion.speed("popover") !== 0
        NumberAnimation {
          duration: Motion.duration(Motion.blendMs, "popover")
        }
      }
    }
  }

  Controls.AbstractButton {
    Layout.preferredWidth: 32
    Layout.preferredHeight: 32
    enabled: Media.canNext
    opacity: root.glyphOpacity(Media.canNext)
    hoverEnabled: true
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Next track")
    onClicked: {
      if (Media.player) {
        Media.player.next();
        console.log("noir-shell: media next");
      }
    }

    HoverHandler {
      cursorShape: Qt.PointingHandCursor
    }

    contentItem: Item {
      Ui.Icon {
        anchors.centerIn: parent
        width: 22
        height: 22
        name: "skip-forward"
        tint: Theme.foreground
      }
    }

    background: Rectangle {
      radius: 16
      color: parent.down ? Theme.border : (parent.hovered ? Theme.elevated : "transparent")
      border.width: parent.visualFocus ? 2 : 0
      border.color: Theme.primary

      Behavior on color {
        enabled: Motion.speed("popover") !== 0
        ColorAnimation {
          duration: Motion.duration(Motion.fadeMs, "popover")
        }
      }
    }
  }
}
