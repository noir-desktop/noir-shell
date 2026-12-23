import QtQuick
import "ui" as Ui

// Widget sidebar settings page: screen edge, keybind and the
// docked widgets list. Undocking shares the sidebar drop code.
Item {
  id: root

  width: parent.width
  implicitHeight: content.implicitHeight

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

  function cardIcon(cardId: string): string {
    switch (cardId) {
    case "clock":
      return "history";
    case "weather":
      return "cloud-sun";
    case "system":
      return "cpu";
    case "calendar":
      return "clipboard";
    case "music":
      return "music";
    default: {
      const entry = PluginHost.entryFor(cardId);
      return entry && entry.icon ? entry.icon : "package";
    }
    }
  }

  Column {
    id: content

    width: parent.width
    spacing: 12

    Ui.Card {
      width: parent.width
      title: qsTr("Behavior")

      Ui.Row {
        width: parent.width
        label: qsTr("Screen edge")
        description: qsTr("The panel slides in over windows and takes no space")

        Row {
          spacing: 6

          Ui.Button {
            label: qsTr("Left")
            variant: (Config.widgetSidebarEdge === "left") ? "selected" : "default"
            accessibleName: qsTr("Sidebar on the left")
            onClicked: Config.setKey(["widgets", "sidebar", "edge"], "left")
          }

          Ui.Button {
            label: qsTr("Right")
            variant: (Config.widgetSidebarEdge !== "left") ? "selected" : "default"
            accessibleName: qsTr("Sidebar on the right")
            onClicked: Config.setKey(["widgets", "sidebar", "edge"], "right")
          }
        }
      }

      Ui.Row {
        width: parent.width
        label: qsTr("Keybind")
        description: qsTr("Shortcut to toggle the widget sidebar")

        KeybindControl {
          value: Config.widgetSidebarKeybind
          ownActions: ["spawn qs -c noir-shell ipc call sidebar toggle"]
          onCommitted: v => Config.setKey(["widgets", "sidebar", "keybind"], v)
        }
      }
    }

    Ui.Card {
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

        delegate: Ui.Row {
          required property var modelData

          width: parent.width
          iconName: root.cardIcon(modelData)
          label: root.cardName(modelData)

          Ui.Button {
            label: qsTr("Move to desktop")
            accessibleName: qsTr("Move %1 to desktop").arg(root.cardName(modelData))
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
