import QtQuick
import QtQuick.Controls as Controls
import Qt5Compat.GraphicalEffects
import "lib/widgets.js" as WidgetsLogic
import "lib/widgetsidebar.js" as SidebarLogic
import "ui" as Ui

// Widgets settings page: one list for every widget, built-in or plugin.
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

  // Every widget in one list, built-in or plugin: the toggles above
  // show or hide the built-in cards, the rows below add plugin
  // widgets to the desktop and remove them again.
  function addWidget(id: string, isEnabled: bool): void {
    if (Config.widgetsPlugins.indexOf(id) !== -1) {
      return;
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
    if (Config.widgetCalendar) {
      n++;
    }
    if (Config.widgetMusic) {
      n++;
    }
    root.saveError = false;
    root.pendingSave = true;
    const entries = [
      { path: ["widgets", "plugins"], value: Config.widgetsPlugins.concat([id]) },
      { path: ["widgets", "layout", id, "monitor"], value: "" },
      { path: ["widgets", "layout", id, "x"], value: 32 },
      { path: ["widgets", "layout", id, "y"], value: 86 + n * 236 }
    ];
    if (!isEnabled) {
      entries.push({ path: ["plugins", "enabled", id], value: true });
    }
    Config.setKeys(entries);
  }

  function removeWidget(id: string): void {
    root.saveError = false;
    root.pendingSave = true;
    Config.setKey(["widgets", "plugins"], Config.widgetsPlugins.filter(name => name !== id));
  }

  function isDocked(id: string): bool {
    const layout = Config.widgetLayout[id];
    return layout !== undefined && layout.docked === true;
  }

  function setDocked(id: string, docked: bool): void {
    root.saveError = false;
    root.pendingSave = true;
    if (!docked) {
      Config.setKey(["widgets", "layout", id, "docked"], false);
      return;
    }
    const ids = WidgetsLogic.CARD_IDS.slice();
    const plugins = Config.widgetsPlugins || [];
    for (let i = 0; i < plugins.length; i++) {
      ids.push(plugins[i]);
    }
    const order = SidebarLogic.nextDockOrder(ids, Config.widgetLayout);
    Config.setKeys([
      { path: ["widgets", "layout", id, "docked"], value: true },
      { path: ["widgets", "layout", id, "dock_order"], value: order }
    ]);
  }

  Column {
    id: content

    width: parent.width
    spacing: 12

    SettingsCard {
      width: parent.width
      title: qsTr("Desktop widgets")
      headerAction: Controls.AbstractButton {
        id: editLayoutButton

        readonly property bool editing: WidgetEditor.active

        enabled: Config.widgetsEnabled
        opacity: enabled ? 1 : 0.45
        leftPadding: 12
        rightPadding: 12
        implicitWidth: implicitContentWidth + leftPadding + rightPadding
        implicitHeight: 30
        focusPolicy: Qt.StrongFocus
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: editing ? qsTr("Done editing widgets") : qsTr("Edit widget layout")

        HoverHandler {
          cursorShape: editLayoutButton.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        }

        Keys.onPressed: event => {
          if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            clicked();
            event.accepted = true;
          }
        }

        contentItem: Row {
          spacing: 6

          Item {
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16

            Image {
              id: pencilSource

              anchors.fill: parent
              fillMode: Image.PreserveAspectFit
              sourceSize.width: 16
              sourceSize.height: 16
              smooth: true
              source: Qt.resolvedUrl("icons/pencil.svg")
              visible: false
            }

            Rectangle {
              id: pencilTint

              anchors.fill: parent
              color: Theme.foreground
              visible: false
            }

            OpacityMask {
              anchors.fill: parent
              source: pencilTint
              maskSource: pencilSource
              visible: !editLayoutButton.editing && pencilSource.status === Image.Ready
            }

            Ui.Icon {
              anchors.fill: parent
              name: "check"
              tint: Theme.foreground
              visible: editLayoutButton.editing
            }
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 12
            font.weight: Font.Medium
            textFormat: Text.PlainText
            text: editLayoutButton.editing ? qsTr("Done") : qsTr("Edit")
          }
        }

        background: Rectangle {
          radius: Ui.Tokens.radiusPill
          color: editLayoutButton.down ? Theme.neutral
            : editLayoutButton.hovered ? Qt.tint(Theme.elevated, Qt.alpha(Theme.foreground, 0.1))
            : Qt.tint(Theme.elevated, Qt.alpha(Theme.foreground, 0.05))
          border.width: editLayoutButton.visualFocus ? 2 : 1
          border.color: editLayoutButton.visualFocus || editLayoutButton.editing ? Theme.primary : Theme.border
        }

        onClicked: editLayoutButton.editing ? WidgetEditor.done() : WidgetEditor.edit()
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Show widgets on the desktop")
        description: qsTr("Clock, weather, system, calendar and music cards above the wallpaper")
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

      SettingsRow {
        width: parent.width
        label: qsTr("Calendar")
        description: Config.widgetsEnabled ? qsTr("Current month card") : qsTr("Widgets are off")
        enabled: Config.widgetsEnabled
        opacity: enabled ? 1 : 0.45

        Ui.Toggle {
          id: calendarToggle

          checked: Config.widgetCalendar
          enabled: Config.widgetsEnabled
          Accessible.name: qsTr("Calendar")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: {
            root.saveError = false;
            root.pendingSave = true;
            Config.setKey(["widgets", "calendar"], checked);
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Music player")
        description: Config.widgetsEnabled ? qsTr("Now playing card with clickable controls") : qsTr("Widgets are off")
        enabled: Config.widgetsEnabled
        opacity: enabled ? 1 : 0.45

        Ui.Toggle {
          id: musicToggle

          checked: Config.widgetMusic
          enabled: Config.widgetsEnabled
          Accessible.name: qsTr("Music player")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: {
            root.saveError = false;
            root.pendingSave = true;
            Config.setKey(["widgets", "music"], checked);
          }
        }
      }

      Repeater {
        model: PluginHost.allWidgetPlugins

        delegate: SettingsRow {
          required property var modelData

          readonly property bool onDesktop: Config.widgetsPlugins.indexOf(modelData.id) !== -1

          width: parent.width
          label: modelData.name
          description: !modelData.available ? (modelData.error || qsTr("Unavailable"))
            : (modelData.enabled && !modelData.hasWidget) ? qsTr("No widget component: the service needs a widgetComponent")
            : !Config.widgetsEnabled ? qsTr("Widgets are off")
            : onDesktop ? qsTr("Shown on the desktop") : qsTr("Hidden")
          enabled: Config.widgetsEnabled && modelData.available && (!modelData.enabled || modelData.hasWidget)
          opacity: enabled ? 1 : 0.45
          errorText: root.activeError

          Ui.Toggle {
            checked: onDesktop
            enabled: Config.widgetsEnabled && modelData.available && (!modelData.enabled || modelData.hasWidget)
            Accessible.name: modelData.name
            Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
            onToggled: {
              if (checked) {
                addWidget(modelData.id, modelData.enabled);
              } else {
                removeWidget(modelData.id);
              }
            }
          }
        }
      }
    }

    SettingsCard {
      width: parent.width
      title: qsTr("Widget sidebar")

      SettingsRow {
        width: parent.width
        label: qsTr("Sidebar edge")
        description: qsTr("Screen edge the sidebar slides from")

        Row {
          spacing: 8

          Ui.PanelPill {
            label: qsTr("Right")
            accentBorder: Config.widgetSidebarEdge !== "left"
            Accessible.name: qsTr("Sidebar on the right")
            onClicked: {
              root.saveError = false;
              root.pendingSave = true;
              Config.setKey(["widgets", "sidebar", "edge"], "right");
            }
          }

          Ui.PanelPill {
            label: qsTr("Left")
            accentBorder: Config.widgetSidebarEdge === "left"
            Accessible.name: qsTr("Sidebar on the left")
            onClicked: {
              root.saveError = false;
              root.pendingSave = true;
              Config.setKey(["widgets", "sidebar", "edge"], "left");
            }
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Clock")
        description: isDocked("clock") ? qsTr("Shown in the sidebar") : qsTr("Shown on the desktop")
        enabled: Config.widgetsEnabled
        opacity: enabled ? 1 : 0.45

        Ui.Toggle {
          checked: isDocked("clock")
          enabled: Config.widgetsEnabled
          Accessible.name: qsTr("Show Clock in sidebar")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: setDocked("clock", checked)
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Weather")
        description: isDocked("weather") ? qsTr("Shown in the sidebar") : qsTr("Shown on the desktop")
        enabled: Config.widgetsEnabled
        opacity: enabled ? 1 : 0.45

        Ui.Toggle {
          checked: isDocked("weather")
          enabled: Config.widgetsEnabled
          Accessible.name: qsTr("Show Weather in sidebar")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: setDocked("weather", checked)
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("System metrics")
        description: isDocked("system") ? qsTr("Shown in the sidebar") : qsTr("Shown on the desktop")
        enabled: Config.widgetsEnabled
        opacity: enabled ? 1 : 0.45

        Ui.Toggle {
          checked: isDocked("system")
          enabled: Config.widgetsEnabled
          Accessible.name: qsTr("Show System metrics in sidebar")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: setDocked("system", checked)
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Calendar")
        description: isDocked("calendar") ? qsTr("Shown in the sidebar") : qsTr("Shown on the desktop")
        enabled: Config.widgetsEnabled
        opacity: enabled ? 1 : 0.45

        Ui.Toggle {
          checked: isDocked("calendar")
          enabled: Config.widgetsEnabled
          Accessible.name: qsTr("Show Calendar in sidebar")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: setDocked("calendar", checked)
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Music player")
        description: isDocked("music") ? qsTr("Shown in the sidebar") : qsTr("Shown on the desktop")
        enabled: Config.widgetsEnabled
        opacity: enabled ? 1 : 0.45

        Ui.Toggle {
          checked: isDocked("music")
          enabled: Config.widgetsEnabled
          Accessible.name: qsTr("Show Music player in sidebar")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: setDocked("music", checked)
        }
      }

      Repeater {
        model: PluginHost.allWidgetPlugins

        delegate: SettingsRow {
          required property var modelData

          readonly property bool onDesktop: Config.widgetsPlugins.indexOf(modelData.id) !== -1

          width: parent.width
          label: modelData.name
          description: isDocked(modelData.id) ? qsTr("Shown in the sidebar") : qsTr("Shown on the desktop")
          enabled: Config.widgetsEnabled && onDesktop
          opacity: enabled ? 1 : 0.45

          Ui.Toggle {
            checked: isDocked(modelData.id)
            enabled: Config.widgetsEnabled && onDesktop
            Accessible.name: qsTr("Show %1 in sidebar").arg(modelData.name)
            Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
            onToggled: setDocked(modelData.id, checked)
          }
        }
      }
    }
  }
}
