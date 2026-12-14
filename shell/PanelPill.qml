import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Controls.AbstractButton {
  id: pill

  property string iconName: ""
  property color iconTint: Theme.foreground
  property string label: ""
  property bool accentBorder: false

  leftPadding: label === "" ? 0 : 12
  rightPadding: label === "" ? 0 : 12
  topPadding: 0
  bottomPadding: 0
  implicitWidth: label === "" ? 30 : implicitContentWidth + leftPadding + rightPadding
  implicitHeight: 30
  focusPolicy: Qt.StrongFocus
  hoverEnabled: true
  Accessible.role: Accessible.Button
  Accessible.name: label

  HoverHandler {
    cursorShape: pill.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
  }

  Keys.onPressed: event => {
    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
      clicked();
      event.accepted = true;
    }
  }

  contentItem: RowLayout {
    spacing: 6

    Icon {
      visible: pill.iconName !== ""
      Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter
      name: pill.iconName
      tint: pill.iconTint
    }

    Text {
      visible: pill.label !== ""
      Layout.alignment: Qt.AlignVCenter
      color: Theme.foreground
      font.family: "Inter"
      font.pixelSize: 12
      font.weight: Font.Medium
      textFormat: Text.PlainText
      text: pill.label
      verticalAlignment: Text.AlignVCenter
    }
  }

  background: Rectangle {
    radius: height / 2
    color: pill.down ? Theme.neutral : pill.hovered ? Qt.tint(Theme.elevated, Qt.alpha(Theme.foreground, 0.1)) : Qt.tint(Theme.elevated, Qt.alpha(Theme.foreground, 0.05))
    border.width: pill.visualFocus ? 2 : 1
    border.color: pill.visualFocus || pill.accentBorder ? Theme.primary : Theme.border
  }
}
