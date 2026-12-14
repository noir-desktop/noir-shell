import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

ColumnLayout {
  id: root

  property string iconName: ""
  property color iconTint: Theme.mutedForeground
  property bool spinning: false
  property string message: ""
  property string detail: ""
  property string actionLabel: ""
  property bool actionEnabled: true
  property bool emphasizeAction: false
  signal actionTriggered

  Layout.fillWidth: true
  spacing: 8

  Rectangle {
    Layout.fillWidth: true
    implicitHeight: Math.max(48, stateContent.implicitHeight + 16)
    radius: 12
    color: Theme.elevated

    Accessible.role: Accessible.StaticText
    Accessible.name: root.message
    Accessible.description: root.detail

    RowLayout {
      id: stateContent

      anchors.fill: parent
      anchors.margins: 8
      anchors.leftMargin: 12
      anchors.rightMargin: 12
      spacing: 10

      Icon {
        id: stateIcon

        visible: root.iconName !== ""
        name: root.iconName
        tint: root.iconTint

        NumberAnimation {
          target: stateIcon
          property: "rotation"
          from: 0
          to: 360
          duration: 900
          loops: Animation.Infinite
          running: root.spinning && root.visible && Motion.speed("panel") !== 0
        }
      }

      ColumnLayout {
        Layout.fillWidth: true
        spacing: 2

        Text {
          Layout.fillWidth: true
          wrapMode: Text.Wrap
          textFormat: Text.PlainText
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 13
          font.weight: Font.Medium
          text: root.message
          Accessible.ignored: true
        }

        Text {
          visible: root.detail !== ""
          Layout.fillWidth: true
          wrapMode: Text.Wrap
          textFormat: Text.PlainText
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: root.detail
          Accessible.ignored: true
        }
      }
    }
  }

  Controls.Button {
    id: stateButton

    visible: root.actionLabel !== ""
    enabled: root.actionEnabled
    text: root.actionLabel
    implicitHeight: 28
    leftPadding: 10
    rightPadding: 10
    hoverEnabled: true
    opacity: enabled ? 1 : 0.5
    Accessible.name: text
    onClicked: root.actionTriggered()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()

    HoverHandler {
      cursorShape: stateButton.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    contentItem: Text {
      text: stateButton.text
      textFormat: Text.PlainText
      verticalAlignment: Text.AlignVCenter
      color: Theme.foreground
      font.family: "Inter"
      font.pixelSize: 12
    }

    background: Rectangle {
      radius: stateButton.height / 2
      color: stateButton.hovered || stateButton.down ? Theme.border : Theme.elevated
      border.width: stateButton.visualFocus ? 2 : root.emphasizeAction ? 1 : 0
      border.color: stateButton.visualFocus ? Theme.foreground : Theme.primary
    }
  }
}
