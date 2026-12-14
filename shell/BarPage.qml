import QtQuick
import QtQuick.Controls as Controls
import "lib/settings.js" as SettingsLogic
import "ui" as Ui

// Bar settings page: one card with the Height row. The slider holds a draft
// value and writes through Config.setKey on release or 400 ms after the last
// key or wheel step, so the bar does not resize on every pixel.
Item {
  id: root

  property bool saveError: false
  property int draft: Config.barHeight

  width: parent.width
  implicitHeight: pageColumn.implicitHeight

  function writeHeight(): void {
    const next = SettingsLogic.clampHeight(heightSlider.value);
    if (next === null || next === Config.barHeight) {
      return;
    }
    Config.setKey(["bar", "height"], next);
  }

  Component.onCompleted: {
    heightSlider.value = Config.barHeight;
    root.draft = Config.barHeight;
  }

  Connections {
    target: Config

    function onBarHeightChanged(): void {
      if (!heightSlider.pressed && !writeTimer.running) {
        heightSlider.value = Config.barHeight;
        root.draft = Config.barHeight;
      }
    }

    function onSaveFailed(): void {
      root.saveError = true;
    }
  }

  Column {
    id: pageColumn

    width: parent.width
    spacing: 8

  SettingsCard {
    id: card

    width: parent.width
    title: qsTr("Bar")

    SettingsRow {
      width: parent.width
      label: qsTr("Height")
      description: qsTr("16 to 120 px")
      errorText: root.saveError ? qsTr("Could not save the setting") : ""

      Row {
        spacing: 12

        Ui.Slider {
          id: heightSlider

          anchors.verticalCenter: parent.verticalCenter
          width: 240
          from: 16
          to: 120
          stepSize: 1
          keyStep: 1
          snapMode: Controls.Slider.SnapAlways
          accessibleName: qsTr("Bar height")
          accessibleDescription: SettingsLogic.heightLabel(root.draft)

          onMoved: {
            root.draft = SettingsLogic.clampHeight(heightSlider.value);
            root.saveError = false;
            writeTimer.restart();
          }
          onPressedChanged: {
            if (!heightSlider.pressed) {
              writeTimer.stop();
              root.writeHeight();
            }
          }
          Keys.onPressed: event => {
            if (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Home || event.key === Qt.Key_End) {
              writeTimer.restart();
            }
          }
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          width: 48
          horizontalAlignment: Text.AlignRight
          color: Theme.foreground
          font.family: "JetBrains Mono"
          font.pixelSize: 12
          text: SettingsLogic.heightLabel(root.draft)
        }
      }
    }
  }

  SettingsBarTray {
    width: parent.width
  }
  }

  Timer {
    id: writeTimer

    interval: 400
    onTriggered: {
      if (heightSlider.pressed) {
        return;
      }
      root.writeHeight();
    }
  }
}
