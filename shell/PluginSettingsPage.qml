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
  property bool saveError: false

  function fieldValue(field): var {
    return root.values[field.key];
  }

  function entryLabel(field): string {
    return field.label || field.key;
  }

  Connections {
    target: PluginSettings
    function onSaveFailed(id: string): void {
      root.saveError = id === root.pluginId;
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
              checked: root.fieldValue(fieldRow.field) === true
              enabled: !root.invalidFile
              Accessible.name: fieldRow.field.label
              onToggled: PluginSettings.set(root.pluginId, fieldRow.key, checked)
            }

            Controls.ComboBox {
              visible: fieldRow.field.type === "enum"
              enabled: !root.invalidFile
              textRole: "label"
              valueRole: "value"
              model: fieldRow.field.options
              currentIndex: {
                for (let i = 0; i < fieldRow.field.options.length; i++) {
                  if (fieldRow.field.options[i].value === root.fieldValue(fieldRow.field)) return i;
                }
                return 0;
              }
              Accessible.name: fieldRow.field.label
              onActivated: index => PluginSettings.set(
                root.pluginId,
                fieldRow.key,
                fieldRow.field.options[index].value
              )
            }

            Row {
              visible: fieldRow.field.type === "integer"
              width: parent.width
              spacing: 8

              Controls.Slider {
                id: integerSlider

                width: parent.width - valueText.width - 8
                from: fieldRow.field.min
                to: fieldRow.field.max
                stepSize: 1
                value: root.fieldValue(fieldRow.field)
                enabled: !root.invalidFile
                Accessible.name: fieldRow.field.label
                onMoved: integerWriteTimer.restart()

                Timer {
                  id: integerWriteTimer
                  interval: 400
                  onTriggered: PluginSettings.set(
                    root.pluginId,
                    fieldRow.key,
                    Math.round(integerSlider.value)
                  )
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
              text: root.fieldValue(fieldRow.field)
              maximumLength: fieldRow.field.maxLength
              Accessible.name: fieldRow.field.label
              onAccepted: PluginSettings.set(root.pluginId, fieldRow.key, text)
              onEditingFinished: PluginSettings.set(root.pluginId, fieldRow.key, text)
            }

            Text {
              visible: root.saveError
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
          root.saveError = false;
          PluginSettings.reset(root.pluginId);
        }
      }
    }
  }
}
