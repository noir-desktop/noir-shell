pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import "ui" as Ui

Item {
  id: root

  width: parent ? parent.width : 488
  implicitHeight: content.implicitHeight

  readonly property string pageId: SettingsPages.activeId
  readonly property string pluginId: pageId.startsWith("plugin-local.") ? pageId.slice(7) : ""
  readonly property var entry: PluginHost.entryFor(pluginId)
  readonly property var fields: PluginSettings.fieldsById[pluginId] || []
  readonly property var values: PluginSettings.values(pluginId)
  readonly property bool invalidFile: !PluginSettings.isValid(pluginId)
  property string lastEditedKey: ""
  property string failedKey: ""

  function fieldValue(field): var {
    return root.values[field.key];
  }

  function saveSetting(key: string, value: var): void {
    root.lastEditedKey = key;
    root.failedKey = "";
    PluginSettings.set(root.pluginId, key, value);
  }

  function isList(value): bool {
    return !!value && typeof value !== "string" && typeof value.length === "number";
  }

  function enumModel(field): var {
    if (!field || field.type !== "enum" || !root.isList(field.options)) {
      return [];
    }
    const out = [];
    for (let i = 0; i < field.options.length; i++) {
      const option = field.options[i];
      out.push({ name: option.label, value: option.value });
    }
    return out;
  }

  function enumCurrentLabel(field): string {
    if (!field || field.type !== "enum" || !root.isList(field.options)) {
      return "";
    }
    const current = root.fieldValue(field);
    for (let i = 0; i < field.options.length; i++) {
      if (field.options[i].value === current) {
        return field.options[i].label;
      }
    }
    return field.options.length > 0 ? field.options[0].label : "";
  }

  function enumValueForLabel(field, label: string): string {
    if (!field || field.type !== "enum" || !root.isList(field.options)) {
      return "";
    }
    for (let i = 0; i < field.options.length; i++) {
      if (field.options[i].label === label) {
        return field.options[i].value;
      }
    }
    return "";
  }

  Connections {
    target: PluginSettings
    function onSaveFailed(id: string): void {
      if (id === root.pluginId) {
        root.failedKey = root.lastEditedKey !== "" ? root.lastEditedKey : "__all__";
      }
    }
  }

  Column {
    id: content

    width: parent.width
    spacing: 12

    SettingsCard {
      width: parent.width
      title: root.entry ? root.entry.name : qsTr("Plugin")

      SettingsRow {
        width: parent.width
        label: root.entry ? root.entry.name : root.pluginId
        description: root.entry && root.entry.version !== "" ? "v" + root.entry.version : ""
        descriptionMono: true

        Ui.Toggle {
          checked: root.entry ? root.entry.enabled : false
          enabled: root.entry !== null && root.entry.available
          Accessible.name: qsTr("%1 plugin").arg(root.entry ? root.entry.name : root.pluginId)
          onToggled: PluginHost.setEnabled(root.pluginId, checked)
        }
      }
    }

    SettingsCard {
      width: parent.width
      title: qsTr("Settings")

      Text {
        visible: root.invalidFile
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        color: Theme.destructive
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("The plugin config file has invalid values; showing defaults")
      }

      Repeater {
        model: root.fields

        Item {
          id: fieldRow

          required property var modelData
          readonly property var field: modelData
          readonly property string key: field.key
          readonly property string rowError: (root.failedKey === key || root.failedKey === "__all__")
            ? qsTr("Could not save the setting")
            : ""

          width: parent.width
          implicitHeight: rowLoader.implicitHeight

          Column {
            id: rowLoader

            width: parent.width
            spacing: 8

            SettingsRow {
              visible: fieldRow.field.type === "boolean"
              width: parent.width
              label: fieldRow.field.label
              description: fieldRow.field.description || ""
              errorText: fieldRow.rowError

              Ui.Toggle {
                checked: fieldRow.field.type === "boolean" && root.fieldValue(fieldRow.field) === true
                enabled: !root.invalidFile
                Accessible.name: fieldRow.field.label
                onToggled: root.saveSetting(fieldRow.key, checked)
              }
            }

            SettingsRow {
              visible: fieldRow.field.type === "enum"
              width: parent.width
              label: fieldRow.field.label
              description: fieldRow.field.description || ""
              errorText: fieldRow.rowError

              SettingsSelect {
                width: 176
                enabled: !root.invalidFile
                opacity: enabled ? 1 : 0.5
                model: root.enumModel(fieldRow.field)
                currentValue: root.enumCurrentLabel(fieldRow.field)
                accessibleName: fieldRow.field.label
                onActivated: label => {
                  const next = root.enumValueForLabel(fieldRow.field, label);
                  if (next !== "") {
                    root.saveSetting(fieldRow.key, next);
                  }
                }
              }
            }

            SettingsRow {
              visible: fieldRow.field.type === "integer"
              width: parent.width
              label: fieldRow.field.label
              description: fieldRow.field.description || (fieldRow.field.type === "integer"
                ? qsTr("%1 to %2").arg(fieldRow.field.min).arg(fieldRow.field.max)
                : "")
              errorText: fieldRow.rowError

              Row {
                spacing: 10

                Ui.Slider {
                  id: integerSlider

                  anchors.verticalCenter: parent.verticalCenter
                  width: 164
                  from: fieldRow.field.type === "integer" ? fieldRow.field.min : 0
                  to: fieldRow.field.type === "integer" ? fieldRow.field.max : 1
                  stepSize: 1
                  keyStep: 1
                  snapMode: Controls.Slider.SnapAlways
                  value: fieldRow.field.type === "integer" ? Number(root.fieldValue(fieldRow.field)) : 0
                  enabled: !root.invalidFile
                  accessibleName: fieldRow.field.label
                  accessibleDescription: String(Math.round(integerSlider.value))
                  onMoved: integerWriteTimer.restart()
                  onPressedChanged: {
                    if (!integerSlider.pressed) {
                      integerWriteTimer.stop();
                      root.saveSetting(fieldRow.key, Math.round(integerSlider.value));
                    }
                  }
                  Keys.onPressed: event => {
                    if (event.key === Qt.Key_Left || event.key === Qt.Key_Right ||
                        event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                      integerWriteTimer.restart();
                    }
                  }

                  Timer {
                    id: integerWriteTimer
                    interval: 400
                    onTriggered: root.saveSetting(fieldRow.key, Math.round(integerSlider.value))
                  }
                }

                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  width: 34
                  horizontalAlignment: Text.AlignRight
                  color: Theme.foreground
                  font.family: "JetBrains Mono"
                  font.pixelSize: 12
                  text: String(Math.round(integerSlider.value))
                  Accessible.name: qsTr("%1 value").arg(fieldRow.field.label)
                }
              }
            }

            Column {
              visible: fieldRow.field.type === "string"
              width: parent.width
              spacing: 6

              Text {
                width: parent.width
                text: fieldRow.field.label
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.foreground
                font.family: "Inter"
                font.pixelSize: 14
              }

              Text {
                visible: fieldRow.field.description !== undefined && fieldRow.field.description !== ""
                width: parent.width
                text: fieldRow.field.description || ""
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                color: Theme.mutedForeground
                font.family: "Inter"
                font.pixelSize: 12
              }

              Controls.TextField {
                id: stringInput

                width: parent.width
                implicitHeight: 34
                enabled: !root.invalidFile
                opacity: enabled ? 1 : 0.5
                color: Theme.foreground
                font.family: "JetBrains Mono"
                font.pixelSize: 12
                text: fieldRow.field.type === "string" ? String(root.fieldValue(fieldRow.field) || "") : ""
                placeholderTextColor: Theme.mutedForeground
                selectByMouse: true
                leftPadding: 10
                rightPadding: 10
                maximumLength: fieldRow.field.type === "string" ? fieldRow.field.maxLength : 120
                Accessible.name: fieldRow.field.label
                background: Rectangle {
                  radius: Ui.Tokens.radiusControl
                  color: Theme.neutral
                  border.width: 1
                  border.color: stringInput.activeFocus ? Theme.primary : Theme.border
                }
                onAccepted: root.saveSetting(fieldRow.key, text)
                onEditingFinished: root.saveSetting(fieldRow.key, text)
              }

              Text {
                visible: fieldRow.rowError !== ""
                width: parent.width
                text: fieldRow.rowError
                textFormat: Text.PlainText
                color: Theme.destructive
                font.family: "Inter"
                font.pixelSize: 12
              }
            }
          }
        }
      }

      Ui.PanelPill {
        label: qsTr("Reset to defaults")
        Accessible.name: qsTr("Reset plugin settings to defaults")
        enabled: !root.invalidFile
        onClicked: {
          root.lastEditedKey = "";
          root.failedKey = "";
          PluginSettings.reset(root.pluginId);
        }
      }
    }
  }
}
