pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell.Services.UPower
import "lib/battery.js" as BatteryLogic
import "ui" as Ui

// Battery panel: charge card, power profile cards and detail rows for the
// laptop battery, plus a footer that opens the Power settings page.
Panel {
  id: root

  panelId: "battery"
  title: qsTr("Battery")
  contentWidth: 308

  signal settingsRequested()

  readonly property bool isLow: BatteryState.state === "low"
  readonly property bool ready: BatteryState.displayDevice.ready
  readonly property bool profilesDisabled: !BatteryState.profilesAvailable
  readonly property string degraded: BatteryLogic.degradedText(BatteryState.degradation)

  trailing: Rectangle {
    implicitWidth: 84
    implicitHeight: 20
    radius: 10
    color: root.isLow ? Qt.alpha(Theme.destructive, 0.15)
      : BatteryState.state === "pending" ? Theme.border
      : Qt.alpha(Theme.primary, 0.15)

    Row {
      anchors.centerIn: parent
      spacing: 4

      Ui.Icon {
        visible: root.isLow
        anchors.verticalCenter: parent.verticalCenter
        width: 12
        height: 12
        name: "battery-warning"
        tint: Theme.destructive
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        color: root.isLow ? Theme.destructive
          : BatteryState.state === "pending" ? Theme.mutedForeground
          : Theme.primary
        font.family: "Inter"
        font.pixelSize: 12
        font.weight: Font.DemiBold
        text: BatteryState.badge
        Accessible.role: Accessible.StaticText
        Accessible.name: BatteryState.badge
      }
    }
  }

  Connections {
    target: BatteryState
    function onPresentChanged(): void {
      if (!BatteryState.present && root.open) {
        root.closeNow();
      }
    }
  }

  ColumnLayout {
    width: root.contentWidth
    spacing: 8

    Text {
      visible: !root.ready
      Layout.fillWidth: true
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 13
      text: qsTr("Reading battery...")
      Accessible.role: Accessible.StaticText
      Accessible.name: qsTr("Reading battery...")
    }

    Ui.Reveal {
      Layout.fillWidth: true
      shown: false
      surface: "panel"
      delayIndex: 0
      Component.onCompleted: shown = Qt.binding(() => root.open && root.ready)

      Rectangle {
        width: parent.width
        implicitHeight: chargeRow.implicitHeight + 32
        radius: 12
        color: Theme.elevated
        border.width: 1
        border.color: Theme.border

        ColumnLayout {
          id: chargeRow

          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.margins: 16
          spacing: 8

          RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
              Layout.alignment: Qt.AlignVCenter
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 32
              font.weight: Font.Bold
              text: BatteryState.percent + "%"
              Accessible.role: Accessible.StaticText
              Accessible.name: BatteryState.percent + "%"
            }

            Text {
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
              horizontalAlignment: Text.AlignRight
              color: Theme.mutedForeground
              font.family: "Inter"
              font.pixelSize: 12
              text: BatteryState.remaining
            }
          }

          Rectangle {
            Layout.fillWidth: true
            implicitHeight: 8
            radius: 4
            color: Theme.border

            Rectangle {
              anchors.left: parent.left
              anchors.top: parent.top
              anchors.bottom: parent.bottom
              width: Math.round(parent.width * Math.max(0, Math.min(100, BatteryState.percent)) / 100)
              radius: 4
              color: root.isLow ? Theme.destructive : Theme.primary

              Behavior on width {
                Ui.EaseNumber {
                  kind: "hover"
                  surface: "panel"
                }
              }

              Behavior on color {
                Ui.EaseColor {
                  kind: "hover"
                  surface: "panel"
                }
              }
            }
          }
        }
      }
    }

    Ui.Reveal {
      Layout.fillWidth: true
      shown: false
      surface: "panel"
      delayIndex: 1
      Component.onCompleted: shown = Qt.binding(() => root.open && root.ready)

      Rectangle {
        width: parent.width
        implicitHeight: profileCol.implicitHeight + 24
        radius: 12
        color: Theme.elevated
        border.width: 1
        border.color: Theme.border

        ColumnLayout {
          id: profileCol

          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.margins: 12
          spacing: 6

          Text {
            Layout.fillWidth: true
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 13
            font.weight: Font.DemiBold
            text: qsTr("Power profile")
            Accessible.role: Accessible.Heading
            Accessible.name: qsTr("Power profile")
          }

          RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
              id: profileRepeater

              model: BatteryLogic.PROFILES

              Controls.AbstractButton {
                id: profileCard

                required property int index
                required property var modelData

                readonly property string chip: BatteryLogic.chipState(
                  modelData.id, BatteryState.profileId,
                  PowerProfiles.hasPerformanceProfile, BatteryState.profilesAvailable)
                readonly property bool isActive: chip === "active"

                Layout.fillWidth: true
                implicitHeight: 60
                enabled: chip !== "disabled"
                opacity: chip === "disabled" ? 0.4 : 1
                focusPolicy: chip === "disabled" ? Qt.NoFocus : Qt.StrongFocus
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.label
                Accessible.checked: profileCard.isActive
                Accessible.description: chip === "disabled"
                  ? (BatteryState.profilesAvailable ? qsTr("Not supported on this device")
                    : qsTr("Power profiles are not available"))
                  : modelData.label

                onClicked: BatteryState.setProfile(modelData.id)
                Keys.onPressed: event => {
                  if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    profileCard.clicked();
                    event.accepted = true;
                  } else if (event.key === Qt.Key_Left) {
                    root.focusProfile(profileCard.index - 1);
                    event.accepted = true;
                  } else if (event.key === Qt.Key_Right) {
                    root.focusProfile(profileCard.index + 1);
                    event.accepted = true;
                  }
                }

                HoverHandler {
                  cursorShape: profileCard.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                }

                background: Rectangle {
                  radius: 8
                  color: profileCard.isActive ? Qt.alpha(Theme.primary, 0.15) : Theme.elevated
                  border.width: profileCard.visualFocus ? 2 : 1
                  border.color: profileCard.visualFocus || profileCard.isActive ? Theme.primary : Theme.border

                  Behavior on color {
                    Ui.EaseColor {
                      kind: "hover"
                      surface: "panel"
                    }
                  }
                }

                contentItem: ColumnLayout {
                  spacing: 4

                  Ui.Icon {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 16
                    Layout.preferredHeight: 16
                    name: profileCard.modelData.icon
                    tint: profileCard.isActive ? Theme.primary : Theme.foreground
                  }

                  Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    color: profileCard.isActive ? Theme.primary : Theme.foreground
                    font.family: "Inter"
                    font.pixelSize: 12
                    text: profileCard.modelData.label
                    Accessible.ignored: true
                  }
                }
              }
            }
          }

          Text {
            visible: root.profilesDisabled && root.ready
            Layout.fillWidth: true
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            text: qsTr("Power profiles are not available")
            Accessible.role: Accessible.StaticText
            Accessible.name: qsTr("Power profiles are not available")
          }

          Text {
            visible: root.degraded !== "" && root.ready
            Layout.fillWidth: true
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            text: root.degraded
            Accessible.role: Accessible.StaticText
            Accessible.name: root.degraded
          }
        }
      }
    }

    Ui.Reveal {
      Layout.fillWidth: true
      shown: false
      surface: "panel"
      delayIndex: 2
      Component.onCompleted: shown = Qt.binding(() => root.open && root.ready)

      Rectangle {
        width: parent.width
        implicitHeight: detailsCol.implicitHeight + 24
        radius: 12
        color: Theme.elevated
        border.width: 1
        border.color: Theme.border

        ColumnLayout {
          id: detailsCol

          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.margins: 12
          spacing: 0

          DetailRow {
            label: qsTr("Health")
            value: BatteryState.health === "" ? qsTr("n/a") : BatteryState.health
          }

          DetailRow {
            label: qsTr("Cycles")
            readonly property string cyclesLabel: BatteryLogic.cyclesText(BatteryState.cycles)
            value: cyclesLabel === "" ? qsTr("n/a") : cyclesLabel
          }

          DetailRow {
            label: qsTr("Power draw")
            value: BatteryState.draw === "" ? qsTr("n/a") : BatteryState.draw
          }
        }
      }
    }

    Ui.Reveal {
      Layout.fillWidth: true
      shown: false
      surface: "panel"
      delayIndex: 3
      Component.onCompleted: shown = Qt.binding(() => root.open && root.ready)

      Item {
        width: root.contentWidth
        implicitHeight: footerPill.implicitHeight

        Ui.PanelPill {
          id: footerPill

          x: Math.round((parent.width - width) / 2)
          iconName: "settings"
          label: qsTr("Power settings")
          onClicked: root.settingsRequested()
        }
      }
    }
  }

  component DetailRow: RowLayout {
    required property string label
    required property string value

    Layout.fillWidth: true
    implicitHeight: 28
    spacing: 8

    Text {
      Layout.fillWidth: true
      Layout.alignment: Qt.AlignVCenter
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      text: label
      Accessible.ignored: true
    }

    Text {
      Layout.alignment: Qt.AlignVCenter
      color: Theme.foreground
      font.family: "JetBrains Mono"
      font.pixelSize: 12
      text: value
      Accessible.role: Accessible.StaticText
      Accessible.name: label + " " + value
    }
  }

  function focusProfile(index: int): void {
    const count = profileRepeater.count;
    if (count === 0) {
      return;
    }
    const next = ((index % count) + count) % count;
    for (let i = 0; i < count; i++) {
      const card = profileRepeater.itemAt((next + i) % count);
      if (card && card.enabled) {
        card.forceActiveFocus();
        return;
      }
    }
  }
}
