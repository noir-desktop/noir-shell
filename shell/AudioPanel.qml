pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import "lib/audio.js" as AudioLogic
import "ui" as Ui

// Anchored Audio panel: header sound toggle, Output and Input device cards
// with inline device pickers, per-app volume sliders, Audio settings button,
// and Loading / Empty / Error / Disabled states.
Panel {
  id: root

  readonly property bool isError: (!Audio.ready && Audio.timedOut)
    || (Audio.ready && !Audio.available && Audio.source === null && Audio.mappedNodes.length === 0)
  readonly property bool isLoading: !isError && !Audio.ready && !Audio.timedOut
  readonly property bool isEmpty: !isError && !isLoading && !Audio.available && Audio.source === null
  readonly property bool isDisabled: !isError && !isLoading && !isEmpty && Audio.available && Audio.muted
  readonly property bool isNormal: !isError && !isLoading && !isEmpty && !isDisabled
  readonly property var streams: root.open && isNormal ? AudioLogic.appStreams(Audio.mappedNodes) : []

  panelId: "audio"
  title: qsTr("Audio")
  contentWidth: 320

  trailing: Ui.Toggle {
    checked: Audio.available && !Audio.muted
    enabled: Audio.available && !root.isError && !root.isLoading
    Accessible.name: qsTr("Sound")
    onToggled: Audio.setMuted(!checked)
  }

  component StateCard: Rectangle {
    id: card

    property string iconName: ""
    property color iconTint: Theme.mutedForeground
    property string message: ""
    property string actionLabel: ""
    property string actionIcon: ""
    signal actionTriggered

    Layout.fillWidth: true
    implicitHeight: stateColumn.implicitHeight + 32
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    ColumnLayout {
      id: stateColumn

      anchors.centerIn: parent
      width: parent.width - 32
      spacing: 10

      Ui.Icon {
        visible: card.iconName !== ""
        Layout.alignment: Qt.AlignHCenter
        name: card.iconName
        tint: card.iconTint
      }

      Text {
        Layout.alignment: Qt.AlignHCenter
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 13
        text: card.message
      }

      Controls.AbstractButton {
        id: stateButton

        visible: card.actionLabel !== ""
        Layout.alignment: Qt.AlignHCenter
        leftPadding: 12
        rightPadding: 12
        topPadding: 0
        bottomPadding: 0
        implicitWidth: implicitContentWidth + leftPadding + rightPadding
        implicitHeight: 32
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: card.actionLabel
        onClicked: card.actionTriggered()

        HoverHandler {
          cursorShape: Qt.PointingHandCursor
        }

        Keys.onPressed: event => {
          if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            clicked();
            event.accepted = true;
          }
        }

        contentItem: RowLayout {
          id: stateButtonRow

          spacing: 6

          Ui.Icon {
            visible: card.actionIcon !== ""
            name: card.actionIcon
            tint: Theme.background
          }

          Text {
            color: Theme.background
            font.family: "Inter"
            font.pixelSize: 13
            font.weight: Font.Medium
            text: card.actionLabel
          }
        }

        background: Rectangle {
          radius: 8
          color: stateButton.down ? Qt.darker(Theme.primary, 1.15) : Theme.primary
          border.width: stateButton.visualFocus ? 2 : 0
          border.color: Theme.foreground
        }
      }
    }
  }

  ColumnLayout {
    width: root.contentWidth
    spacing: 12

    StateCard {
      visible: root.isError
      iconName: "circle-alert"
      iconTint: Theme.destructive
      message: qsTr("Audio service unreachable")
      actionLabel: qsTr("Retry Audio service")
      actionIcon: "refresh-cw"
      onActionTriggered: Audio.retry()
    }

    StateCard {
      visible: root.isLoading
      message: qsTr("Loading audio devices...")
    }

    StateCard {
      visible: root.isEmpty
      message: qsTr("No audio devices found")
      actionLabel: qsTr("Refresh audio devices")
      actionIcon: "refresh-cw"
      onActionTriggered: Audio.refresh()
    }

    StateCard {
      visible: root.isDisabled
      message: qsTr("Audio is off")
      actionLabel: qsTr("Enable audio")
      onActionTriggered: Audio.setMuted(false)
    }

    DeviceRow {
      id: outputRow

      visible: root.isNormal
      title: qsTr("Output")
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

      visible: root.isNormal
      title: qsTr("Input")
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

    // App volume section
    Rectangle {
      visible: root.isNormal
      Layout.fillWidth: true
      implicitHeight: appColumn.implicitHeight + 24
      radius: 12
      color: Theme.elevated
      border.width: 1
      border.color: Theme.border

      ColumnLayout {
        id: appColumn

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 8

        Text {
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          font.weight: Font.Medium
          text: qsTr("App volume")
        }

        Text {
          visible: root.streams.length === 0
          Layout.fillWidth: true
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: qsTr("No apps are playing audio")
        }

        Repeater {
          model: root.streams

          ColumnLayout {
            id: streamRow

            required property var modelData
            required property int index

            readonly property var streamNode: Audio.findNode(modelData.id)
            readonly property real streamVolume: streamNode && streamNode.audio
              ? AudioLogic.clampVolume(streamNode.audio.volume)
              : 0

            Layout.fillWidth: true
            spacing: 4
            opacity: Motion.speed("panel") === 0 ? 1 : 0

            PwObjectTracker {
              objects: streamRow.streamNode ? [streamRow.streamNode] : []
            }

            Component.onCompleted: {
              if (Motion.speed("panel") !== 0) {
                appearAnim.start();
              }
            }

            SequentialAnimation {
              id: appearAnim

              PauseAnimation {
                duration: Motion.stagger(streamRow.index, 40, "panel")
              }
              NumberAnimation {
                target: streamRow
                property: "opacity"
                from: 0
                to: 1
                duration: Motion.duration(Motion.blendMs, "panel")
              }
            }

            RowLayout {
              Layout.fillWidth: true
              spacing: 8

              Ui.Icon {
                name: /music|player|spotify/i.test(streamRow.modelData.name) ? "music" : "app-window"
                tint: Theme.foreground
              }

              Text {
                Layout.fillWidth: true
                color: Theme.foreground
                font.family: "Inter"
                font.pixelSize: 12
                elide: Text.ElideRight
                text: streamRow.modelData.name
              }

              Text {
                Layout.preferredWidth: 36
                color: Theme.mutedForeground
                font.family: "Inter"
                font.pixelSize: 12
                horizontalAlignment: Text.AlignRight
                text: AudioLogic.volumePercent(streamRow.streamVolume) + "%"
              }
            }

            Ui.Slider {
              Layout.fillWidth: true
              enabled: streamRow.streamNode !== null && streamRow.streamNode.audio !== null
              value: streamRow.streamVolume
              accessibleName: streamRow.modelData.name
              onMoved: {
                if (streamRow.streamNode && streamRow.streamNode.audio) {
                  streamRow.streamNode.audio.volume = AudioLogic.clampVolume(value);
                }
              }
            }
          }
        }
      }
    }

    // Audio settings button
    Controls.AbstractButton {
      id: settingsButton

      visible: root.isNormal
      leftPadding: 12
      rightPadding: 12
      topPadding: 0
      bottomPadding: 0
      implicitWidth: implicitContentWidth + leftPadding + rightPadding
      implicitHeight: 32
      hoverEnabled: true
      Accessible.role: Accessible.Button
      Accessible.name: qsTr("Audio settings")
      onClicked: {
        Audio.openSettings();
        root.open = false;
      }

      HoverHandler {
        cursorShape: Qt.PointingHandCursor
      }

      Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
          clicked();
          event.accepted = true;
        }
      }

      contentItem: RowLayout {
        spacing: 8

        Ui.Icon {
          name: "settings"
          tint: Theme.foreground
        }

        Text {
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 13
          text: qsTr("Audio settings")
          verticalAlignment: Text.AlignVCenter
        }
      }

      background: Rectangle {
        radius: height / 2
        color: settingsButton.down ? Theme.neutral : settingsButton.hovered ? Qt.lighter(Theme.elevated, 1.15) : Theme.elevated
        border.width: settingsButton.visualFocus ? 2 : 1
        border.color: settingsButton.visualFocus ? Theme.primary : Theme.border
      }
    }
  }
}
