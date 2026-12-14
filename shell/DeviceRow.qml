import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "ui" as Ui

// Shared Output/Input device section: two Paper cards (header with device
// title, name and pill picker button + expandable DeviceList; and the
// volume slider card with circular mute button).
ColumnLayout {
  id: root

  property string title: ""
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
  spacing: 8

  Rectangle {
    Layout.fillWidth: true
    implicitHeight: headerColumn.implicitHeight + 20
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    ColumnLayout {
      id: headerColumn

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: 10
      spacing: 8

      RowLayout {
        Layout.fillWidth: true
        spacing: 10

        Rectangle {
          width: 34
          height: 34
          radius: 17
          color: Theme.border

          Ui.Icon {
            anchors.centerIn: parent
            name: root.headerIcon
            tint: Theme.mutedForeground
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 1

          Text {
            visible: root.title !== ""
            Layout.fillWidth: true
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.Medium
            elide: Text.ElideRight
            text: root.title
          }

          Text {
            Layout.fillWidth: true
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            elide: Text.ElideRight
            text: root.hasDevice && root.deviceName !== "" ? root.deviceName : root.emptyDeviceText
          }
        }

        Controls.AbstractButton {
          id: chooseButton

          leftPadding: 12
          rightPadding: 12
          topPadding: 0
          bottomPadding: 0
          implicitWidth: implicitContentWidth + leftPadding + rightPadding
          implicitHeight: 28
          hoverEnabled: true
          Accessible.role: Accessible.Button
          Accessible.name: root.chooseLabel
          onClicked: root.expanded = !root.expanded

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
            id: chooseRow

            spacing: 6

            Ui.Icon {
              name: "chevron-down"
              tint: Theme.foreground
              rotation: root.expanded ? 180 : 0
            }

            Text {
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 12
              text: root.chooseLabel
            }
          }

          background: Rectangle {
            radius: height / 2
            color: chooseButton.down ? Theme.neutral : chooseButton.hovered ? Qt.lighter(Theme.border, 1.15) : Theme.border
            border.width: chooseButton.visualFocus ? 2 : 0
            border.color: Theme.primary
          }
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

  Rectangle {
    Layout.fillWidth: true
    implicitHeight: sliderRow.implicitHeight + 16
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    RowLayout {
      id: sliderRow

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.leftMargin: 10
      anchors.rightMargin: 12
      spacing: 10

      Controls.AbstractButton {
        id: muteButton

        enabled: root.hasDevice
        implicitWidth: 34
        implicitHeight: 34
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: root.muteAccessibleName
        onClicked: root.muteToggled()

        HoverHandler {
          cursorShape: Qt.PointingHandCursor
        }

        Keys.onPressed: event => {
          if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            clicked();
            event.accepted = true;
          }
        }

        contentItem: Item {
          Ui.Icon {
            anchors.centerIn: parent
            width: 16
            height: 16
            name: root.muteIcon
            tint: root.hasDevice ? Theme.foreground : Theme.mutedForeground
          }
        }

        background: Rectangle {
          radius: 17
          color: muteButton.down ? Theme.neutral : muteButton.hovered ? Qt.lighter(Theme.border, 1.15) : Theme.border
          border.width: muteButton.visualFocus ? 2 : 0
          border.color: Theme.primary
        }
      }

      Ui.Slider {
        Layout.fillWidth: true
        enabled: root.hasDevice
        value: root.hasDevice ? root.volume : 0
        accessibleName: root.sliderAccessibleName
        onMoved: root.volumeMoved(value)
      }

      Text {
        Layout.preferredWidth: 36
        color: root.hasDevice ? Theme.foreground : Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        horizontalAlignment: Text.AlignRight
        text: (root.hasDevice ? root.volumePercent : 0) + "%"
      }
    }
  }
}
