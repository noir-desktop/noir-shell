import QtQuick
import QtQuick.Layouts

ColumnLayout {
  id: card

  property string iconName: ""
  property color iconTint: Theme.mutedForeground
  property string message: ""
  property string actionLabel: ""
  property bool actionEnabled: true
  property bool accentBorder: false
  signal actionTriggered

  Layout.fillWidth: true
  spacing: 10

  Rectangle {
    Layout.fillWidth: true
    implicitHeight: stateRow.implicitHeight + 24
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    RowLayout {
      id: stateRow

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: 12
      spacing: 10

      Icon {
        visible: card.iconName !== ""
        Layout.alignment: Qt.AlignVCenter
        name: card.iconName
        tint: card.iconTint
      }

      Text {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 13
        wrapMode: Text.WordWrap
        text: card.message
      }
    }
  }

  PanelPill {
    visible: card.actionLabel !== ""
    enabled: card.actionEnabled
    opacity: card.actionEnabled ? 1 : 0.5
    label: card.actionLabel
    accentBorder: card.accentBorder
    onClicked: card.actionTriggered()
  }
}
