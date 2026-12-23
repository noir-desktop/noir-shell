import QtQuick
import QtQuick.Controls as Controls
import "ui" as Ui

// Paper pill button/chip for Settings and Config windows: surface-border
// fill when unselected, accent-primary-soft fill with accent-primary text
// when selected, and solid accent-primary fill for primary actions (Done).
// No resting border; only keyboard visualFocus draws a 2 px focus ring.
Controls.AbstractButton {
  id: pill

  property string iconName: ""
  property string label: ""
  property bool selected: false
  property bool primary: false

  readonly property color fgColor: pill.primary
    ? Theme.onPrimary
    : (pill.selected ? Theme.primary : Theme.foreground)

  leftPadding: label === "" ? 0 : 12
  rightPadding: label === "" ? 0 : 12
  topPadding: 0
  bottomPadding: 0
  implicitWidth: label === "" ? (pill.primary ? 32 : 28) : implicitContentWidth + leftPadding + rightPadding
  implicitHeight: pill.primary ? 32 : 28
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

  contentItem: Row {
    spacing: 6

    Ui.Icon {
      visible: pill.iconName !== ""
      anchors.verticalCenter: parent.verticalCenter
      width: 14
      height: 14
      name: pill.iconName
      tint: pill.fgColor
    }

    Text {
      visible: pill.label !== ""
      anchors.verticalCenter: parent.verticalCenter
      color: pill.fgColor
      font.family: "Inter"
      font.pixelSize: pill.primary ? 13 : 12
      font.weight: pill.primary ? Font.DemiBold : Font.Medium
      textFormat: Text.PlainText
      text: pill.label
      verticalAlignment: Text.AlignVCenter
    }
  }

  background: Rectangle {
    radius: height / 2
    color: {
      if (pill.primary) {
        return pill.down ? Qt.darker(Theme.primary, 1.1)
          : pill.hovered ? Qt.lighter(Theme.primary, 1.08)
          : Theme.primary;
      }
      if (pill.selected) {
        return pill.hovered ? Qt.alpha(Theme.primary, 0.22) : Qt.alpha(Theme.primary, 0.15);
      }
      return pill.down ? Theme.elevated
        : pill.hovered ? Qt.tint(Theme.border, Qt.alpha(Theme.foreground, 0.08))
        : Theme.border;
    }
    border.width: pill.visualFocus ? 2 : 0
    border.color: Theme.primary

    Behavior on color {
      Ui.EaseColor {
        kind: "hover"
        surface: "popover"
      }
    }
  }
}
