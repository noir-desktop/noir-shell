import QtQuick
import "ui" as Ui

// Paper settings row: at least 48 px high, optional 32 px icon slot on the
// left, the label with an optional description and the control slotted at
// the right. An optional error line shows underneath the row.
Item {
  id: root

  property string iconName: ""
  property string label: ""
  property string description: ""
  property bool descriptionMono: false
  property string errorText: ""
  default property alias control: slot.data

  width: parent.width
  implicitHeight: body.implicitHeight

  Rectangle {
    id: rowFrame

    width: parent.width
    implicitHeight: body.implicitHeight
    radius: 12
    color: Theme.elevated

    Column {
      id: body

      width: parent.width
      spacing: 4

      Item {
        id: line

        width: parent.width
        height: Math.max(48, labels.implicitHeight, slot.height)

        Rectangle {
          id: iconSlot

          visible: root.iconName !== ""
          anchors.left: parent.left
          anchors.leftMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          width: 32
          height: 32
          radius: 16
          color: Theme.border

          Ui.Icon {
            anchors.centerIn: parent
            width: 18
            height: 18
            name: root.iconName
            tint: Theme.mutedForeground
          }
        }

        Column {
          id: labels

          anchors.left: root.iconName !== "" ? iconSlot.right : parent.left
          anchors.leftMargin: root.iconName !== "" ? 8 : 12
          anchors.right: slot.left
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2

          Text {
            width: parent.width
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.Medium
            text: root.label
            elide: Text.ElideRight
          }

          Text {
            visible: root.description !== ""
            width: parent.width
            color: Theme.mutedForeground
            font.family: root.descriptionMono ? "JetBrains Mono" : "Inter"
            font.pixelSize: 12
            text: root.description
            elide: Text.ElideRight
          }
        }

        Item {
          id: slot

          anchors.right: parent.right
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          width: childrenRect.width
          height: childrenRect.height
        }
      }

      Text {
        visible: root.errorText !== ""
        width: parent.width
        leftPadding: 12
        rightPadding: 12
        bottomPadding: 8
        color: Theme.destructive
        font.family: "Inter"
        font.pixelSize: 12
        text: root.errorText
      }
    }
  }
}
