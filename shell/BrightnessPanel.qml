pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "lib/brightness.js" as BrightnessLogic
import "ui" as Ui

// Brightness panel: one card per display with a slider, plus the night light card.
Panel {
  id: root

  panelId: "brightness"
  title: qsTr("Brightness")
  contentWidth: 288

  readonly property var rows: Brightness.displays
  readonly property string header: Brightness.headerPercent
  readonly property bool looking: Brightness.lookupPending || Brightness.ddcPending
  readonly property bool hasAdjustable: {
    for (let i = 0; i < rows.length; i++) {
      if (rows[i].kind === "backlight" || rows[i].kind === "ddc") {
        return true;
      }
    }
    return false;
  }

  trailing: Text {
    color: Theme.mutedForeground
    font.family: "JetBrains Mono"
    font.pixelSize: 13
    text: root.header
  }

  onOpenChanged: {
    Brightness.track(open);
  }

  ColumnLayout {
    width: root.contentWidth
    spacing: 12

    Ui.PanelStateCard {
      visible: !root.hasAdjustable && !root.looking
      iconName: "sun"
      message: qsTr("No adjustable displays found")
      actionLabel: qsTr("Refresh displays")
      onActionTriggered: Brightness.refreshAll()
    }

    Repeater {
      model: root.rows

      Rectangle {
        id: displayCard

        required property int index
        required property var modelData
        readonly property var st: Brightness.stateFor(modelData.name)

        visible: (root.hasAdjustable || root.looking) && (modelData.kind === "backlight" || modelData.kind === "ddc" || modelData.kind === "pending" || modelData.kind === "unsupported")
        Layout.fillWidth: true
        implicitHeight: cardColumn.implicitHeight + 24
        radius: 12
        color: Theme.elevated
        border.width: 1
        border.color: Theme.border
        opacity: 0

        Component.onCompleted: {
          if (Motion.speed("panel") === 0) {
            opacity = 1;
          } else {
            showAnim.restart();
          }
        }

        SequentialAnimation {
          id: showAnim
          PauseAnimation {
            duration: Motion.stagger(index, Motion.cascadeStepMs, "panel")
          }
          NumberAnimation {
            target: displayCard
            property: "opacity"
            to: 1
            duration: Motion.duration(Motion.blendMs, "panel")
          }
        }

        ColumnLayout {
          id: cardColumn
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.margins: 12
          spacing: 10

          RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
              Layout.fillWidth: true
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 13
              font.weight: Font.Medium
              text: modelData.name
              textFormat: Text.PlainText
              elide: Text.ElideRight
            }

            Text {
              color: Theme.mutedForeground
              font.family: "JetBrains Mono"
              font.pixelSize: 13
              text: displayCard.st.percent !== null ? Math.round(displayCard.st.percent) + "%" : "--"
            }
          }

          RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Ui.Icon {
              name: "sun"
              tint: Theme.foreground
            }

            Ui.Slider {
              id: displaySlider
              Layout.fillWidth: true
              enabled: (modelData.kind === "backlight" || modelData.kind === "ddc") && displayCard.st.percent !== null && !displayCard.st.loading
              accessibleName: modelData.name + " brightness"
              Accessible.description: (displayCard.st.percent !== null ? Math.round(displayCard.st.percent) + "%" : "")
              Binding {
                target: displaySlider
                property: "value"
                value: displayCard.st.percent !== null ? Math.max(0.01, displayCard.st.percent / 100) : 0.01
                when: !displaySlider.pressed
              }
              onPressedChanged: Brightness.setDragging(modelData.name, pressed)
              onMoved: {
                const pct = Math.max(1, Math.round(value * 100));
                Brightness.setPercent(modelData.name, pct);
              }
              Keys.onLeftPressed: {
                const cur = displayCard.st.percent !== null ? displayCard.st.percent : 50;
                Brightness.setPercent(modelData.name, BrightnessLogic.stepPercent(cur, -1));
              }
              Keys.onRightPressed: {
                const cur = displayCard.st.percent !== null ? displayCard.st.percent : 50;
                Brightness.setPercent(modelData.name, BrightnessLogic.stepPercent(cur, 1));
              }
            }
          }

          Ui.StateRow {
            visible: displayCard.st.loading
            message: qsTr("Reading brightness...")
            spinning: true
          }

          Ui.StateRow {
            visible: modelData.kind === "unsupported"
            iconName: "circle-alert"
            iconTint: Theme.destructive
            message: modelData.kind === "unsupported" && Brightness.ddcMissing ? qsTr("DDC/CI is not available") : qsTr("Brightness cannot be changed")
          }

          Ui.StateRow {
            visible: displayCard.st.error !== ""
            iconName: "circle-alert"
            iconTint: Theme.destructive
            message: displayCard.st.error
            actionLabel: qsTr("Retry")
            onActionTriggered: Brightness.retryDisplay(modelData.name)
          }
        }
      }
    }

    Rectangle {
      Layout.fillWidth: true
      implicitHeight: nightRow.implicitHeight + 24
      radius: 12
      color: Theme.elevated
      border.width: 1
      border.color: Theme.border

      RowLayout {
        id: nightRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 10

        Rectangle {
          width: 32
          height: 32
          radius: 16
          color: Brightness.nightLightOn ? Qt.alpha(Theme.primary, 0.2) : Theme.elevated
          border.width: 1
          border.color: Theme.border

          Ui.Icon {
            anchors.centerIn: parent
            name: "moon"
            tint: Brightness.nightLightOn ? Theme.primary : Theme.foreground
          }

          Behavior on color {
            enabled: Motion.speed("panel") !== 0
            ColorAnimation {
              duration: Motion.duration(Motion.blendMs, "panel")
            }
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 2

          Text {
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 13
            font.weight: Font.Medium
            text: qsTr("Night light")
          }

          Text {
            color: Brightness.nightLightFailed ? Theme.destructive : Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            text: Brightness.nightLightFailed ? qsTr("Night light unavailable") : qsTr("Sunset to sunrise")
          }
        }

        Ui.Toggle {
          checked: Brightness.nightLightOn
          Accessible.name: qsTr("Night light")
          Accessible.description: qsTr("From %1 to %2, %3 kelvin").arg(Config.nightLightSunset).arg(Config.nightLightSunrise).arg(Config.nightLightTemperature)
          onToggled: Brightness.toggleNightLight(checked)
        }
      }
    }
  }
}
