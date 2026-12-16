import QtQuick
import "ui" as Ui

// Settings About page: the shell, Quickshell, compositor and config file
// rows, plus the action chips. Every runtime value arrives through a plain
// property so the page loads without the shell singletons; shell.qml binds
// them when it declares the page component. Registered from shell.qml,
// not per panel.
Item {
  id: root

  property string shellVersion: ""
  property string quickshellVersion: ""
  property string compositorText: ""
  property string configText: ""

  property Component chipSource: null

  implicitWidth: 488
  implicitHeight: card1.height + 12 + card2.height

  function playEntrance(): void {
    const speed = Ui.Motion.speed("popover");
    card1Enter.stop();
    card2Enter.stop();
    if (speed === 0) {
      card1.opacity = 1;
      card1.y = 0;
      card2.opacity = 1;
      card2.y = 0;
      return;
    }
    for (const card of [card1, card2]) {
      card.opacity = 0;
      card.y = 8;
    }
    card1Enter.restart();
    card2Enter.restart();
  }

  Component.onCompleted: playEntrance()

  Rectangle {
    id: card1

    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 12 + 20 + 6 + 4 * 44 + 12
    radius: 12
    color: Ui.Theme.elevated

    SequentialAnimation {
      id: card1Enter

      PauseAnimation {
        duration: Ui.Motion.stagger(0, Ui.Motion.cascadeStepMs, "popover")
      }

      ParallelAnimation {
        NumberAnimation {
          target: card1
          property: "opacity"
          to: 1
          duration: Ui.Motion.duration(Ui.Motion.popoverEnterMs, "popover")
          easing.type: Easing.OutCubic
        }

        NumberAnimation {
          target: card1
          property: "y"
          to: 0
          duration: Ui.Motion.duration(Ui.Motion.popoverEnterMs, "popover")
          easing.type: Easing.OutCubic
        }
      }
    }

    Text {
      id: cardTitle

      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.topMargin: 12
      anchors.leftMargin: 16
      anchors.rightMargin: 16
      height: 20
      verticalAlignment: Text.AlignVCenter
      color: Ui.Theme.foreground
      font.family: "Inter"
      font.pixelSize: 16
      font.weight: Font.DemiBold
      text: qsTr("About")
    }

    Column {
      anchors.top: cardTitle.bottom
      anchors.topMargin: 6
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.leftMargin: 16
      anchors.rightMargin: 16

      Repeater {
        model: [
          { label: qsTr("Noir Shell"), value: root.shellVersion },
          { label: qsTr("Quickshell"), value: root.quickshellVersion },
          { label: qsTr("Compositor"), value: root.compositorText },
          { label: qsTr("Config file"), value: root.configText }
        ]

        Item {
          required property var modelData

          width: parent.width
          height: 44
          Accessible.role: Accessible.Grouping
          Accessible.name: modelData.label + ", " + modelData.value

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(implicitWidth, 120)
            color: Ui.Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            text: parent.modelData.label
          }

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 120
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            color: Ui.Theme.mutedForeground
            font.family: "JetBrains Mono"
            font.pixelSize: 12
            elide: Text.ElideMiddle
            text: parent.modelData.value
          }
        }
      }
    }
  }

  Rectangle {
    id: card2

    anchors.top: card1.bottom
    anchors.topMargin: 12
    anchors.left: parent.left
    anchors.right: parent.right
    height: 12 + 28 + 12
    radius: 12
    color: Ui.Theme.elevated

    Loader {
      anchors.left: parent.left
      anchors.leftMargin: 16
      anchors.verticalCenter: parent.verticalCenter
      active: root.chipSource !== null
      sourceComponent: root.chipSource
    }

    SequentialAnimation {
      id: card2Enter

      PauseAnimation {
        duration: Ui.Motion.stagger(1, Ui.Motion.cascadeStepMs, "popover")
      }

      ParallelAnimation {
        NumberAnimation {
          target: card2
          property: "opacity"
          to: 1
          duration: Ui.Motion.duration(Ui.Motion.popoverEnterMs, "popover")
          easing.type: Easing.OutCubic
        }

        NumberAnimation {
          target: card2
          property: "y"
          to: 0
          duration: Ui.Motion.duration(Ui.Motion.popoverEnterMs, "popover")
          easing.type: Easing.OutCubic
        }
      }
    }
  }
}
