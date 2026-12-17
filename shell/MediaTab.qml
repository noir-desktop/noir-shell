import QtQuick
import QtQuick.Layouts
import "lib/media.js" as MediaLogic
import "lib/panels.js" as PanelsLogic
import "lib/visualizer.js" as VisualizerLogic
import "ui" as Ui

// Compact now-playing card from the Paper media panel: 72 px artwork
// beside title and artist, a flat seek bar with times, centered
// transport controls, and a full-width visualizer strip underneath.
ColumnLayout {
  id: root

  width: 340
  spacing: 8

  property bool panelOpen: false
  property var panelToken: null

  readonly property bool known: Media.available && MediaLogic.lengthKnown(Media.length)
  readonly property bool stripVisible: VisualizerLogic.surfaceVisible(CavaSpectrum.panelEligible, CavaSpectrum.hasFrame)

  function syncPanelDemand(): void {
    if (PanelsLogic.mediaPanelDemand(root.panelOpen, artSlot.visible)) {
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
    Layout.preferredHeight: 240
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

  // Now playing card
  Rectangle {
    visible: Media.available
    Layout.fillWidth: true
    implicitHeight: cardColumn.implicitHeight + 32
    radius: Ui.Tokens.radiusCard
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    ColumnLayout {
      id: cardColumn

      anchors.fill: parent
      anchors.margins: 16
      spacing: 14

      Row {
        Layout.fillWidth: true
        spacing: 14

        Rectangle {
          id: artSlot

          width: 72
          height: 72
          radius: 12
          color: Theme.surface
          clip: true
          visible: Media.available
          onVisibleChanged: root.syncPanelDemand()

          MediaArt {
            anchors.centerIn: parent
            artUrl: Media.artUrl
            artSize: 72
            iconSize: 24
            cornerRadius: 12
          }
        }

        Column {
          width: parent.width - 72 - 14
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2

          Text {
            width: parent.width
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 15
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            text: MediaLogic.displayTitle(Media.title)
            textFormat: Text.PlainText
          }

          Text {
            visible: Media.artist !== ""
            width: parent.width
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 13
            elide: Text.ElideRight
            text: Media.artist
            textFormat: Text.PlainText
          }
        }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
          color: Theme.mutedForeground
          font.family: "JetBrains Mono"
          font.pixelSize: 12
          text: root.known ? MediaLogic.formatTime(Media.position) : "--:--"
        }

        Item {
          id: seekHit

          Layout.fillWidth: true
          implicitHeight: 20
          enabled: Media.canSeek && root.known
          activeFocusOnTab: enabled

          Accessible.role: Accessible.Slider
          Accessible.name: qsTr("Seek")
          Accessible.description: root.known ? MediaLogic.formatTime(Media.position) + " of " + MediaLogic.formatTime(Media.length) : ""

          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 4
            radius: 2
            color: Theme.surface
            opacity: seekHit.enabled ? 1 : 0.4
          }

          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(parent.width * MediaLogic.progress(Media.position, Media.length))
            height: 4
            radius: 2
            color: Theme.primary
            opacity: seekHit.enabled ? 1 : 0.4

            Behavior on width {
              Ui.EaseNumber {
                kind: "hover"
                surface: "popover"
              }
            }
          }

          Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            radius: 6
            color: "transparent"
            border.width: 2
            border.color: Theme.primary
            visible: seekHit.activeFocus
          }

          MouseArea {
            anchors.fill: parent
            enabled: seekHit.enabled
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onReleased: mouse => {
              if (Media.canSeek && root.known) {
                Media.seek(MediaLogic.seekFractionAt(mouse.x, width));
              }
            }
          }

          Keys.onLeftPressed: event => {
            if (seekHit.enabled) {
              Media.seekBy(-5);
              event.accepted = true;
            }
          }
          Keys.onRightPressed: event => {
            if (seekHit.enabled) {
              Media.seekBy(5);
              event.accepted = true;
            }
          }
        }

        Text {
          color: Theme.mutedForeground
          font.family: "JetBrains Mono"
          font.pixelSize: 12
          text: root.known ? MediaLogic.formatTime(Media.length) : "--:--"
        }
      }

      MediaControls {
        Layout.alignment: Qt.AlignHCenter
        buttonSize: 40
        glyphSize: 18
        spacing: 16
        showFocus: true
      }
    }
  }

  // Full-width visualizer strip along the bottom of the player.
  Rectangle {
    visible: root.stripVisible
    Layout.fillWidth: true
    Layout.preferredHeight: 40
    radius: 8
    color: Theme.surface
    clip: true

    MediaVisualizer {
      anchors.fill: parent
      anchors.margins: 6
      bands: 24
      spectrum: CavaSpectrum.frame
      intensity: Config.visualizerIntensity
      colorStyle: Config.visualizerColor
      shape: Config.visualizerShape
    }
  }
}
