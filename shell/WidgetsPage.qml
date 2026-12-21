import QtQuick
import "ui" as Ui

// Widgets settings page: master toggle plus one toggle per desktop card.
// Writes through Config.setKey and restores persisted values on save failure.
Item {
  id: root

  property bool saveError: false
  property bool reloadError: !Config.configValid
  property bool pendingSave: false

  readonly property string activeError: root.saveError
    ? qsTr("Could not save the setting")
    : (root.reloadError ? qsTr("Config file has invalid values; showing active defaults") : "")

  width: parent.width
  implicitHeight: content.implicitHeight

  Connections {
    target: Config

    function onSettingsChanged(): void {
      root.reloadError = !Config.configValid;
      root.pendingSave = false;
    }

    function onSaveFailed(): void {
      root.pendingSave = false;
      root.saveError = true;
    }
  }

  Column {
    id: content

    width: parent.width
    spacing: 12

    SettingsCard {
      width: parent.width
      title: qsTr("Desktop widgets")

      SettingsRow {
        width: parent.width
        label: qsTr("Show widgets on the desktop")
        description: qsTr("Clock, weather and system cards above the wallpaper")
        errorText: root.activeError

        Ui.Toggle {
          id: masterToggle

          checked: Config.widgetsEnabled
          Accessible.name: qsTr("Show widgets on the desktop")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: {
            root.saveError = false;
            root.pendingSave = true;
            Config.setKey(["widgets", "enabled"], checked);
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Clock")
        description: Config.widgetsEnabled ? qsTr("Time and date card") : qsTr("Widgets are off")
        enabled: Config.widgetsEnabled
        opacity: enabled ? 1 : 0.45

        Ui.Toggle {
          id: clockToggle

          checked: Config.widgetClock
          enabled: Config.widgetsEnabled
          Accessible.name: qsTr("Clock")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: {
            root.saveError = false;
            root.pendingSave = true;
            Config.setKey(["widgets", "clock"], checked);
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Layout")
        description: Config.widgetsEnabled ? qsTr("Drag cards on the desktop") : qsTr("Widgets are off")
        enabled: Config.widgetsEnabled
        opacity: enabled ? 1 : 0.45

        Ui.PanelPill {
          id: editLayoutButton

          enabled: Config.widgetsEnabled
          iconName: "layout-grid"
          label: qsTr("Edit")
          Accessible.name: qsTr("Edit widget layout")
          onClicked: WidgetEditor.edit()
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Weather")
        description: Config.widgetsEnabled ? qsTr("Temperature and condition card") : qsTr("Widgets are off")
        enabled: Config.widgetsEnabled
        opacity: enabled ? 1 : 0.45

        Ui.Toggle {
          id: weatherToggle

          checked: Config.widgetWeather
          enabled: Config.widgetsEnabled
          Accessible.name: qsTr("Weather")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: {
            root.saveError = false;
            root.pendingSave = true;
            Config.setKey(["widgets", "weather"], checked);
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("System metrics")
        description: Config.widgetsEnabled ? qsTr("CPU, memory and disk card") : qsTr("Widgets are off")
        enabled: Config.widgetsEnabled
        opacity: enabled ? 1 : 0.45

        Ui.Toggle {
          id: systemToggle

          checked: Config.widgetSystem
          enabled: Config.widgetsEnabled
          Accessible.name: qsTr("System metrics")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: {
            root.saveError = false;
            root.pendingSave = true;
            Config.setKey(["widgets", "system"], checked);
          }
        }
      }
    }

    SettingsCard {
      width: parent.width
      title: qsTr("Plugin widgets")

      function addWidget(id: string, isEnabled: bool): void {
        if (Config.widgetsPlugins.indexOf(id) !== -1) {
          return;
        }
        if (!isEnabled) {
          PluginHost.setEnabled(id, true);
        }
        let n = Config.widgetsPlugins.length;
        if (Config.widgetClock) {
          n++;
        }
        if (Config.widgetWeather) {
          n++;
        }
        if (Config.widgetSystem) {
          n++;
        }
        root.saveError = false;
        root.pendingSave = true;
        Config.setKeys([
          { path: ["widgets", "plugins"], value: Config.widgetsPlugins.concat([id]) },
          { path: ["widgets", "layout", id, "monitor"], value: "" },
          { path: ["widgets", "layout", id, "x"], value: 32 },
          { path: ["widgets", "layout", id, "y"], value: 86 + n * 236 }
        ]);
      }

      function removeWidget(id: string): void {
        root.saveError = false;
        root.pendingSave = true;
        Config.setKey(["widgets", "plugins"], Config.widgetsPlugins.filter(name => name !== id));
      }

      SettingsRow {
        width: parent.width
        visible: PluginHost.allWidgetPlugins.length === 0
        label: qsTr("No widget plugins installed")
        description: qsTr("Plugins with the widgets surface show up here")
        enabled: Config.widgetsEnabled
        opacity: enabled ? 1 : 0.45
      }

      Repeater {
        model: PluginHost.allWidgetPlugins

        delegate: SettingsRow {
          required property var modelData

          readonly property bool onDesktop: Config.widgetsPlugins.indexOf(modelData.id) !== -1

          width: parent.width
          label: modelData.name
          description: !modelData.available ? (modelData.error || qsTr("Unavailable"))
            : !modelData.hasWidget ? qsTr("No widget component: the service needs a widgetComponent")
            : onDesktop ? qsTr("On the desktop") : qsTr("Not added")
          enabled: Config.widgetsEnabled && modelData.available && modelData.hasWidget
          opacity: enabled ? 1 : 0.45
          errorText: root.activeError

          Row {
            spacing: 8

            Ui.PanelPill {
              visible: modelData.settings !== null && modelData.settings !== undefined
              iconName: "settings-2"
              label: qsTr("Configure")
              Accessible.name: qsTr("Configure %1").arg(modelData.name)
              onClicked: SettingsPages.select("plugin-" + modelData.id)
            }

            Ui.PanelPill {
              visible: !onDesktop
              iconName: "plus"
              label: qsTr("Add")
              accentBorder: true
              Accessible.name: qsTr("Add %1 to the desktop").arg(modelData.name)
              onClicked: addWidget(modelData.id, modelData.enabled)
            }

            Ui.PanelPill {
              visible: onDesktop
              iconName: "minus"
              label: qsTr("Remove")
              Accessible.name: qsTr("Remove %1 from the desktop").arg(modelData.name)
              onClicked: removeWidget(modelData.id)
            }
          }
        }
      }
    }
  }
}
