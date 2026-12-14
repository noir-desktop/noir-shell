import QtQuick
import QtQuick.Layouts
import "lib/media.js" as MediaLogic
import "lib/audio.js" as AudioLogic
import "ui" as Ui

// Media tab: cover art beside title, artist, seek, controls and volume.
RowLayout {
  id: root

  width: 696
  spacing: 12

  readonly property bool known: Media.available && MediaLogic.lengthKnown(Media.length)

  Component.onCompleted: {
    console.log("noir-shell: media tab open");
    if (Motion.speed("popover") !== 0) {
      enterAnim.restart();
    }
    Media.track();
  }

  Component.onDestruction: {
    Media.untrack();
  }

  SequentialAnimation {
    id: enterAnim
    ParallelAnimation {
      NumberAnimation {
        target: artCard
        property: "opacity"
        from: 0
        to: 1
        duration: Motion.duration(Motion.popoverEnterMs, "popover")
      }
      NumberAnimation {
        target: artCard
        property: "y"
        from: 8
        to: 0
        duration: Motion.duration(Motion.popoverEnterMs, "popover")
      }
    }
    PauseAnimation {
      duration: Motion.stagger(0, Motion.cascadeStepMs, "popover")
    }
    ParallelAnimation {
      NumberAnimation {
        target: infoCard
        property: "opacity"
        from: 0
        to: 1
        duration: Motion.duration(Motion.popoverEnterMs, "popover")
      }
      NumberAnimation {
        target: infoCard
        property: "y"
        from: 8
        to: 0
        duration: Motion.duration(Motion.popoverEnterMs, "popover")
      }
    }
  }

  // Empty state
  Rectangle {
    visible: !Media.available
    Layout.fillWidth: true
    height: 344
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    Column {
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
  }

  // Art card
  Rectangle {
    id: artCard
    visible: Media.available
    width: 300
    height: 344
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    MediaArt {
      anchors.centerIn: parent
      artUrl: Media.artUrl
      artSize: 260
    }
  }

  // Info card
  Rectangle {
    id: infoCard
    visible: Media.available
    Layout.fillWidth: true
    height: 344
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    ColumnLayout {
      anchors.fill: parent
      anchors.margins: 20
      spacing: 10

      Rectangle {
        Layout.alignment: Qt.AlignLeft
        implicitWidth: chipRow.implicitWidth + 20
        implicitHeight: 24
        radius: 12
        color: Theme.border

        Row {
          id: chipRow
          anchors.centerIn: parent
          spacing: 6

          Ui.Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: 12
            height: 12
            name: MediaLogic.chipIconName(Media.state)
            tint: Theme.foreground
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 12
            text: Media.identity
            textFormat: Text.PlainText
          }
        }
      }

      Text {
        Layout.fillWidth: true
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 24
        font.weight: Font.DemiBold
        elide: Text.ElideRight
        text: MediaLogic.displayTitle(Media.title)
        textFormat: Text.PlainText

        Behavior on opacity {
          enabled: Motion.speed("popover") !== 0
          NumberAnimation {
            duration: Motion.duration(Motion.fadeMs, "popover")
          }
        }
      }

      Text {
        visible: Media.artist !== ""
        Layout.fillWidth: true
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 16
        elide: Text.ElideRight
        text: Media.artist
        textFormat: Text.PlainText
      }

      Ui.Slider {
        id: seekSlider
        Layout.preferredWidth: 342
        enabled: Media.canSeek && root.known
        value: root.known ? MediaLogic.progress(Media.position, Media.length) : 0
        keyStep: root.known && Media.length > 0 ? 5 / Media.length : 0.05
        accessibleName: qsTr("Seek")
        Accessible.description: root.known ? MediaLogic.formatTime(Media.position) + " of " + MediaLogic.formatTime(Media.length) : ""
        onMoved: {
          // Seek once on release; position updates do not move it while pressed.
        }
        onPressedChanged: {
          if (!pressed && Media.canSeek && root.known) {
            Media.seek(value);
          }
        }
        Keys.onLeftPressed: event => {
          if (enabled && root.known) {
            Media.seekBy(-5);
            event.accepted = true;
          }
        }
        Keys.onRightPressed: event => {
          if (enabled && root.known) {
            Media.seekBy(5);
            event.accepted = true;
          }
        }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
          color: Theme.mutedForeground
          font.family: "JetBrains Mono"
          font.pixelSize: 11
          text: root.known ? MediaLogic.formatTime(Media.position) : "--:--"
        }

        Item {
          Layout.fillWidth: true
        }

        Text {
          color: Theme.mutedForeground
          font.family: "JetBrains Mono"
          font.pixelSize: 11
          text: root.known ? MediaLogic.formatTime(Media.length) : "--:--"
        }
      }

      MediaControls {
        Layout.alignment: Qt.AlignHCenter
        buttonSize: 56
        showFocus: true
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 10
        enabled: Media.volumeSupported

        Ui.Icon {
          width: 16
          height: 16
          name: AudioLogic.iconName(Media.volume, false)
          tint: Theme.foreground
        }

        Ui.Slider {
          id: volumeSlider
          Layout.preferredWidth: 282
          accessibleName: qsTr("Player volume")
          Accessible.description: AudioLogic.volumePercent(Media.volume) + "%"
          Binding {
            target: volumeSlider
            property: "value"
            value: Media.volume
            when: !volumeSlider.pressed
          }
          onMoved: {
            Media.setVolume(value);
          }
          onPressedChanged: {
            if (!pressed) {
              console.log("noir-shell: media volume " + AudioLogic.volumePercent(Media.volume));
            }
          }
        }

        Text {
          color: Theme.mutedForeground
          font.family: "JetBrains Mono"
          font.pixelSize: 11
          text: Media.volumeSupported ? AudioLogic.volumePercent(Media.volume) + "%" : "--"
        }
      }
    }
  }
}
