import QtQuick

// Paper settings card: an elevated surface with 12 px vertical and 16 px
// horizontal padding, a 16 px title and a default column of rows.
Item {
  id: root

  property string title: ""
  property alias headerAction: headerSlot.data
  default property alias rows: body.data

  width: parent.width
  implicitHeight: frame.implicitHeight

  Rectangle {
    id: frame

    width: root.width
    implicitHeight: content.implicitHeight + 32
    color: Theme.surface
    radius: 16

    Column {
      id: content

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.leftMargin: 16
      anchors.rightMargin: 16
      anchors.topMargin: 16
      anchors.bottomMargin: 16
      spacing: 8

      Item {
        width: parent.width
        height: Math.max(titleText.implicitHeight, headerSlot.childrenRect.height)

        Text {
          id: titleText

          anchors.left: parent.left
          anchors.right: headerSlot.left
          anchors.rightMargin: headerSlot.children.length > 0 ? 8 : 0
          anchors.verticalCenter: parent.verticalCenter
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 18
          font.weight: Font.DemiBold
          text: root.title
          elide: Text.ElideRight
        }

        Row {
          id: headerSlot

          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          spacing: 8
        }
      }

      Column {
        id: body

        width: parent.width
        spacing: 8
      }
    }
  }
}
