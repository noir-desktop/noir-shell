import QtQuick
import Quickshell.Io
import "ui" as Ui

// Widget sidebar settings page: screen edge, keybind command and the
// docked widgets list. Undocking shares the sidebar drop code.
Item {
  id: root

  width: parent.width
  implicitHeight: content.implicitHeight

  readonly property string keybindCommand: "qs -c noir-shell ipc call sidebar toggle"
  property bool wlCopyFound: false

  function cardName(cardId: string): string {
    switch (cardId) {
    case "clock":
      return qsTr("Clock");
    case "weather":
      return qsTr("Weather");
    case "system":
      return qsTr("System metrics");
    case "calendar":
      return qsTr("Calendar");
    case "music":
      return qsTr("Music player");
    default: {
      const entry = PluginHost.entryFor(cardId);
      return entry ? entry.name : cardId;
    }
    }
  }

  Process {
    id: wlCopyProbe

    running: true
    command: ["sh", "-c", "command -v wl-copy"]
    onExited: exitCode => root.wlCopyFound = exitCode === 0
  }

  Process {
    id: copyRunner

    command: ["wl-copy", "-n", root.keybindCommand]
  }

  Column {
    id: content

    width: parent.width
    spacing: 12

    SettingsCard {
      width: parent.width
      title: qsTr("Behavior")

      SettingsRow {
        width: parent.width
        label: qsTr("Screen edge")
        description: qsTr("The panel slides in over windows and takes no space")

        Row {
          spacing: 6

          SettingsPill {
            label: qsTr("Left")
            selected: Config.widgetSidebarEdge === "left"
            Accessible.name: qsTr("Sidebar on the left")
            onClicked: Config.setKey(["widgets", "sidebar", "edge"], "left")
          }

          SettingsPill {
            label: qsTr("Right")
            selected: Config.widgetSidebarEdge !== "left"
            Accessible.name: qsTr("Sidebar on the right")
            onClicked: Config.setKey(["widgets", "sidebar", "edge"], "right")
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Keybind command")
        description: qsTr("Bind it in your compositor config to open and close the panel")

        Row {
          spacing: 8

          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: cmdText.implicitWidth + 16
            height: 28
            radius: 8
            color: Theme.border

            Text {
              id: cmdText

              anchors.centerIn: parent
              color: Theme.foreground
              font.family: "JetBrains Mono"
              font.pixelSize: 12
              text: root.keybindCommand
            }
          }

          SettingsPill {
            visible: root.wlCopyFound
            anchors.verticalCenter: parent.verticalCenter
            label: qsTr("Copy")
            iconName: "copy"
            Accessible.name: qsTr("Copy keybind command")
            onClicked: copyRunner.running = true
          }
        }
      }
    }

    SettingsCard {
      width: parent.width
      title: qsTr("Docked widgets")
      headerAction: Text {
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("%1 in the sidebar").arg(WidgetSidebar.externalShownIds.length)
      }

      Repeater {
        model: WidgetSidebar.externalShownIds

        delegate: SettingsRow {
          required property var modelData

          width: parent.width
          label: root.cardName(modelData)

          SettingsPill {
            label: qsTr("Move to desktop")
            Accessible.name: qsTr("Move %1 to desktop").arg(root.cardName(modelData))
            onClicked: WidgetSidebar.undock(modelData)
          }
        }
      }

      Text {
        visible: WidgetSidebar.externalShownIds.length === 0
        width: parent.width
        wrapMode: Text.WordWrap
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("No widgets in the sidebar yet.")
      }

      Text {
        width: parent.width
        wrapMode: Text.WordWrap
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("To dock a widget, drag its card to the edge in edit mode, or press D on a selected card.")
      }
    }
  }
}
