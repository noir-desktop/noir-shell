import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

// Shared Output/Input device card: header with device name and inline picker
// button, slider row with mute toggle, and an expandable DeviceList.
Rectangle {
  id: root

  property string headerIcon: ""
  property string muteIcon: ""
  property string muteAccessibleName: ""
  property string sliderAccessibleName: ""
  property string deviceName: ""
  property string emptyDeviceText: ""
  property string chooseLabel: ""
  property bool hasDevice: false
  property real volume: 0
  property int volumePercent: 0
  property var devices: []
  property int currentDeviceId: -1
  property bool expanded: false

  signal muteToggled
  signal volumeMoved(real value)
  signal deviceSelected(int id)

  onVisibleChanged: {
    if (!visible) {
      expanded = false;
    }
  }

  Layout.fillWidth: true
  implicitHeight: cardColumn.implicitHeight + 24
  radius: 12
  color: Theme.surface

  ColumnLayout {
    id: cardColumn

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: 12
    spacing: 8

    RowLayout {
      Layout.fillWidth: true
      spacing: 8

      Icon {
        name: root.headerIcon
        tint: Theme.foreground
      }

      Text {
        Layout.fillWidth: true
        color: root.hasDevice ? Theme.foreground : Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 13
        font.weight: Font.Medium
        elide: Text.ElideRight
        text: root.hasDevice && root.deviceName !== "" ? root.deviceName : root.emptyDeviceText
      }

      Controls.AbstractButton {
        id: chooseButton

        implicitWidth: chooseRow.implicitWidth + 12
        implicitHeight: 24
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: root.chooseLabel
        onClicked: root.expanded = !root.expanded

        Keys.onPressed: event => {
          if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            clicked();
            event.accepted = true;
          }
        }

        contentItem: RowLayout {
          id: chooseRow

          spacing: 4

          Text {
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 11
            text: root.chooseLabel
          }

          Icon {
            name: "chevron-down"
            tint: Theme.mutedForeground
            rotation: root.expanded ? 180 : 0
          }
        }

        background: Rectangle {
          radius: 6
          color: chooseButton.down ? Theme.border : chooseButton.hovered ? Theme.neutral : "transparent"
          border.width: chooseButton.visualFocus ? 2 : 0
          border.color: Theme.primary
        }
      }
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: 8

      Controls.AbstractButton {
        id: muteButton

        enabled: root.hasDevice
        implicitWidth: 24
        implicitHeight: 24
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: root.muteAccessibleName
        onClicked: root.muteToggled()

        Keys.onPressed: event => {
          if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            clicked();
            event.accepted = true;
          }
        }

        contentItem: Icon {
          anchors.centerIn: parent
          name: root.muteIcon
          tint: root.hasDevice ? Theme.foreground : Theme.mutedForeground
        }

        background: Rectangle {
          radius: 6
          color: muteButton.down ? Theme.border : muteButton.hovered ? Theme.neutral : "transparent"
          border.width: muteButton.visualFocus ? 2 : 0
          border.color: Theme.primary
        }
      }

      Slider {
        Layout.fillWidth: true
        enabled: root.hasDevice
        value: root.hasDevice ? root.volume : 0
        accessibleName: root.sliderAccessibleName
        onMoved: root.volumeMoved(value)
      }

      Text {
        Layout.preferredWidth: 36
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        horizontalAlignment: Text.AlignRight
        text: (root.hasDevice ? root.volumePercent : 0) + "%"
      }
    }

    DeviceList {
      visible: root.expanded
      Layout.fillWidth: true
      devices: root.devices
      currentId: root.currentDeviceId
      onDeviceSelected: id => {
        root.expanded = false;
        chooseButton.forceActiveFocus(Qt.PopupFocusReason);
        root.deviceSelected(id);
      }
      onClosed: {
        root.expanded = false;
        chooseButton.forceActiveFocus(Qt.PopupFocusReason);
      }
    }
  }
}
