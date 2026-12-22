import QtQuick
import QtQuick.Controls as Controls
import "ui" as Ui

Controls.AbstractButton {
  id: pill

  property string label: ""
  property bool selected: false
  property int textAlignment: Text.AlignHCenter
  property string iconName: ""

  implicitWidth: 52
  implicitHeight: 28
  hoverEnabled: true
  focusPolicy: Qt.StrongFocus
  Keys.onReturnPressed: clicked()
  Keys.onEnterPressed: clicked()

  HoverHandler {
    cursorShape: Qt.PointingHandCursor
  }

  contentItem: Item {
    Ui.Icon {
      visible: pill.iconName !== ""
      anchors.left: parent.left
      anchors.leftMargin: 8
      anchors.verticalCenter: parent.verticalCenter
      width: 14
      height: 14
      name: pill.iconName
      tint: pill.selected ? Theme.background : Theme.mutedForeground
    }

    Text {
      anchors.fill: parent
      anchors.leftMargin: pill.iconName !== "" ? 26 : 8
      anchors.rightMargin: 8
      horizontalAlignment: pill.textAlignment
      verticalAlignment: Text.AlignVCenter
      color: pill.selected ? Theme.background : Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      font.weight: Font.Medium
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: pill.label
    }
  }

  background: Rectangle {
    radius: 8
    color: pill.selected ? Theme.primary : pill.hovered ? Theme.elevated : "transparent"
    border.width: pill.visualFocus ? 2 : 0
    border.color: Theme.primary
  }
}
