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
  }
}
