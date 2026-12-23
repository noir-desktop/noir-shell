import QtQuick
import QtQuick.Controls as Controls
import Qt5Compat.GraphicalEffects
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
    const service = PluginHost.nativeFor(id);
    const size = WidgetsLogic.widgetCardSize(
      service ? service.widgetWidth : undefined,
      service ? service.widgetHeight : undefined);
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
    const builtinIds = WidgetsLogic.visibleCards({
      enabled: Config.widgetsEnabled,
      clock: Config.widgetClock,
      system: Config.widgetSystem,
      weather: Config.widgetWeather,
      calendar: Config.widgetCalendar,
      music: Config.widgetMusic
    });
    const pluginSizes = {};
    for (let i = 0; i < Config.widgetsPlugins.length; i++) {
      const other = PluginHost.nativeFor(Config.widgetsPlugins[i]);
      if (other && typeof other.widgetWidth === "number"
          && typeof other.widgetHeight === "number") {
        pluginSizes[Config.widgetsPlugins[i]] =
          WidgetsLogic.widgetCardSize(other.widgetWidth, other.widgetHeight);
      }
    }
    return WidgetsLogic.nextCardSpot(size, Config.widgetLayout, builtinIds,
      Config.widgetsPlugins, pluginSizes, { width: usable.areaW, height: usable.areaH });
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

    SettingsCard {
      width: parent.width
      title: qsTr("Widgets")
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

        onClicked: {
          if (editLayoutButton.editing) {
            WidgetEditor.done();
          } else {
            WidgetEditor.edit();
            SettingsPages.close();
          }
        }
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

      Row {
        spacing: 8

        Ui.PanelPill {
          label: qsTr("All (%1)").arg(WidgetsLogic.countWidgetRows(root.allRows, "all"))
          accentBorder: root.rowFilter === "all"
          Accessible.name: qsTr("Show all widgets")
          onClicked: root.rowFilter = "all"
        }

        Ui.PanelPill {
          label: qsTr("Native (%1)").arg(WidgetsLogic.countWidgetRows(root.allRows, "native"))
          accentBorder: root.rowFilter === "native"
          Accessible.name: qsTr("Show native widgets")
          onClicked: root.rowFilter = "native"
        }

        Ui.PanelPill {
          label: qsTr("Plugins (%1)").arg(WidgetsLogic.countWidgetRows(root.allRows, "plugin"))
          accentBorder: root.rowFilter === "plugin"
          Accessible.name: qsTr("Show plugin widgets")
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
    }
  }
}
