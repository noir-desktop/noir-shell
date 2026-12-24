import QtQuick
import QtQuick.Controls as Controls
import "ui" as Ui

// Labeled slider with a draft value: commits on release or 400 ms after
// the last key or wheel step. The parent writes through onCommit and
// resyncs the draft with sync() when the config changes elsewhere.
Ui.Row {
  id: root

  property real from: 0
  property real to: 100
  property real stepSize: 1
  property real keyStep: 1
  property string unit: ""
  property real draft: 0
  property alias slider: slider
  readonly property bool pending: commitTimer.running

  signal commit(real value)

  function sync(value: real): void {
    slider.value = value;
    root.draft = value;
  }

  Row {
    spacing: 12

    Ui.Slider {
      id: slider

      anchors.verticalCenter: parent.verticalCenter
      width: 240
      from: root.from
      to: root.to
      stepSize: root.stepSize
      keyStep: root.keyStep
      snapMode: Controls.Slider.SnapAlways
      accessibleName: root.label
      accessibleDescription: root.draft + root.unit

      onMoved: {
        root.draft = Math.round(slider.value);
        commitTimer.restart();
      }
      onPressedChanged: {
        if (!slider.pressed) {
          commitTimer.stop();
          root.commit(root.draft);
        }
      }
      Keys.onPressed: event => {
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Home || event.key === Qt.Key_End) {
          commitTimer.restart();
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
      text: root.draft + root.unit
    }
  }

  Timer {
    id: commitTimer

    interval: 400
    onTriggered: {
      if (!slider.pressed) {
        root.commit(root.draft);
      }
    }
  }
}
