pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "lib/calendar.js" as CalendarLogic
import "ui" as Ui

// Settings page for the built-in Date/Time (clock) and Weather items,
// split into Bar settings and Widget settings.
Item {
  id: root

  width: parent ? parent.width : 488
  implicitHeight: content.implicitHeight

  readonly property string pageId: SettingsPages.activeId === "weather" ? "weather" : "clock"
  readonly property bool isClock: pageId === "clock"

  Column {
    id: content

    width: parent.width
    spacing: 12

    SettingsCard {
      width: parent.width
      title: root.isClock ? qsTr("Bar") : qsTr("Bar")

      ColumnLayout {
        width: parent.width
        spacing: 8

        Text {
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          font.weight: Font.Medium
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

            Ui.PanelPill {
              id: barOption

              required property var modelData
              readonly property string currentVal: root.isClock ? Config.barClockFormat : Config.weatherUnits

              Layout.fillWidth: true
              label: barOption.modelData.label
              accentBorder: currentVal === barOption.modelData.value
              Accessible.role: Accessible.RadioButton
              Accessible.checked: accentBorder
              onClicked: {
                if (root.isClock) {
                  Config.setKeys([
                    { path: ["bar", "clock_format"], value: barOption.modelData.value },
                    { path: ["bar", "clock_custom_format"], value: "" }
                  ]);
                } else {
                  Config.setKey(["weather", "units"], barOption.modelData.value);
                }
              }
            }
          }
        }

        RowLayout {
          visible: root.isClock
          Layout.fillWidth: true
          spacing: 8

          Text {
            Layout.fillWidth: true
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            font.weight: Font.Medium
            text: qsTr("Show date")
          }

          Ui.Toggle {
            checked: Config.barClockShowDate
            Accessible.name: qsTr("Show date on bar")
            onToggled: Config.setKeys([
              { path: ["bar", "clock_show_date"], value: checked },
              { path: ["bar", "clock_custom_format"], value: "" }
            ])
          }
        }

        RowLayout {
          visible: root.isClock
          Layout.fillWidth: true
          spacing: 8

          Text {
            Layout.fillWidth: true
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            font.weight: Font.Medium
            text: qsTr("Show seconds")
          }

          Ui.Toggle {
            checked: Config.barClockShowSeconds
            Accessible.name: qsTr("Show seconds on bar")
            onToggled: Config.setKeys([
              { path: ["bar", "clock_show_seconds"], value: checked },
              { path: ["bar", "clock_custom_format"], value: "" }
            ])
          }
        }

        Text {
          visible: root.isClock
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          font.weight: Font.Medium
          text: qsTr("Custom format")
        }

        Controls.TextField {
          id: customFormatInput

          readonly property string activeDefaultPattern: CalendarLogic.defaultBarPattern(
            Qt.locale(), Config.barClockFormat, Config.barClockShowDate, Config.barClockShowSeconds)

          visible: root.isClock
          Layout.fillWidth: true
          implicitHeight: 34
          color: Theme.foreground
          font.family: "JetBrains Mono"
          font.pixelSize: 12
          text: Config.barClockCustomFormat !== "" ? Config.barClockCustomFormat : activeDefaultPattern
          placeholderText: qsTr("e.g. HH:mm:ss DD/MM/YYYY")
          placeholderTextColor: Theme.mutedForeground
          selectByMouse: true
          maximumLength: 48
          leftPadding: 10
          rightPadding: 10
          Accessible.name: qsTr("Custom clock format")
          background: Rectangle {
            radius: 8
            color: Theme.neutral
            border.width: 1
            border.color: customFormatInput.activeFocus ? Theme.primary : Theme.border
          }
          Timer {
            id: customFormatTimer
            interval: 300
            onTriggered: Config.setKey(["bar", "clock_custom_format"], customFormatInput.text.trim())
          }
          function commitCustomFormat(): void {
            customFormatTimer.stop();
            const trimmed = text.trim();
            if (Config.barClockCustomFormat === "" && trimmed === activeDefaultPattern) {
              return;
            }
            Config.setKey(["bar", "clock_custom_format"], trimmed);
          }
          onTextEdited: customFormatTimer.restart()
          onEditingFinished: commitCustomFormat()
          onAccepted: {
            customFormatTimer.stop();
            Config.setKey(["bar", "clock_custom_format"], text.trim());
          }
        }

        Text {
          visible: root.isClock
          Layout.fillWidth: true
          wrapMode: Text.WordWrap
          color: Theme.faintForeground
          font.family: "Inter"
          font.pixelSize: 11
          text: qsTr("Tokens: HH, hh, mm, ss, DD, MM, YYYY, YY, AP. Leave empty to use options above.")
        }
      }
    }

    SettingsCard {
      width: parent.width
      title: root.isClock ? qsTr("Widget") : qsTr("Widget")

      BuiltinWidgetSettings {
        width: parent.width
        cardId: root.pageId
      }
    }
  }
}
