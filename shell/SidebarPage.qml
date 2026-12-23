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

      SettingsRow {
        width: parent.width
        label: qsTr("Keybind command")
        description: root.keybindCommand
        descriptionMono: true

        Ui.PanelPill {
          visible: root.wlCopyFound
          label: qsTr("Copy")
          iconName: "copy"
          Accessible.name: qsTr("Copy keybind command")
          onClicked: copyRunner.running = true
        }
      }
    }

    SettingsCard {
      width: parent.width
      title: qsTr("Docked widgets")

      Repeater {
        model: WidgetSidebar.externalShownIds

        delegate: SettingsRow {
          required property var modelData

          width: parent.width
          label: root.cardName(modelData)

          Ui.PanelPill {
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
        text: qsTr("Drag a card to the sidebar edge in Edit mode to dock it.")
      }
    }
  }
}
