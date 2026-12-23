import QtQuick
import "ui" as Ui

// Widget sidebar settings page. Task 3 registers it with only the screen
// edge row; the docked list and keybind command arrive with the next pass.
Item {
  id: root

  width: parent.width
  implicitHeight: content.implicitHeight

  Column {
    id: content

    width: parent.width
    spacing: 12

    SettingsCard {
      width: parent.width
      title: qsTr("Widget sidebar")

      SettingsRow {
        width: parent.width
        label: qsTr("Screen edge")
        description: qsTr("Screen edge the sidebar slides from")

        Row {
          spacing: 8

          Ui.PanelPill {
            label: qsTr("Right")
            accentBorder: Config.widgetSidebarEdge !== "left"
            Accessible.name: qsTr("Sidebar on the right")
            onClicked: Config.setKey(["widgets", "sidebar", "edge"], "right")
          }

          Ui.PanelPill {
            label: qsTr("Left")
            accentBorder: Config.widgetSidebarEdge === "left"
            Accessible.name: qsTr("Sidebar on the left")
            onClicked: Config.setKey(["widgets", "sidebar", "edge"], "left")
          }
        }
      }
    }
  }
}
