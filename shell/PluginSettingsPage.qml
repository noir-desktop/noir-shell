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

  function entryLabel(field): string {
    return field.label || field.key;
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

      Item {
        width: parent.width
        height: 44

        Column {
          anchors.left: parent.left
          anchors.right: headerToggle.left
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2

          Text {
            width: parent.width
            text: root.entry ? root.entry.name : root.pluginId
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            elide: Text.ElideRight
          }

          Text {
            visible: root.entry && root.entry.version !== ""
            width: parent.width
            text: root.entry ? "v" + root.entry.version : ""
            color: Theme.mutedForeground
            font.family: "JetBrains Mono"
            font.pixelSize: 12
          }
        }

        Ui.Toggle {
          id: headerToggle

          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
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

          width: parent.width
          implicitHeight: rowColumn.implicitHeight

          Column {
            id: rowColumn

            width: parent.width
            spacing: 6

            Text {
              width: parent.width
              text: fieldRow.field.label
              textFormat: Text.PlainText
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 14
              Accessible.name: fieldRow.field.label
            }

            Text {
              visible: fieldRow.field.description !== undefined
              width: parent.width
              text: fieldRow.field.description || ""
              textFormat: Text.PlainText
              wrapMode: Text.WordWrap
              color: Theme.mutedForeground
              font.family: "Inter"
              font.pixelSize: 12
            }

            Ui.Toggle {
              visible: fieldRow.field.type === "boolean"
              checked: fieldRow.field.type === "boolean" && root.fieldValue(fieldRow.field) === true
              enabled: !root.invalidFile
              Accessible.name: fieldRow.field.label
              onToggled: root.saveSetting(fieldRow.key, checked)
            }

            Controls.ComboBox {
              visible: fieldRow.field.type === "enum"
              enabled: !root.invalidFile
              textRole: "label"
              valueRole: "value"
              model: fieldRow.field.type === "enum" ? (fieldRow.field.options || []) : []
              currentIndex: {
                if (fieldRow.field.type !== "enum" || !Array.isArray(fieldRow.field.options)) return 0;
                const val = root.fieldValue(fieldRow.field);
                for (let i = 0; i < fieldRow.field.options.length; i++) {
                  if (fieldRow.field.options[i].value === val) return i;
                }
                return 0;
              }
              Accessible.name: fieldRow.field.label
              onActivated: index => {
                if (Array.isArray(fieldRow.field.options) && fieldRow.field.options[index]) {
                  root.saveSetting(fieldRow.key, fieldRow.field.options[index].value);
                }
              }
            }

            Row {
              visible: fieldRow.field.type === "integer"
              width: parent.width
              spacing: 8

              Controls.Slider {
                id: integerSlider

                width: parent.width - valueText.width - 8
                from: fieldRow.field.type === "integer" ? fieldRow.field.min : 0
                to: fieldRow.field.type === "integer" ? fieldRow.field.max : 1
                stepSize: 1
                value: fieldRow.field.type === "integer" ? Number(root.fieldValue(fieldRow.field)) : 0
                enabled: !root.invalidFile
                Accessible.name: fieldRow.field.label
                onMoved: integerWriteTimer.restart()

                Timer {
                  id: integerWriteTimer
                  interval: 400
                  onTriggered: root.saveSetting(fieldRow.key, Math.round(integerSlider.value))
                }
              }

              Text {
                id: valueText
                width: 48
                horizontalAlignment: Text.AlignRight
                color: Theme.foreground
                font.family: "JetBrains Mono"
                font.pixelSize: 12
                text: String(Math.round(integerSlider.value))
                Accessible.name: qsTr("%1 value").arg(fieldRow.field.label)
              }
            }

            Controls.TextField {
              visible: fieldRow.field.type === "string"
              width: parent.width
              enabled: !root.invalidFile
              text: fieldRow.field.type === "string" ? String(root.fieldValue(fieldRow.field) || "") : ""
              maximumLength: fieldRow.field.type === "string" ? fieldRow.field.maxLength : 120
              Accessible.name: fieldRow.field.label
              onAccepted: root.saveSetting(fieldRow.key, text)
              onEditingFinished: root.saveSetting(fieldRow.key, text)
            }

            Text {
              visible: root.failedKey === fieldRow.key || root.failedKey === "__all__"
              width: parent.width
              text: qsTr("Could not save the setting")
              color: Theme.destructive
              font.family: "Inter"
              font.pixelSize: 12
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
