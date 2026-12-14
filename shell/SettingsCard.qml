import QtQuick

// Paper settings card: an elevated surface with 12 px vertical and 16 px
// horizontal padding, a 16 px title and a default column of rows.
Item {
  id: root

  property string title: ""
  default property alias rows: body.data

  width: parent.width
  implicitHeight: frame.implicitHeight

  Rectangle {
    id: frame

    width: root.width
    implicitHeight: content.implicitHeight + 24
    color: Theme.elevated
    radius: 12

    Column {
      id: content

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.leftMargin: 16
      anchors.rightMargin: 16
      anchors.topMargin: 12
      anchors.bottomMargin: 12
      spacing: 8

      Text {
        width: parent.width
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 16
        font.weight: Font.DemiBold
        text: root.title
      }

      Column {
        id: body

        width: parent.width
      }
    }
  }
}
