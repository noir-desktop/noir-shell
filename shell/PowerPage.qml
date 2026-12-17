import QtQuick
import QtQuick.Controls as Controls
import "ui" as Ui

// Power settings page: opt-in idle hibernation switch and delay spin box.
// Saves through Config.setKey and restores persisted values on save failure.
Item {
  id: root

  property bool saveError: false
  property bool reloadError: !Config.configValid

  readonly property string activeError: root.saveError
    ? qsTr("Could not save the setting")
    : (root.reloadError ? qsTr("Config file has invalid values; showing active defaults") : "")

  width: parent.width
  implicitHeight: content.implicitHeight

  function syncFromConfig(): void {
    hibernateToggle.checked = Config.powerHibernateOnIdle;
    delaySpin.value = Config.powerHibernateAfterMinutes;
    root.reloadError = !Config.configValid;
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

    function onSettingsChanged(): void {
      root.reloadError = !Config.configValid;
    }

    function onSaveFailed(): void {
      writeTimer.stop();
      root.saveError = true;
      root.syncFromConfig();
    }
  }

  Timer {
    id: writeTimer

    interval: 400
    onTriggered: root.writeDelay()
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
  }
}
