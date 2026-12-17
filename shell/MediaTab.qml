import QtQuick
import QtQuick.Layouts
import "lib/media.js" as MediaLogic
import "lib/audio.js" as AudioLogic
import "lib/panels.js" as PanelsLogic
import "lib/visualizer.js" as VisualizerLogic
import "ui" as Ui

// Media tab: cover art beside title, artist, seek, controls and volume.
RowLayout {
  id: root

  width: 696
  spacing: 12

  property bool panelOpen: false
  property var panelToken: null

  readonly property bool known: Media.available && MediaLogic.lengthKnown(Media.length)
  readonly property bool stripVisible: VisualizerLogic.surfaceVisible(CavaSpectrum.panelEligible, CavaSpectrum.hasFrame)

  function syncPanelDemand(): void {
    if (PanelsLogic.mediaPanelDemand(root.panelOpen, artCard.visible)) {
      CavaSpectrum.addPanelConsumer(root.panelToken);
    } else if (root.panelToken !== null && root.panelToken !== undefined) {
      CavaSpectrum.removePanelConsumer(root.panelToken);
    }
  }

  onPanelOpenChanged: syncPanelDemand()

  Component.onCompleted: {
    Media.track();
    syncPanelDemand();
  }

  Component.onDestruction: {
    Media.untrack();
    if (root.panelToken !== null && root.panelToken !== undefined) {
      CavaSpectrum.removePanelConsumer(root.panelToken);
    }
  }

  // Empty state
  Rectangle {
    visible: !Media.available
    Layout.fillWidth: true
    height: 344
    radius: Ui.Tokens.radiusCard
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
    radius: Ui.Tokens.radiusCard
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border
    onVisibleChanged: root.syncPanelDemand()

    MediaArt {
      anchors.centerIn: parent
      artUrl: Media.artUrl
      artSize: 260
    }

    Rectangle {
      visible: root.stripVisible
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.leftMargin: 12
      anchors.rightMargin: 12
      anchors.bottomMargin: 12
      height: 40
      radius: 8
      color: Theme.surface
      clip: true

      MediaVisualizer {
        anchors.fill: parent
        anchors.margins: 6
        bands: 24
        spectrum: CavaSpectrum.frame
        intensity: Config.visualizerIntensity
        barColor: Theme.primary
      }
    }
  }

  // Info card
  Rectangle {
    id: infoCard
    visible: Media.available
    Layout.fillWidth: true
    height: 344
    radius: Ui.Tokens.radiusCard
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
          Ui.EaseNumber {
            kind: "hover"
            surface: "popover"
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
