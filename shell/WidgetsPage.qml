import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import "lib/frame.js" as FrameLogic
import "lib/widgets.js" as WidgetsLogic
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

  property string rowFilter: "all"

  // Every row the chips filter: the five native cards, then the enabled
  // widget-surface plugins. Counts come from the same arrays the rows do.
  readonly property var nativeRows: [
    { id: "clock", kind: "native", name: qsTr("Clock"), description: qsTr("Time and date card"), icon: "history", on: Config.widgetClock },
    { id: "weather", kind: "native", name: qsTr("Weather"), description: qsTr("Temperature and condition card"), icon: "cloud-sun", on: Config.widgetWeather },
    { id: "system", kind: "native", name: qsTr("System metrics"), description: qsTr("CPU, memory and disk card"), icon: "cpu", on: Config.widgetSystem },
    { id: "calendar", kind: "native", name: qsTr("Calendar"), description: qsTr("Current month card"), icon: "clipboard", on: Config.widgetCalendar },
    { id: "music", kind: "native", name: qsTr("Music player"), description: qsTr("Now playing card"), icon: "music", on: Config.widgetMusic }
  ]

  readonly property var pluginRows: PluginHost.allWidgetPlugins.filter(item => item.enabled).map(item => {
    const desktop = Config.widgetsPlugins.indexOf(item.id) !== -1;
    return {
      id: item.id,
      kind: "plugin",
      name: item.name,
      icon: item.icon || "package",
      description: !item.available ? (item.error || qsTr("Unavailable"))
        : (!item.enabled || item.hasWidget) ? (desktop ? qsTr("Shown on the desktop") : qsTr("Hidden"))
        : qsTr("No widget component: the service needs a widgetComponent"),
      on: desktop,
      pluginEnabled: item.enabled,
      hasWidget: item.hasWidget,
      available: item.available
    };
  })

  readonly property var allRows: root.nativeRows.concat(root.pluginRows)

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
  // A new card takes the first free grid cell at the top, next to
  // the cards already on the desktop; the old stacked corner is
  // only the fallback when the usable area is unknown or full.
  function nextFreeSpot(id: string): var {
    const primary = WidgetsLogic.widgetScreen(Quickshell.screens, Config.barMonitor);
    if (primary === null) {
      return null;
    }
    const frameArgs = {
      style: Config.frameStyle,
      layout: Config.barLayout,
      singleEdge: FrameLogic.EDGES.indexOf(Quickshell.env("NOIR_SHELL_BAR_EDGE")) !== -1
        ? Quickshell.env("NOIR_SHELL_BAR_EDGE")
        : "bottom",
      barHeight: Config.barHeight,
      barHeightExplicit: Config.barHeightExplicit,
      frameBorder: Config.frameBorder,
      frameRadius: Config.frameRadius
    };
    const usable = FrameLogic.usableAreaFor(Quickshell.screens, primary.name, frameArgs);
    if (usable === null) {
      return null;
    }
    return WidgetsLogic.nextFreeSpot(Config.widgetLayout, id, { width: usable.areaW, height: usable.areaH });
  }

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
    const spot = nextFreeSpot(id);
    const entries = [
      { path: ["widgets", "plugins"], value: Config.widgetsPlugins.concat([id]) },
      { path: ["widgets", "layout", id, "monitor"], value: "" },
      { path: ["widgets", "layout", id, "x"], value: spot !== null ? spot.x : 32 },
      { path: ["widgets", "layout", id, "y"], value: spot !== null ? spot.y : 86 + n * 236 }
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

  Column {
    id: content

    width: parent.width
    spacing: 12

    Ui.Card {
      width: parent.width
      title: qsTr("Desktop widgets")

      Ui.Row {
        width: parent.width
        label: qsTr("Show widgets on the desktop")
        description: qsTr("Hides every card without losing the layout")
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

      Ui.Row {
        width: parent.width
        label: qsTr("Edit layout")
        description: qsTr("Drag, resize and dock cards on the desktop")

        Ui.Button {
          enabled: Config.widgetsEnabled
          label: WidgetEditor.active ? qsTr("Done") : qsTr("Edit layout")
          accessibleName: WidgetEditor.active ? qsTr("Done editing widgets") : qsTr("Edit widget layout")
          onClicked: {
            if (WidgetEditor.active) {
              WidgetEditor.done();
            } else {
              WidgetEditor.edit();
              SettingsPages.close();
            }
          }
        }
      }
    }

    Ui.Card {
      width: parent.width
      title: qsTr("Available widgets")
      headerAction: Row {
        spacing: 6

        Ui.Button {
          label: qsTr("All %1").arg(WidgetsLogic.countWidgetRows(root.allRows, "all"))
          variant: (root.rowFilter === "all") ? "selected" : "default"
          accessibleName: qsTr("Show all widgets")
          onClicked: root.rowFilter = "all"
        }

        Ui.Button {
          label: qsTr("Native %1").arg(WidgetsLogic.countWidgetRows(root.allRows, "native"))
          variant: (root.rowFilter === "native") ? "selected" : "default"
          accessibleName: qsTr("Show native widgets")
          onClicked: root.rowFilter = "native"
        }

        Ui.Button {
          label: qsTr("Plugins %1").arg(WidgetsLogic.countWidgetRows(root.allRows, "plugin"))
          variant: (root.rowFilter === "plugin") ? "selected" : "default"
          accessibleName: qsTr("Show plugin widgets")
          onClicked: root.rowFilter = "plugin"
        }
      }

      Repeater {
        model: WidgetsLogic.filterWidgetRows(root.nativeRows, root.rowFilter)

        delegate: WidgetRow {
          required property var modelData

          iconName: modelData.icon
          title: modelData.name
          description: Config.widgetsEnabled ? modelData.description : qsTr("Widgets are off")
          sourceLabel: qsTr("Native")
          cardOn: modelData.on
          toggleChecked: modelData.on
          toggleEnabled: Config.widgetsEnabled
          accessibleName: modelData.name
          onToggleChanged: checked => {
            root.saveError = false;
            root.pendingSave = true;
            Config.setKey(["widgets", modelData.id], checked);
          }
          onGearClicked: ConfigState.show("widget", modelData.id)
        }
      }

      Repeater {
        model: WidgetsLogic.filterWidgetRows(root.pluginRows, root.rowFilter)

        delegate: WidgetRow {
          required property var modelData

          iconName: modelData.icon
          title: modelData.name
          description: !Config.widgetsEnabled ? qsTr("Widgets are off") : modelData.description
          sourceLabel: qsTr("Plugin")
          cardOn: modelData.on
          toggleChecked: modelData.on
          toggleEnabled: Config.widgetsEnabled && modelData.available && (!modelData.pluginEnabled || modelData.hasWidget)
          accessibleName: modelData.name
          onToggleChanged: checked => {
            if (checked) {
              addWidget(modelData.id, modelData.pluginEnabled);
            } else {
              removeWidget(modelData.id);
            }
          }
          onGearClicked: ConfigState.show("widget", modelData.id)
        }
      }

      Row {
        width: parent.width
        spacing: 6

        Text {
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: qsTr("Widgets from plugins show up here once the plugin is enabled.")
        }

        Controls.AbstractButton {
          implicitWidth: manageLabel.implicitWidth
          implicitHeight: manageLabel.implicitHeight
          focusPolicy: Qt.StrongFocus
          Accessible.role: Accessible.Link
          Accessible.name: qsTr("Manage plugins")
          onClicked: SettingsPages.select("plugins")

          HoverHandler {
            cursorShape: Qt.PointingHandCursor
          }

          contentItem: Text {
            id: manageLabel

            color: Theme.primary
            font.family: "Inter"
            font.pixelSize: 12
            font.weight: Font.Medium
            text: qsTr("Manage plugins")
          }
        }
      }
    }
  }
}
