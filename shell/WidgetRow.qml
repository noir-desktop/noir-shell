import QtQuick
import QtQuick.Controls as Controls
import "ui" as Ui

// One widget row: icon slot, name, description, source chip, gear button
// and toggle. The gear opens the config window for the card and stays
// dimmed while the card is off.
Item {
  id: row

  property string iconName: ""
  property string title: ""
  property string description: ""
  property string sourceLabel: ""
  property bool cardOn: false
  property bool toggleChecked: false
  property bool toggleEnabled: true
  property string accessibleName: ""

  signal toggleChanged(bool checked)
  signal gearClicked

  width: parent.width
  implicitHeight: rowFrame.implicitHeight

  Rectangle {
    id: rowFrame

    width: parent.width
    implicitHeight: Math.max(52, line.implicitHeight + 12)
    radius: 12
    color: Theme.elevated

    Row {
      id: line

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.leftMargin: 12
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      spacing: 8

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 32
        height: 32
        radius: 16
        color: Theme.border

        Ui.Icon {
          anchors.centerIn: parent
          width: 18
          height: 18
          name: row.iconName
          tint: Theme.mutedForeground
        }
      }

    Column {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - 32 - chip.width - gearButton.width - toggleSlot.width - line.spacing * 4
      spacing: 2

      Text {
        width: parent.width
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 14
        font.weight: Font.Medium
        text: row.title
        elide: Text.ElideRight
      }

      Text {
        visible: row.description !== ""
        width: parent.width
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: row.description
        elide: Text.ElideRight
      }
    }

      Text {
        id: chip

        anchors.verticalCenter: parent.verticalCenter
        color: row.sourceLabel === qsTr("Plugin") ? Theme.tertiary : Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        font.weight: Font.Medium
        text: row.sourceLabel
      }

    Controls.AbstractButton {
      id: gearButton

      anchors.verticalCenter: parent.verticalCenter
      width: 28
      height: 28
      enabled: row.cardOn
      opacity: row.cardOn ? 1 : 0.4
      focusPolicy: row.cardOn ? Qt.StrongFocus : Qt.NoFocus
      hoverEnabled: row.cardOn
      Accessible.role: Accessible.Button
      Accessible.name: qsTr("Configure %1").arg(row.title)
      onClicked: row.gearClicked()

      HoverHandler {
        cursorShape: row.cardOn ? Qt.PointingHandCursor : Qt.ArrowCursor
      }

      background: Rectangle {
        radius: 14
        color: gearButton.hovered && gearButton.enabled ? Qt.alpha(Theme.foreground, 0.08) : "transparent"

        Rectangle {
          anchors.fill: parent
          color: "transparent"
          radius: 14
          border.width: 2
          border.color: Theme.primary
          visible: gearButton.visualFocus
        }
      }

      contentItem: Item {
        Ui.Icon {
          anchors.centerIn: parent
          width: 16
          height: 16
          name: "settings"
          tint: Theme.mutedForeground
        }
      }
    }

    Item {
      id: toggleSlot

      anchors.verticalCenter: parent.verticalCenter
      width: 36
      height: 24

      Ui.Toggle {
        anchors.centerIn: parent
        checked: row.toggleChecked
        enabled: row.toggleEnabled
        Accessible.name: row.accessibleName !== "" ? row.accessibleName : row.title
        onToggled: row.toggleChanged(checked)
      }
    }
    }
  }
}
