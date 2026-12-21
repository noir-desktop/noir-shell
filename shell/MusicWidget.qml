import QtQuick
import QtQuick.Controls as Controls
import "lib/media.js" as MediaLogic
import "ui" as Ui

// Desktop music player card at the Paper place. Art, title and artist on
// top, a full-width seek bar with elapsed and total time below, and the
// three transport buttons centered at the bottom; the play button is a
// filled primary circle. Only the seek bar and the buttons take input:
// the surface mask is exactly those rectangles, so every other click
// reaches the wallpaper menu. Dimmed buttons ignore clicks.
WidgetCard {
  id: root

  title: qsTr("Music")
  iconName: "music"
  anchors.fill: parent

  readonly property bool known: Media.available && MediaLogic.lengthKnown(Media.length)

  // The card holds a player reference only while it is effectively
  // visible; hiding it (toggle off, master off, game mode) untracks.
  property bool tracking: false

  function syncTracking(): void {
    const want = Config.widgetsEnabled && Config.widgetMusic && !GameMode.active;
    if (want && !root.tracking) {
      Media.track();
      root.tracking = true;
    } else if (!want && root.tracking) {
      Media.untrack();
      root.tracking = false;
    }
  }

  Component.onCompleted: root.syncTracking()
  Component.onDestruction: {
    if (root.tracking) {
      Media.untrack();
      root.tracking = false;
    }
  }

  Connections {
    target: Config
    function onWidgetsEnabledChanged(): void { root.syncTracking(); }
    function onWidgetMusicChanged(): void { root.syncTracking(); }
  }

  Connections {
    target: GameMode
    function onActiveChanged(): void { root.syncTracking(); }
  }

  Item {
    anchors.fill: parent

    Row {
      anchors.top: parent.top
      width: parent.width
      spacing: 14

      Rectangle {
        width: 72
        height: 72
        radius: 12
        color: Theme.surface
        clip: true

        MediaArt {
          anchors.centerIn: parent
          artUrl: Media.artUrl
          artSize: 72
          iconSize: 24
          cornerRadius: 12
          showPlaceholderText: false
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
          font.pixelSize: 14
          font.weight: Font.Medium
          elide: Text.ElideRight
          text: Media.available ? Media.title : qsTr("Nothing playing")
          textFormat: Text.PlainText
        }

        Text {
          visible: !Media.available || Media.artist !== ""
          width: parent.width
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          elide: Text.ElideRight
          text: Media.available ? Media.artist : qsTr("Start a player to see it here")
          textFormat: Text.PlainText
        }
      }
    }

    // The seek bar and the transport buttons stay anchored to the
    // bottom edge, so extra card space sits between them and the cover.
    Column {
      anchors.bottom: parent.bottom
      width: parent.width

      Item {
        id: seekHit

      width: parent.width
      height: 16
      enabled: Media.canSeek && root.known

      Accessible.role: Accessible.Slider
      Accessible.name: qsTr("Seek")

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
    }

    Row {
      width: parent.width
      height: 17

      Text {
        width: parent.width / 2
        color: Theme.mutedForeground
        font.family: "JetBrains Mono"
        font.pixelSize: 12
        text: root.known ? MediaLogic.formatTime(Media.position) : "0:00"
      }

      Text {
        width: parent.width / 2
        color: Theme.mutedForeground
        font.family: "JetBrains Mono"
        font.pixelSize: 12
        horizontalAlignment: Text.AlignRight
        text: root.known ? MediaLogic.formatTime(Media.length) : "0:00"
      }
    }

    // Spacer to the Paper button rects (card y 192).
    Item {
      width: 1
      height: 12
    }

    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 20

      Controls.AbstractButton {
        width: 36
        height: 36
        anchors.verticalCenter: parent.verticalCenter
        enabled: Media.canPrevious
        opacity: enabled ? 1 : 0.4
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Previous track")
        onClicked: Media.previousTrack()

        HoverHandler {
          cursorShape: Qt.PointingHandCursor
        }

        contentItem: Item {
          Ui.Icon {
            anchors.centerIn: parent
            width: 18
            height: 18
            name: "skip-back"
            tint: Media.canPrevious ? Theme.foreground : Theme.mutedForeground
          }
        }

        background: Rectangle {
          radius: 18
          color: parent.down && parent.enabled ? Theme.border
            : parent.hovered && parent.enabled ? Theme.surface : "transparent"
        }
      }

      Controls.AbstractButton {
        width: 44
        height: 44
        anchors.verticalCenter: parent.verticalCenter
        enabled: Media.canToggle
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: MediaLogic.playLabel(Media.state)
        onClicked: Media.playPause()

        HoverHandler {
          cursorShape: Qt.PointingHandCursor
        }

        contentItem: Item {
          Ui.Icon {
            anchors.centerIn: parent
            width: 20
            height: 20
            name: MediaLogic.playIconName(Media.state)
            tint: Media.canToggle ? Theme.background : Theme.mutedForeground
            opacity: Media.canToggle ? 1 : 0.5
          }
        }

        background: Rectangle {
          radius: 22
          color: Media.canToggle ? Theme.primary : Theme.surface
          border.width: Media.canToggle ? 0 : 1
          border.color: Theme.border
          scale: parent.pressed && Media.canToggle ? 0.96 : 1
        }
      }

      Controls.AbstractButton {
        width: 36
        height: 36
        anchors.verticalCenter: parent.verticalCenter
        enabled: Media.canNext
        opacity: enabled ? 1 : 0.4
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Next track")
        onClicked: Media.nextTrack()

        HoverHandler {
          cursorShape: Qt.PointingHandCursor
        }

        contentItem: Item {
          Ui.Icon {
            anchors.centerIn: parent
            width: 18
            height: 18
            name: "skip-forward"
            tint: Media.canNext ? Theme.foreground : Theme.mutedForeground
          }
        }

        background: Rectangle {
          radius: 18
          color: parent.down && parent.enabled ? Theme.border
            : parent.hovered && parent.enabled ? Theme.surface : "transparent"
        }
      }
      }
    }
  }
}
