pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "lib/widgetlimits.js" as WidgetLimits
import "ui" as Ui

ColumnLayout {
  id: root

  required property string cardId
  readonly property var settings: Config.widgetSettings[root.cardId] || WidgetLimits.DISPLAY_DEFAULTS.clock
  readonly property bool isClock: root.cardId === "clock"

  spacing: 8

  function save(key: string, value: var): void {
    Config.setKey(["widgets", "settings", root.cardId, key], value);
  }

  component FieldLabel: Text {
    color: Theme.mutedForeground
    font.family: "Inter"
    font.pixelSize: 12
    font.weight: Font.Medium
  }

  component ToggleRow: RowLayout {
    id: row

    required property string label
    required property string settingKey

    Layout.fillWidth: true
    spacing: 8

    FieldLabel {
      Layout.fillWidth: true
      text: row.label
    }

    Ui.Toggle {
      checked: root.settings[row.settingKey] === true
      Accessible.name: row.label
      onToggled: root.save(row.settingKey, checked)
    }
  }

  FieldLabel {
    text: root.isClock ? qsTr("Time format") : qsTr("Temperature units")
    Accessible.role: Accessible.Heading
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: 4

    Repeater {
      model: root.isClock
        ? [{ label: qsTr("Auto"), value: "auto" }, { label: qsTr("12h"), value: "12h" }, { label: qsTr("24h"), value: "24h" }]
        : [{ label: qsTr("Auto"), value: "auto" }, { label: "°C", value: "metric" }, { label: "°F", value: "imperial" }]

      Ui.Button {
        id: option

        required property var modelData
        readonly property string settingKey: root.isClock ? "format" : "units"

        Layout.fillWidth: true
        label: option.modelData.label
        variant: (root.settings[option.settingKey] === option.modelData.value) ? "selected" : "default"
        Accessible.role: Accessible.RadioButton
        Accessible.checked: accentBorder
        onClicked: root.save(option.settingKey, option.modelData.value)
      }
    }
  }

  ToggleRow {
    visible: root.isClock
    label: qsTr("Show date")
    settingKey: "showDate"
  }

  ToggleRow {
    visible: root.isClock
    label: qsTr("Show seconds")
    settingKey: "showSeconds"
  }

  ToggleRow {
    visible: !root.isClock
    label: qsTr("Show location")
    settingKey: "showLocation"
  }

  ToggleRow {
    visible: !root.isClock
    label: qsTr("Show condition")
    settingKey: "showCondition"
  }

  ToggleRow {
    visible: !root.isClock
    label: qsTr("Show high / low")
    settingKey: "showRange"
  }

  ToggleRow {
    visible: !root.isClock
    label: qsTr("Show hourly forecast")
    settingKey: "showHourly"
  }

  FieldLabel {
    text: qsTr("Font scale")
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: 8

    Ui.Button {
      label: "-"
      enabled: root.settings.fontSize > WidgetLimits.FONT_SIZE_MIN
      Accessible.name: qsTr("Decrease font scale")
      onClicked: root.save("fontSize", Math.max(WidgetLimits.FONT_SIZE_MIN, root.settings.fontSize - 2))
    }

    Text {
      Layout.fillWidth: true
      horizontalAlignment: Text.AlignHCenter
      color: Theme.foreground
      font.family: "JetBrains Mono"
      font.pixelSize: 13
      readonly property int percent: Math.round(root.settings.fontSize / (WidgetLimits.DISPLAY_DEFAULTS[root.cardId] || WidgetLimits.DISPLAY_DEFAULTS.clock).fontSize * 100)
      text: percent + "%"
      Accessible.name: qsTr("Font scale %1 percent").arg(percent)
    }

    Ui.Button {
      label: "+"
      enabled: root.settings.fontSize < WidgetLimits.FONT_SIZE_MAX
      Accessible.name: qsTr("Increase font scale")
      onClicked: root.save("fontSize", Math.min(WidgetLimits.FONT_SIZE_MAX, root.settings.fontSize + 2))
    }
  }
}
