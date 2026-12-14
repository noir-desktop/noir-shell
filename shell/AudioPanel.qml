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

    // Output and Input device rows
    DeviceRow {
      id: outputRow

      visible: Audio.available && !Audio.muted
      headerIcon: "headphones"
      muteIcon: AudioLogic.iconName(Audio.volume, Audio.muted)
      muteAccessibleName: Audio.muted ? qsTr("Unmute output") : qsTr("Mute output")
      sliderAccessibleName: qsTr("Output volume")
      deviceName: Audio.sinkName
      emptyDeviceText: qsTr("No output device")
      chooseLabel: qsTr("Choose output")
      hasDevice: Audio.available
      volume: Audio.volume
      volumePercent: Audio.volumePercent
      devices: root.open ? AudioLogic.devices(Audio.mappedNodes, "sink") : []
      currentDeviceId: Audio.sink ? Audio.sink.id : -1
      onMuteToggled: Audio.toggleMute()
      onVolumeMoved: value => Audio.setVolume(value)
      onDeviceSelected: id => Audio.setDefaultSink(id)
    }

    DeviceRow {
      id: inputRow

      visible: Audio.available && !Audio.muted
      headerIcon: "mic"
      muteIcon: AudioLogic.inputIconName(Audio.sourceMuted)
      muteAccessibleName: Audio.sourceMuted ? qsTr("Unmute input") : qsTr("Mute input")
      sliderAccessibleName: qsTr("Input volume")
      deviceName: Audio.sourceName
      emptyDeviceText: qsTr("No input device")
      chooseLabel: qsTr("Choose input")
      hasDevice: Audio.source !== null
      volume: Audio.sourceVolume
      volumePercent: Audio.sourceVolumePercent
      devices: root.open ? AudioLogic.devices(Audio.mappedNodes, "source") : []
      currentDeviceId: Audio.source ? Audio.source.id : -1
      onMuteToggled: Audio.toggleSourceMute()
      onVolumeMoved: value => Audio.setSourceVolume(value)
      onDeviceSelected: id => Audio.setDefaultSource(id)
    }
  }
}
