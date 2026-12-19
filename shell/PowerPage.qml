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
    lockToggle.checked = Config.powerLockOnIdle;
    lockDelaySpin.value = Config.powerLockAfterMinutes;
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

  function writeMinutesDelay(spinBox, keyName, currentValue): void {
    const clamped = Math.max(1, Math.min(1440, Math.round(spinBox.value)));
    if (spinBox.value !== clamped) {
      spinBox.value = clamped;
    }
    if (clamped === currentValue) {
      return;
    }
    root.saveError = false;
    root.pendingPowerSave = true;
    Config.setKey(["power", keyName], clamped);
  }

  function writeLockDelay(): void {
    writeMinutesDelay(lockDelaySpin, "lock_after_minutes", Config.powerLockAfterMinutes);
  }

  function writeDelay(): void {
    writeMinutesDelay(delaySpin, "hibernate_after_minutes", Config.powerHibernateAfterMinutes);
  }

  Component.onCompleted: syncFromConfig()

  Connections {
    target: Config

    function onPowerLockOnIdleChanged(): void {
      lockToggle.checked = Config.powerLockOnIdle;
    }

    function onPowerLockAfterMinutesChanged(): void {
      if (!lockWriteTimer.running) {
        lockDelaySpin.value = Config.powerLockAfterMinutes;
      }
    }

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
      const powerPending = root.pendingPowerSave || lockWriteTimer.running || writeTimer.running || !batteryPending;
      lockWriteTimer.stop();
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
    id: lockWriteTimer

    interval: 400
    onTriggered: root.writeLockDelay()
  }

  Timer {
    id: writeTimer

    interval: 400
    onTriggered: root.writeDelay()
  }

  component MinutesSpinBox: Controls.SpinBox {
    id: spinControl

    property string accessibleNameText: ""

    signal commitRequested()

    from: 1
    to: 1440
    stepSize: 1
    editable: true
    implicitWidth: 118
    implicitHeight: 34

    Accessible.role: Accessible.SpinBox
    Accessible.name: spinControl.accessibleNameText
    Accessible.description: qsTr("%1 minutes").arg(spinControl.value)

    textFromValue: (value, locale) => String(value)
    valueFromText: (text, locale) => {
      const parsed = parseInt(text.trim(), 10);
      if (!isFinite(parsed)) {
        return spinControl.value;
      }
      return Math.max(spinControl.from, Math.min(spinControl.to, parsed));
    }

    contentItem: TextInput {
      z: 2
      text: spinControl.textFromValue(spinControl.value, spinControl.locale)
      font.family: "JetBrains Mono"
      font.pixelSize: 13
      color: Theme.foreground
      selectionColor: Theme.primary
      selectedTextColor: Theme.background
      horizontalAlignment: Qt.AlignHCenter
      verticalAlignment: Qt.AlignVCenter
      readOnly: !spinControl.editable
      validator: spinControl.validator
      inputMethodHints: Qt.ImhFormattedNumbersOnly
      selectByMouse: true
      onEditingFinished: spinControl.commitRequested()
    }

    up.indicator: Rectangle {
      x: spinControl.mirrored ? 0 : parent.width - width
      height: parent.height
      implicitWidth: 30
      implicitHeight: 34
      radius: 6
      color: spinControl.up.pressed ? Theme.surface : (upHover.hovered ? Theme.border : "transparent")

      HoverHandler {
        id: upHover
        cursorShape: Qt.PointingHandCursor
      }

      Text {
        anchors.centerIn: parent
        text: "+"
        font.family: "JetBrains Mono"
        font.pixelSize: 14
        color: spinControl.value < spinControl.to ? Theme.foreground : Theme.mutedForeground
      }
    }

    down.indicator: Rectangle {
      x: spinControl.mirrored ? parent.width - width : 0
      height: parent.height
      implicitWidth: 30
      implicitHeight: 34
      radius: 6
      color: spinControl.down.pressed ? Theme.surface : (downHover.hovered ? Theme.border : "transparent")

      HoverHandler {
        id: downHover
        cursorShape: Qt.PointingHandCursor
      }

      Text {
        anchors.centerIn: parent
        text: "-"
        font.family: "JetBrains Mono"
        font.pixelSize: 14
        color: spinControl.value > spinControl.from ? Theme.foreground : Theme.mutedForeground
      }
    }

    background: Rectangle {
      implicitWidth: 118
      implicitHeight: 34
      radius: 8
      color: Theme.neutral
      border.width: 1
      border.color: spinControl.activeFocus ? Theme.primary : Theme.border
    }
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
        label: qsTr("Lock on idle")
        description: qsTr("Lock the screen after the idle delay")

        Ui.Toggle {
          id: lockToggle

          checked: Config.powerLockOnIdle
          Accessible.name: qsTr("Lock on idle")
          Accessible.description: checked ? qsTr("Enabled") : qsTr("Disabled")
          onToggled: {
            root.saveError = false;
            root.pendingPowerSave = true;
            Config.setKey(["power", "lock_on_idle"], checked);
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Lock after")
        description: qsTr("Minutes of inactivity (1 to 1440)")

        MinutesSpinBox {
          id: lockDelaySpin

          value: Config.powerLockAfterMinutes
          accessibleNameText: qsTr("Lock after idle (minutes)")
          onValueModified: lockWriteTimer.restart()
          onCommitRequested: {
            lockWriteTimer.stop();
            root.writeLockDelay();
          }
        }
      }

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

        MinutesSpinBox {
          id: delaySpin

          value: Config.powerHibernateAfterMinutes
          accessibleNameText: qsTr("Hibernate after idle (minutes)")
          onValueModified: writeTimer.restart()
          onCommitRequested: {
            writeTimer.stop();
            root.writeDelay();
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
