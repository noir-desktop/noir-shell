import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "lib/audio.js" as AudioLogic

// Anchored Audio panel: sound toggle in the header, output volume slider,
// and the Disabled state when the default output is muted.
Panel {
  id: root

  panelId: "audio"
  title: qsTr("Audio")
  contentWidth: 300

  trailing: Toggle {
    checked: Audio.available && !Audio.muted
    enabled: Audio.available
    Accessible.name: qsTr("Sound")
    onToggled: Audio.setMuted(!checked)
  }

  ColumnLayout {
    width: root.contentWidth
    spacing: 12

    // Disabled state (muted)
    Rectangle {
      visible: Audio.available && Audio.muted
      Layout.fillWidth: true
      implicitHeight: disabledColumn.implicitHeight + 32
      radius: 12
      color: Theme.surface

      ColumnLayout {
        id: disabledColumn

        anchors.centerIn: parent
        width: parent.width - 32
        spacing: 10

        Text {
          Layout.alignment: Qt.AlignHCenter
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 13
          text: qsTr("Audio is off")
        }

        Controls.AbstractButton {
          id: enableButton

          Layout.alignment: Qt.AlignHCenter
          implicitWidth: enableLabel.implicitWidth + 24
          implicitHeight: 32
          hoverEnabled: true
          Accessible.role: Accessible.Button
          Accessible.name: qsTr("Enable audio")
          onClicked: Audio.setMuted(false)

          Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
              clicked();
              event.accepted = true;
            }
          }

          contentItem: Text {
            id: enableLabel

            color: Theme.background
            font.family: "Inter"
            font.pixelSize: 13
            font.weight: Font.Medium
            text: qsTr("Enable audio")
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
          }

          background: Rectangle {
            radius: 8
            color: enableButton.down ? Qt.darker(Theme.primary, 1.15) : Theme.primary
            border.width: enableButton.visualFocus ? 2 : 0
            border.color: Theme.foreground
          }
        }
      }
    }

    // Output section
    Rectangle {
      visible: Audio.available && !Audio.muted
      Layout.fillWidth: true
      implicitHeight: outputColumn.implicitHeight + 24
      radius: 12
      color: Theme.surface

      ColumnLayout {
        id: outputColumn

        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        RowLayout {
          Layout.fillWidth: true
          spacing: 8

          Icon {
            name: "volume-2"
            tint: Theme.foreground
          }

          Text {
            Layout.fillWidth: true
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 13
            font.weight: Font.Medium
            elide: Text.ElideRight
            text: Audio.sinkName !== "" ? Audio.sinkName : qsTr("Output")
          }
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: 8

          Controls.AbstractButton {
            id: outputMuteButton

            implicitWidth: 24
            implicitHeight: 24
            hoverEnabled: true
            Accessible.role: Accessible.Button
            Accessible.name: Audio.muted ? qsTr("Unmute output") : qsTr("Mute output")
            onClicked: Audio.toggleMute()

            Keys.onPressed: event => {
              if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                clicked();
                event.accepted = true;
              }
            }

            contentItem: Icon {
              anchors.centerIn: parent
              name: AudioLogic.iconName(Audio.volume, Audio.muted)
              tint: Theme.foreground
            }

            background: Rectangle {
              radius: 6
              color: outputMuteButton.down ? Theme.border : outputMuteButton.hovered ? Theme.neutral : "transparent"
              border.width: outputMuteButton.visualFocus ? 2 : 0
              border.color: Theme.primary
            }
          }

          Slider {
            Layout.fillWidth: true
            value: Audio.volume
            accessibleName: qsTr("Output volume")
            onMoved: Audio.setVolume(value)
          }

          Text {
            Layout.preferredWidth: 36
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            horizontalAlignment: Text.AlignRight
            text: Audio.volumePercent + "%"
          }
        }
      }
    }
  }
}
