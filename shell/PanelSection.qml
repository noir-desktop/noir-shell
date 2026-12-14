import QtQuick
import QtQuick.Layouts

Rectangle {
  id: section

  required property string title
  default property alias sectionContent: content.data

  Layout.fillWidth: true
  implicitHeight: content.implicitHeight + 20
  radius: 12
  color: Theme.elevated
  border.width: 1
  border.color: Theme.border
  Accessible.role: Accessible.Grouping
  Accessible.name: title

  ColumnLayout {
    id: content

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: 10
    spacing: 8

    Text {
      Layout.fillWidth: true
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      font.weight: Font.Medium
      text: section.title
      Accessible.role: Accessible.Heading
    }
  }
}
