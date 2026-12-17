import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "lib/battery.js" as BatteryLogic
import "ui" as Ui

// Power settings page: opt-in idle hibernation switch and delay spin box.
// Saves through Config.setKey and restores persisted values on save failure.
Item {
  id: root

  property bool saveError: false
  property bool reloadError: !Config.configValid
  property bool batterySaveError: false
  property bool pendingPowerSave: false
  property bool pendingBatterySave: false

  readonly property string activeError: root.saveError
    ? qsTr("Could not save the setting")
    : (root.reloadError ? qsTr("Config file has invalid values; showing active defaults") : "")

  width: parent.width
  implicitHeight: content.implicitHeight

  function syncFromConfig(): void {
    hibernateToggle.checked = Config.powerHibernateOnIdle;
    delaySpin.value = Config.powerHibernateAfterMinutes;
    if (!batteryWriteTimer.running) {
      lowSlider.value = Config.batteryLowWarning;
    }
    root.reloadError = !Config.configValid;
  }

  function writeLowWarning(): void {
    const rounded = Math.round(lowSlider.value);
    if (rounded === Config.batteryLowWarning) {
      return;
    }
    root.batterySaveError = false;
    root.pendingBatterySave = true;
    Config.setKey(["battery", "low_warning"], rounded);
  }

  function writeDelay(): void {
    const clamped = Math.max(1, Math.min(1440, Math.round(delaySpin.value)));
    if (delaySpin.value !== clamped) {
      delaySpin.value = clamped;
    }
    if (clamped === Config.powerHibernateAfterMinutes) {
      return;
    }
    root.saveError = false;
    root.pendingPowerSave = true;
    Config.setKey(["power", "hibernate_after_minutes"], clamped);
  }

  Component.onCompleted: syncFromConfig()

  Connections {
    target: Config

    function onPowerHibernateOnIdleChanged(): void {
      hibernateToggle.checked = Config.powerHibernateOnIdle;
    }

    function onPowerHibernateAfterMinutesChanged(): void {
      if (!writeTimer.running) {
        delaySpin.value = Config.powerHibernateAfterMinutes;
      }
    }

    function onBatteryLowWarningChanged(): void {
      if (!batteryWriteTimer.running) {
        lowSlider.value = Config.batteryLowWarning;
      }
    }

    function onSettingsChanged(): void {
      root.reloadError = !Config.configValid;
      root.pendingPowerSave = false;
      root.pendingBatterySave = false;
    }

    function onSaveFailed(): void {
      const batteryPending = root.pendingBatterySave
        || batteryWriteTimer.running
        || Math.round(lowSlider.value) !== Config.batteryLowWarning;
      const powerPending = root.pendingPowerSave || writeTimer.running || !batteryPending;
      writeTimer.stop();
      batteryWriteTimer.stop();
      root.pendingPowerSave = false;
      root.pendingBatterySave = false;
      if (powerPending) {
        root.saveError = true;
      }
      if (batteryPending) {
        root.batterySaveError = true;
        batteryErrorTimer.restart();
      }
      root.syncFromConfig();
    }
  }

  Timer {
    id: writeTimer

    interval: 400
    onTriggered: root.writeDelay()
  }

  Timer {
    id: batteryWriteTimer

    interval: 400
    onTriggered: root.writeLowWarning()
  }

  Timer {
    id: batteryErrorTimer

    interval: 3000
    repeat: false
    onTriggered: root.batterySaveError = false
  }

  Column {
    id: content

    width: parent.width
    spacing: 12

    SettingsCard {
      width: parent.width
      title: qsTr("Power")

      SettingsRow {
        width: parent.width
        label: qsTr("Hibernate on idle")
        description: qsTr("Request hibernation after the idle delay")

        Ui.Toggle {
          id: hibernateToggle

          checked: Config.powerHibernateOnIdle
          Accessible.name: qsTr("Hibernate on idle")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: {
            root.saveError = false;
            root.pendingPowerSave = true;
            Config.setKey(["power", "hibernate_on_idle"], checked);
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Hibernate after")
        description: qsTr("Minutes of inactivity (1 to 1440)")
        errorText: root.activeError

        Controls.SpinBox {
          id: delaySpin

          from: 1
          to: 1440
          stepSize: 1
          editable: true
          value: Config.powerHibernateAfterMinutes
          implicitWidth: 118
          implicitHeight: 34

          Accessible.role: Accessible.SpinBox
          Accessible.name: qsTr("Hibernate after idle (minutes)")
          Accessible.description: qsTr("%1 minutes").arg(delaySpin.value)

          textFromValue: (value, locale) => String(value)
          valueFromText: (text, locale) => {
            const parsed = parseInt(text.trim(), 10);
            if (!isFinite(parsed)) {
              return delaySpin.value;
            }
            return Math.max(delaySpin.from, Math.min(delaySpin.to, parsed));
          }

          onValueModified: writeTimer.restart()

          contentItem: TextInput {
            z: 2
            text: delaySpin.textFromValue(delaySpin.value, delaySpin.locale)
            font.family: "JetBrains Mono"
            font.pixelSize: 13
            color: Theme.foreground
            selectionColor: Theme.primary
            selectedTextColor: Theme.background
            horizontalAlignment: Qt.AlignHCenter
            verticalAlignment: Qt.AlignVCenter
            readOnly: !delaySpin.editable
            validator: delaySpin.validator
            inputMethodHints: Qt.ImhFormattedNumbersOnly
            selectByMouse: true
            onEditingFinished: {
              writeTimer.stop();
              root.writeDelay();
            }
          }

          up.indicator: Rectangle {
            x: delaySpin.mirrored ? 0 : parent.width - width
            height: parent.height
            implicitWidth: 30
            implicitHeight: 34
            radius: 6
            color: delaySpin.up.pressed ? Theme.surface : (upHover.hovered ? Theme.border : "transparent")

            HoverHandler {
              id: upHover
              cursorShape: Qt.PointingHandCursor
            }

            Text {
              anchors.centerIn: parent
              text: "+"
              font.family: "JetBrains Mono"
              font.pixelSize: 14
              color: delaySpin.value < delaySpin.to ? Theme.foreground : Theme.mutedForeground
            }
          }

          down.indicator: Rectangle {
            x: delaySpin.mirrored ? parent.width - width : 0
            height: parent.height
            implicitWidth: 30
            implicitHeight: 34
            radius: 6
            color: delaySpin.down.pressed ? Theme.surface : (downHover.hovered ? Theme.border : "transparent")

            HoverHandler {
              id: downHover
              cursorShape: Qt.PointingHandCursor
            }

            Text {
              anchors.centerIn: parent
              text: "-"
              font.family: "JetBrains Mono"
              font.pixelSize: 14
              color: delaySpin.value > delaySpin.from ? Theme.foreground : Theme.mutedForeground
            }
          }

          background: Rectangle {
            implicitWidth: 118
            implicitHeight: 34
            radius: 8
            color: Theme.neutral
            border.width: 1
            border.color: delaySpin.activeFocus ? Theme.primary : Theme.border
          }
        }
      }
    }

    SettingsCard {
      width: parent.width
      title: qsTr("Battery")

      SettingsRow {
        width: parent.width
        label: qsTr("Low warning")
        description: qsTr("5 to 50 %")

        RowLayout {
          spacing: 8

          Text {
            Layout.alignment: Qt.AlignVCenter
            color: Theme.foreground
            font.family: "JetBrains Mono"
            font.pixelSize: 13
            text: Math.round(lowSlider.value) + " %"
          }

          Ui.Slider {
            id: lowSlider

            Layout.alignment: Qt.AlignVCenter
            from: 5
            to: 50
            keyStep: 1
            value: Config.batteryLowWarning
            accessibleName: qsTr("Low warning")
            accessibleDescription: qsTr("Battery low warning, %1 percent").arg(Math.round(value))
            onMoved: {
              if (!pressed) {
                batteryWriteTimer.restart();
              }
            }
            onPressedChanged: {
              if (!pressed) {
                batteryWriteTimer.stop();
                root.writeLowWarning();
              }
            }
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Default power profile")
        description: qsTr("Applied at startup")

        RowLayout {
          spacing: 6

          Repeater {
            model: BatteryLogic.PROFILES

            Controls.AbstractButton {
              id: profileChip

              required property var modelData

              readonly property bool isActive: Config.batteryDefaultProfile === modelData.id

              implicitHeight: 28
              leftPadding: 14
              rightPadding: 14
              topPadding: 0
              bottomPadding: 0
              focusPolicy: Qt.StrongFocus
              hoverEnabled: true
              Accessible.role: Accessible.Button
              Accessible.name: modelData.label
              Accessible.description: qsTr("Default power profile, %1").arg(modelData.label)

              onClicked: {
                root.batterySaveError = false;
                root.pendingBatterySave = true;
                Config.setKey(["battery", "default_profile"], modelData.id);
              }
              Keys.onPressed: event => {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                  profileChip.clicked();
                  event.accepted = true;
                }
              }

              HoverHandler {
                cursorShape: Qt.PointingHandCursor
              }

              contentItem: Text {
                color: profileChip.isActive ? Theme.primary : Theme.foreground
                font.family: "Inter"
                font.pixelSize: 12
                font.weight: profileChip.isActive ? Font.DemiBold : Font.Normal
                text: profileChip.modelData.label
                verticalAlignment: Text.AlignVCenter

                Behavior on color {
                  Ui.EaseColor {
                    kind: "hover"
                    surface: "popover"
                  }
                }
              }

              background: Rectangle {
                radius: height / 2
                color: profileChip.isActive ? Qt.alpha(Theme.primary, 0.15) : Theme.border
                border.width: profileChip.visualFocus ? 2 : 0
                border.color: Theme.primary

                Behavior on color {
                  Ui.EaseColor {
                    kind: "hover"
                    surface: "popover"
                  }
                }
              }
            }
          }
        }
      }
    }

    Item {
      width: parent.width
      height: 16

      Text {
        anchors.centerIn: parent
        color: Theme.destructive
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("Could not save the setting")
        opacity: root.batterySaveError ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
          Ui.EaseNumber {
            kind: "hover"
            surface: "popover"
          }
        }
      }
    }
  }
}
