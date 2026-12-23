import QtQuick
import QtQuick.Controls as Controls
import "ui" as Ui

// One installed plugin row: icon slot, name with mono version,
// description, surface chips, gear button and toggle. The gear opens
// the config window and stays dimmed without settings or widget,
// or while the plugin is disabled.
Item {
  id: row

  property string pluginId: ""
  property string iconName: "package"
  property string title: ""
  property string version: ""
  property string description: ""
  property var surfaces: []
  property bool available: true
  property bool pluginEnabled: false
  property bool configurable: false
  property bool toggleChecked: false
  property bool toggleEnabled: true
  property string errorText: ""

  signal toggleChanged(bool checked)
  signal gearClicked

  width: parent.width
  implicitHeight: rowFrame.implicitHeight

  readonly property bool gearOn: row.configurable && row.pluginEnabled

  Rectangle {
    id: rowFrame

    width: parent.width
    implicitHeight: body.implicitHeight + 12
    radius: 12
    color: Theme.elevated

    Column {
      id: body

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.leftMargin: 12
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      spacing: 4

      Row {
        width: parent.width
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
        width: parent.width - 32 - chipsRow.width - (gearButton.visible ? gearButton.width : 0) - toggleSlot.width - parent.spacing * (gearButton.visible ? 4 : 3)
        spacing: 2

        Row {
          width: parent.width
          spacing: 6

          Text {
            width: Math.min(implicitWidth, Math.max(0, parent.width - versionLabel.implicitWidth - parent.spacing))
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.Medium
            text: row.title
            elide: Text.ElideRight
          }

          Text {
            id: versionLabel

            anchors.bottom: parent.bottom
            color: Theme.mutedForeground
            font.family: "JetBrains Mono"
            font.pixelSize: 12
            text: row.version
            visible: row.version !== ""
          }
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

      Row {
        id: chipsRow

        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Repeater {
          model: row.available ? row.surfaces : []

          Rectangle {
            required property string modelData

            width: badgeLabel.implicitWidth + 12
            height: badgeLabel.implicitHeight + 4
            radius: 999
            color: Theme.border

            Text {
              id: badgeLabel

              anchors.centerIn: parent
              color: Theme.mutedForeground
              font.family: "Inter"
              font.pixelSize: 12
              text: parent.modelData === "bar" ? qsTr("Bar")
                : parent.modelData === "launcher" ? qsTr("Launcher") : qsTr("Widget")
            }
          }
        }
      }

      Controls.AbstractButton {
        id: gearButton

        visible: row.configurable
        anchors.verticalCenter: parent.verticalCenter
        width: 28
        height: 28
        enabled: row.gearOn
        opacity: row.gearOn ? 1 : 0.4
        focusPolicy: row.gearOn ? Qt.StrongFocus : Qt.NoFocus
        hoverEnabled: row.gearOn
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Configure %1").arg(row.title)
        onClicked: row.gearClicked()

        HoverHandler {
          cursorShape: row.gearOn ? Qt.PointingHandCursor : Qt.ArrowCursor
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
          Accessible.name: qsTr("%1 plugin").arg(row.title)
          onToggled: row.toggleChanged(checked)
        }
      }
    }

    Text {
      visible: row.errorText !== ""
      width: parent.width
      color: Theme.destructive
      font.family: "Inter"
      font.pixelSize: 12
      text: row.errorText
    }
    }
  }
}
