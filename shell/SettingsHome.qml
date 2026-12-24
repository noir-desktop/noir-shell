import QtQuick
import "ui" as Ui

// Settings home page: the profile card with Personalize button, six
// quick-switch tiles in a card, Jump to shortcuts, and the presentation
// picker. Tiles toggle live keys or navigate; presentation applies next open.
Item {
  id: root

  width: parent.width
  implicitHeight: content.implicitHeight

  readonly property int pluginTotal: PluginHost.localPlugins.length
  readonly property int pluginEnabled: PluginHost.localPlugins.filter(
    item => item && PluginHost.isEnabled(item.id)).length
  readonly property string wallpaperName: {
    const path = Config.wallpaperPath;
    if (!path) {
      return qsTr("No wallpaper selected");
    }
    const slash = path.lastIndexOf("/");
    return slash !== -1 ? path.slice(slash + 1) : path;
  }
  readonly property int desktopWidgetCount: {
    let n = 0;
    if (Config.widgetClock) n++;
    if (Config.widgetWeather) n++;
    if (Config.widgetSystem) n++;
    if (Config.widgetCalendar) n++;
    if (Config.widgetMusic) n++;
    n += Config.widgetsPlugins.length;
    return Math.max(0, n - WidgetSidebar.externalShownIds.length);
  }

  Column {
    id: content

    width: parent.width
    spacing: 12

    ProfileCard {
      width: parent.width
      onActivated: SettingsPages.select("personalization")
      actionItem: Ui.Button {
        label: qsTr("Personalize")
        accessibleName: qsTr("Open personalization")
        onClicked: SettingsPages.select("personalization")
      }
    }

    Ui.Card {
      width: parent.width
      title: qsTr("Quick switches")

      Grid {
        width: parent.width
        columns: 3
        columnSpacing: 8
        rowSpacing: 8

        HomeTile {
          tileWidth: (parent.width - 16) / 3
          iconName: "layout-grid"
          title: qsTr("Widgets")
          subtitle: Config.widgetsEnabled ? qsTr("On the desktop") : qsTr("Hidden")
          on: Config.widgetsEnabled
          Accessible.name: qsTr("Toggle widgets")
          onClicked: Config.setKey(["widgets", "enabled"], !Config.widgetsEnabled)
        }

        HomeTile {
          tileWidth: (parent.width - 16) / 3
          iconName: Config.widgetSidebarEdge === "left" ? "panel-left" : "panel-right"
          title: qsTr("Widget sidebar")
          subtitle: Config.widgetSidebarEdge === "left" ? qsTr("Left edge") : qsTr("Right edge")
          on: false
          Accessible.name: qsTr("Open widget sidebar settings")
          onClicked: SettingsPages.select("widget-sidebar")
        }

        HomeTile {
          tileWidth: (parent.width - 16) / 3
          iconName: "zap"
          title: qsTr("Game mode")
          subtitle: GameMode.active ? qsTr("On") : qsTr("Off")
          on: GameMode.active
          Accessible.name: qsTr("Toggle game mode")
          onClicked: GameMode.toggle()
        }

        HomeTile {
          tileWidth: (parent.width - 16) / 3
          iconName: "panel-top"
          title: qsTr("Blur")
          subtitle: qsTr("Glass on the shell")
          on: Config.barBlur
          Accessible.name: qsTr("Toggle shell blur")
          onClicked: Config.setKey(["bar", "blur"], !Config.barBlur)
        }

        HomeTile {
          tileWidth: (parent.width - 16) / 3
          iconName: Notifications.dnd ? "bell-off" : "bell"
          title: qsTr("Do not disturb")
          subtitle: Notifications.dnd ? qsTr("On") : qsTr("Off")
          on: Notifications.dnd
          Accessible.name: qsTr("Toggle do not disturb")
          onClicked: Notifications.dnd = !Notifications.dnd
        }

        HomeTile {
          tileWidth: (parent.width - 16) / 3
          iconName: "package"
          title: qsTr("Plugins")
          subtitle: qsTr("%1 of %2 enabled").arg(root.pluginEnabled).arg(root.pluginTotal)
          on: false
          showChevron: true
          Accessible.name: qsTr("Open plugins")
          onClicked: SettingsPages.select("plugins")
        }
      }
    }

    Ui.Card {
      width: parent.width
      title: qsTr("Jump to")

      Ui.Row {
        width: parent.width
        label: qsTr("Wallpaper")
        description: root.wallpaperName

        Ui.Button {
          label: qsTr("Choose")
          accessibleName: qsTr("Choose wallpaper")
          onClicked: {
            Wallpaper.openPicker();
            SettingsPages.close();
          }
        }
      }

      Ui.Row {
        width: parent.width
        label: qsTr("Desktop widgets")
        description: qsTr("%1 on the desktop, %2 in the sidebar")
          .arg(root.desktopWidgetCount)
          .arg(WidgetSidebar.externalShownIds.length)

        Ui.Button {
          label: qsTr("Edit layout")
          accessibleName: qsTr("Edit widget layout")
          onClicked: {
            WidgetEditor.edit();
            SettingsPages.close();
          }
        }
      }

      Ui.Row {
        width: parent.width
        label: qsTr("Theme")
        description: qsTr("Colors, glass and blur")

        Ui.Button {
          label: qsTr("Open")
          accessibleName: qsTr("Open theme settings")
          onClicked: SettingsPages.select("theme")
        }
      }
    }

    Ui.Card {
      width: parent.width
      title: qsTr("Open Settings as")

      Ui.Row {
        width: parent.width
        label: qsTr("Presentation")
        description: qsTr("Applies to the next open")

        Row {
          spacing: 8

          Ui.Button {
            label: qsTr("Attached to the bar")
            variant: (Config.settingsPresentation !== "window") ? "selected" : "default"
            accessibleName: qsTr("Open settings attached to the bar")
            onClicked: {
              Config.setKey(["settings", "presentation"], "panel");
              SettingsPages.switchPresentation("panel");
            }
          }

          Ui.Button {
            label: qsTr("Centered window")
            variant: (Config.settingsPresentation === "window") ? "selected" : "default"
            accessibleName: qsTr("Open settings in a centered window")
            onClicked: {
              Config.setKey(["settings", "presentation"], "window");
              SettingsPages.switchPresentation("window");
            }
          }
        }
      }
    }
  }
}
