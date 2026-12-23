import QtQuick
import QtQuick.Controls as Controls
import "ui" as Ui

// Settings home page: the profile card, six tiles in two rows of three
// and the presentation picker. Tiles toggle live keys or navigate;
// the presentation choice applies to the next open.
Item {
  id: root

  width: parent.width
  implicitHeight: content.implicitHeight

  readonly property int pluginTotal: PluginHost.localPlugins.length
  readonly property int pluginEnabled: PluginHost.localPlugins.filter(
    item => item && PluginHost.isEnabled(item.id)).length

  Column {
    id: content

    width: parent.width
    spacing: 12

    ProfileCard {
      width: parent.width
      onActivated: SettingsPages.select("personalization")
    }

    Ui.PanelPill {
      label: qsTr("Personalize")
      iconName: "user"
      Accessible.name: qsTr("Open personalization")
      onClicked: SettingsPages.select("personalization")
    }

    Grid {
      width: parent.width
      columns: 3
      columnSpacing: 12
      rowSpacing: 12

      HomeTile {
        tileWidth: (parent.width - 24) / 3
        iconName: "layout-grid"
        title: qsTr("Widgets")
        subtitle: Config.widgetsEnabled ? qsTr("On the desktop") : qsTr("Hidden")
        on: Config.widgetsEnabled
        Accessible.name: qsTr("Toggle widgets")
        onClicked: Config.setKey(["widgets", "enabled"], !Config.widgetsEnabled)
      }

      HomeTile {
        tileWidth: (parent.width - 24) / 3
        iconName: "pin"
        title: qsTr("Widget sidebar")
        subtitle: Config.widgetSidebarEdge === "left" ? qsTr("Left") : qsTr("Right")
        on: false
        Accessible.name: qsTr("Open widget sidebar settings")
        onClicked: SettingsPages.select("widget-sidebar")
      }

      HomeTile {
        tileWidth: (parent.width - 24) / 3
        iconName: "zap"
        title: qsTr("Game mode")
        subtitle: GameMode.active ? qsTr("On") : qsTr("Off")
        on: GameMode.active
        Accessible.name: qsTr("Toggle game mode")
        onClicked: GameMode.toggle()
      }

      HomeTile {
        tileWidth: (parent.width - 24) / 3
        iconName: "panel-top"
        title: qsTr("Blur")
        subtitle: qsTr("Glass on the bar")
        on: Config.barBlur
        Accessible.name: qsTr("Toggle bar blur")
        onClicked: Config.setKey(["bar", "blur"], !Config.barBlur)
      }

      HomeTile {
        tileWidth: (parent.width - 24) / 3
        iconName: Notifications.dnd ? "bell-off" : "bell"
        title: qsTr("Notifications")
        subtitle: Notifications.dnd ? qsTr("On") : qsTr("Off")
        on: Notifications.dnd
        Accessible.name: qsTr("Toggle do not disturb")
        onClicked: Notifications.dnd = !Notifications.dnd
      }

      HomeTile {
        tileWidth: (parent.width - 24) / 3
        iconName: "package"
        title: qsTr("Plugins")
        subtitle: qsTr("%1 of %2 enabled").arg(root.pluginEnabled).arg(root.pluginTotal)
        on: false
        Accessible.name: qsTr("Open plugins")
        onClicked: SettingsPages.select("plugins")
      }
    }

    SettingsCard {
      width: parent.width
      title: qsTr("Open Settings as")

      SettingsRow {
        width: parent.width
        label: qsTr("Presentation")
        description: qsTr("Applies to the next open")

        Row {
          spacing: 8

          Ui.PanelPill {
            label: qsTr("Attached to the bar")
            accentBorder: Config.settingsPresentation !== "window"
            Accessible.name: qsTr("Open settings attached to the bar")
            onClicked: Config.setKey(["settings", "presentation"], "panel")
          }

          Ui.PanelPill {
            label: qsTr("Centered window")
            accentBorder: Config.settingsPresentation === "window"
            Accessible.name: qsTr("Open settings in a centered window")
            onClicked: Config.setKey(["settings", "presentation"], "window")
          }
        }
      }
    }
  }
}
