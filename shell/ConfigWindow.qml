import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "lib/plugins.js" as PluginsLogic
import "lib/screens.js" as Screens
import "lib/widgetlimits.js" as WidgetLimits
import "lib/widgets.js" as WidgetsLogic
import "ui" as Ui

// Config window for one widget card or plugin: settings fields, the
// widget card style and an about tab. Opens from the gear buttons in the
// Widgets and Plugins pages and from Bar.openSettings plugin routes.
PanelWindow {
  id: root

  anchors {
    left: true
    right: true
    top: true
    bottom: true
  }
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "noir-shell-config-window"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  visible: ConfigState.open

  readonly property string targetId: ConfigState.id
  readonly property bool isNative: WidgetsLogic.CARD_IDS.indexOf(root.targetId) !== -1
  readonly property var entry: root.isNative ? null : PluginHost.entryFor(root.targetId)
  readonly property var service: root.isNative ? null : PluginHost.nativeFor(root.targetId)
  readonly property bool hasFields: (PluginSettings.fieldsById[root.targetId] || []).length > 0
  readonly property bool hasCustom: root.service !== null && root.service !== undefined
    && root.service.widgetSettingsComponent !== undefined && root.service.widgetSettingsComponent !== null
  readonly property bool hasWidgetsSurface: root.entry !== null && root.entry.surfaces
    && root.entry.surfaces.indexOf("widgets") !== -1
  readonly property bool showSettingsTab: root.isNative
    ? (root.targetId === "clock" || root.targetId === "weather" || root.targetId === "system")
    : true
  readonly property bool showCardTab: root.isNative ? true : root.hasWidgetsSurface
  readonly property string metaName: root.isNative ? root.nativeMeta(root.targetId).name
    : (root.entry ? root.entry.name : root.targetId)
  readonly property string metaVersion: root.isNative ? qsTr("built in")
    : (root.entry && root.entry.version ? "v" + root.entry.version : "")
  readonly property string metaDescription: root.isNative ? root.nativeMeta(root.targetId).description
    : (root.entry && root.entry.error ? root.entry.error : "")
  readonly property string metaIcon: root.isNative ? root.nativeMeta(root.targetId).icon
    : (root.entry && root.entry.icon ? root.entry.icon : "package")

  property string activeTab: "settings"
  property bool confirmReset: false

  function nativeMeta(id: string): var {
    switch (id) {
    case "clock":
      return { name: qsTr("Clock"), description: qsTr("Time and date card"), icon: "history" };
    case "weather":
      return { name: qsTr("Weather"), description: qsTr("Temperature and condition card"), icon: "cloud-sun" };
    case "system":
      return { name: qsTr("System metrics"), description: qsTr("CPU, memory and disk card"), icon: "cpu" };
    case "calendar":
      return { name: qsTr("Calendar"), description: qsTr("Current month card"), icon: "clipboard" };
    case "music":
      return { name: qsTr("Music player"), description: qsTr("Now playing card"), icon: "music" };
    default:
      return { name: id, description: "", icon: "package" };
    }
  }

  function defaultTab(): string {
    if (!root.showSettingsTab) {
      return "card";
    }
    if (root.isNative) {
      return "settings";
    }
    if (root.hasFields || root.hasCustom) {
      return "settings";
    }
    return root.showCardTab ? "card" : "settings";
  }

  function resetDefaults(): void {
    const entries = [];
    for (const leaf of WidgetLimits.STYLE_LEAVES) {
      entries.push({ path: ["widgets", "style", root.targetId, leaf], value: null });
    }
    const defaults = WidgetLimits.DISPLAY_DEFAULTS[root.targetId];
    if (defaults) {
      for (const key of Object.keys(defaults)) {
        entries.push({ path: ["widgets", "settings", root.targetId, key], value: null });
      }
    }
    if (entries.length > 0) {
      Config.setKeys(entries);
    }
    if (!root.isNative) {
      PluginSettings.reset(root.targetId);
    }
  }

  readonly property bool animate: Motion.speed("panel") !== 0

  readonly property var activeScreens: WidgetSidebar.activeOutput !== ""
    ? Screens.select(Quickshell.screens, WidgetSidebar.activeOutput)
    : []
  readonly property var targetScreen: root.activeScreens.length > 0
    ? root.activeScreens[0]
    : WidgetsLogic.widgetScreen(Quickshell.screens, Config.barMonitor)
  screen: root.targetScreen

  function close(): void {
    confirmTimer.stop();
    root.confirmReset = false;
    ConfigState.close();
  }

  Component.onCompleted: root.activeTab = root.defaultTab()

  onVisibleChanged: {
    if (visible) {
      root.activeTab = root.defaultTab();
      keyScope.forceActiveFocus(Qt.PopupFocusReason);
      if (animate) {
        card.opacity = 0;
        card.scale = 0.97;
        enterAnim.restart();
      } else {
        card.opacity = 1;
        card.scale = 1;
      }
    }
  }

  // A disabled or removed plugin closes its window.
  Connections {
    target: PluginHost

    function onEntriesChanged(): void {
      if (!root.isNative && ConfigState.open
          && (root.entry === null || !PluginHost.isEnabled(root.targetId))) {
        root.close();
      }
    }
  }

  Timer {
    id: confirmTimer

    interval: 3000
    repeat: false
    onTriggered: root.confirmReset = false
  }

  ParallelAnimation {
    id: enterAnim

    NumberAnimation {
      target: card
      property: "opacity"
      to: 1
      duration: Motion.duration(Motion.fadeMs, "panel")
      easing.type: Easing.OutCubic
    }

    NumberAnimation {
      target: card
      property: "scale"
      to: 1
      duration: Motion.duration(Motion.fadeMs, "panel")
      easing.type: Easing.OutCubic
    }
  }

  Item {
    id: keyScope

    anchors.fill: parent
    focus: true

    Keys.onPressed: event => {
      if (event.key === Qt.Key_Escape) {
        event.accepted = true;
        root.close();
      }
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.close()
    }

    // The compositor blur rule matches the whole overlay surface and blurs every
    // pixel above its alpha threshold, which includes this shadow halo. With blur
    // on, the blur already separates the card from the wallpaper, so skip the shadow.
    MultiEffect {
      visible: !Config.barBlur
      anchors.fill: card
      source: card
      autoPaddingEnabled: true
      shadowEnabled: true
      shadowColor: "black"
      shadowOpacity: 0.45
      shadowBlur: 0.85
      shadowVerticalOffset: 12
    }

    Rectangle {
      id: card

      anchors.centerIn: parent
      width: Math.min(parent.width - 48, 880)
      height: Math.min(parent.height - 48, 560)
      radius: Config.frameRadius
      color: Qt.alpha(Theme.background, Config.barOpacity < 1 ? Config.barOpacity : (Config.barBlur ? 0.72 : 1))

      MouseArea {
        anchors.fill: parent
      }

      Column {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        Row {
          width: parent.width
          height: 40
          spacing: 12

          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            height: 40
            radius: 20
            color: Theme.elevated

            Ui.Icon {
              anchors.centerIn: parent
              width: 18
              height: 18
              name: root.metaIcon
              tint: Theme.primary
            }
          }

          Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 40 - resetButton.width - closeButton.width - parent.spacing * 2 - 8
            spacing: 2

            Text {
              width: parent.width
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 20
              font.weight: Font.DemiBold
              text: root.metaName
              elide: Text.ElideRight
              Accessible.role: Accessible.Heading
              Accessible.name: text
            }

            Row {
              width: parent.width
              spacing: 8

              Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.tertiary
                font.family: "Inter"
                font.pixelSize: 12
                font.weight: Font.Medium
                text: root.isNative ? qsTr("Native") : qsTr("Plugin")
              }

              Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.mutedForeground
                font.family: "JetBrains Mono"
                font.pixelSize: 12
                text: root.isNative
                  ? root.targetId + "  " + root.metaVersion
                  : root.targetId + (root.metaVersion !== "" ? "  " + root.metaVersion : "")
                elide: Text.ElideRight
                textFormat: Text.PlainText
              }
            }
          }

          SettingsPill {
            id: resetButton

            anchors.verticalCenter: parent.verticalCenter
            iconName: "rotate-ccw"
            label: root.confirmReset ? qsTr("Click again to confirm") : qsTr("Reset to defaults")
            Accessible.name: qsTr("Reset to defaults")
            onClicked: {
              if (root.confirmReset) {
                confirmTimer.stop();
                root.confirmReset = false;
                root.resetDefaults();
              } else {
                root.confirmReset = true;
                confirmTimer.restart();
              }
            }
          }

          Controls.AbstractButton {
            id: closeButton

            anchors.verticalCenter: parent.verticalCenter
            width: 28
            height: 28
            focusPolicy: Qt.StrongFocus
            Accessible.role: Accessible.Button
            Accessible.name: qsTr("Close")
            onClicked: root.close()

            HoverHandler {
              cursorShape: Qt.PointingHandCursor
            }

            background: Rectangle {
              radius: 14
              color: closeButton.hovered ? Qt.tint(Theme.border, Qt.alpha(Theme.foreground, 0.08)) : Theme.border
            }

            contentItem: Item {
              Ui.Icon {
                anchors.centerIn: parent
                width: 14
                height: 14
                name: "x"
                tint: Theme.mutedForeground
              }
            }
          }
        }

        Row {
          spacing: 8

          SettingsPill {
            visible: root.showSettingsTab
            label: root.isNative ? qsTr("Settings") : qsTr("Plugin settings")
            selected: root.activeTab === "settings"
            Accessible.role: Accessible.RadioButton
            Accessible.checked: root.activeTab === "settings"
            Accessible.name: label
            onClicked: root.activeTab = "settings"
          }

          SettingsPill {
            visible: root.showCardTab
            label: qsTr("Widget card")
            selected: root.activeTab === "card"
            Accessible.role: Accessible.RadioButton
            Accessible.checked: root.activeTab === "card"
            Accessible.name: label
            onClicked: root.activeTab = "card"
          }

          SettingsPill {
            label: qsTr("About")
            selected: root.activeTab === "about"
            Accessible.role: Accessible.RadioButton
            Accessible.checked: root.activeTab === "about"
            Accessible.name: label
            onClicked: root.activeTab = "about"
          }
        }

        Rectangle {
          width: parent.width
          height: parent.height - 40 - 28 - footerRow.height - parent.spacing * 3
          radius: 16
          color: Theme.surface

          Flickable {
            anchors.fill: parent
            anchors.margins: 16
            clip: true
            contentWidth: width
            contentHeight: bodyColumn.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Column {
              id: bodyColumn

              width: parent.width
              spacing: 8

              Text {
                width: parent.width
                color: Theme.foreground
                font.family: "Inter"
                font.pixelSize: 18
                font.weight: Font.DemiBold
                text: root.activeTab === "settings" ? qsTr("Settings")
                  : (root.activeTab === "card" ? qsTr("Widget card") : qsTr("About"))
              }

              // Settings tab.
              Column {
                visible: root.activeTab === "settings"
                width: parent.width
                spacing: 10

                Text {
                  visible: !root.isNative && !root.hasFields && !root.hasCustom
                  width: parent.width
                  color: Theme.mutedForeground
                  font.family: "Inter"
                  font.pixelSize: 13
                  text: qsTr("This plugin has no settings.")
                }

                PluginSettingsFields {
                  visible: !root.isNative && root.hasFields
                  width: parent.width
                  pluginId: root.targetId
                  showReset: false
                }

                Loader {
                  visible: !root.isNative && root.hasCustom
                  width: parent.width
                  active: visible
                  sourceComponent: root.service ? root.service.widgetSettingsComponent : null
                  onLoaded: {
                    if (item && item.hasOwnProperty("pluginId")) {
                      // qmllint disable missing-property
                      item.pluginId = root.targetId;
                      // qmllint enable missing-property
                    }
                  }
                }

                BuiltinWidgetSettings {
                  visible: root.isNative && (root.targetId === "clock" || root.targetId === "weather")
                  width: parent.width
                  cardId: root.targetId
                }

                SystemDisplaySettings {
                  visible: root.isNative && root.targetId === "system"
                  width: parent.width
                }
              }

              // Widget card tab.
              ConfigWidgetCard {
                visible: root.activeTab === "card"
                width: parent.width
                cardId: root.targetId
              }

              // About tab.
              Column {
                visible: root.activeTab === "about"
                width: parent.width
                spacing: 8

                Text {
                  width: parent.width
                  color: Theme.foreground
                  font.family: "Inter"
                  font.pixelSize: 14
                  font.weight: Font.Medium
                  text: root.metaName
                  textFormat: Text.PlainText
                  wrapMode: Text.WordWrap
                }

                Text {
                  width: parent.width
                  color: Theme.mutedForeground
                  font.family: "JetBrains Mono"
                  font.pixelSize: 12
                  text: root.targetId
                  textFormat: Text.PlainText
                }

                Text {
                  visible: root.metaVersion !== ""
                  width: parent.width
                  color: Theme.mutedForeground
                  font.family: "Inter"
                  font.pixelSize: 12
                  text: root.metaVersion
                  textFormat: Text.PlainText
                }

                Text {
                  visible: root.metaDescription !== ""
                  width: parent.width
                  color: Theme.mutedForeground
                  font.family: "Inter"
                  font.pixelSize: 12
                  text: root.metaDescription
                  textFormat: Text.PlainText
                  wrapMode: Text.WordWrap
                }

                Text {
                  width: parent.width
                  color: Theme.mutedForeground
                  font.family: "Inter"
                  font.pixelSize: 12
                  text: root.isNative ? qsTr("Native widget") : qsTr("Plugin")
                }

                Text {
                  visible: !root.isNative && root.entry !== null && root.entry.surfaces
                  width: parent.width
                  color: Theme.mutedForeground
                  font.family: "Inter"
                  font.pixelSize: 12
                  text: qsTr("Surfaces: %1").arg(root.entry ? root.entry.surfaces.join(", ") : "")
                  textFormat: Text.PlainText
                }

                Text {
                  visible: !root.isNative
                  width: parent.width
                  color: Theme.mutedForeground
                  font.family: "JetBrains Mono"
                  font.pixelSize: 12
                  text: PluginHost.localDir + "/" + (PluginsLogic.slugFromId(root.targetId) || root.targetId)
                  textFormat: Text.PlainText
                  wrapMode: Text.WordWrap
                }

                AboutChip {
                  visible: !root.isNative
                  text: qsTr("Open folder")
                  iconName: "folder"
                  baseDescription: qsTr("Open plugin folder")
                  command: ["setsid", "-f", "xdg-open", PluginHost.localDir + "/" + (PluginsLogic.slugFromId(root.targetId) || root.targetId)]
                  runVerb: "xdg-open"
                  failureDescription: qsTr("The folder could not be opened")
                }
              }
            }
          }
        }

        Row {
          id: footerRow

          width: parent.width
          height: 32
          spacing: 8

          Text {
            width: parent.width - doneButton.width - parent.spacing
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            text: root.isNative
              ? qsTr("Changes apply instantly and are saved to the shell config.")
              : qsTr("Changes apply instantly and are saved to the plugin settings file.")
            elide: Text.ElideRight
          }

          SettingsPill {
            id: doneButton

            anchors.verticalCenter: parent.verticalCenter
            primary: true
            label: qsTr("Done")
            Accessible.name: qsTr("Done")
            onClicked: root.close()
          }
        }
      }
    }
  }
}
