import QtQuick
import QtQuick.Controls as Controls
import "ui" as Ui

// Segmented row of option chips: exactly one value is active. Emits
// picked(value); the caller writes it and the active chip follows
// currentValue. Shared by the Bar and Personalization settings pages.
Row {
  id: seg

  required property var options
  required property string currentValue
  required property string accessibleName
  property bool controlEnabled: true
  signal picked(string value)

  spacing: 4
  enabled: controlEnabled
  opacity: controlEnabled ? 1 : 0.45

  Repeater {
    model: seg.options

    Controls.AbstractButton {
      id: segBtn

      required property var modelData
      readonly property bool selected: modelData.value === seg.currentValue

      implicitHeight: 30
      leftPadding: 12
      rightPadding: 12
      checkable: true
      checked: selected
      focusPolicy: Qt.StrongFocus
      Accessible.role: Accessible.RadioButton
      Accessible.name: seg.accessibleName + ": " + modelData.label
      Accessible.checked: selected

      onClicked: seg.picked(modelData.value)

      HoverHandler {
        cursorShape: seg.controlEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      }

      Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
          seg.picked(modelData.value);
          event.accepted = true;
        }
      }

      background: Rectangle {
        radius: Ui.Tokens.radiusPill
        color: segBtn.selected ? Qt.alpha(Theme.primary, 0.16) : (segBtn.hovered ? Theme.elevated : Theme.surface)
        border.width: segBtn.visualFocus ? 2 : 1
        border.color: segBtn.visualFocus ? Theme.primary : (segBtn.selected ? Theme.primary : Theme.border)
      }

      contentItem: Text {
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: segBtn.selected ? Theme.primary : Theme.foreground
        font.family: "Inter"
        font.pixelSize: 12
        font.weight: segBtn.selected ? Font.DemiBold : Font.Normal
        text: modelData.label
      }
    }
  }
}
