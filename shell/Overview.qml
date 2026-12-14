import QtQuick

// Full Paper Overview body (696 px wide): left column holds the clock card
// above the stats card; right column holds Weather + Profile on top and
// Calendar + Media below. Future rows replace the placeholder cards.
Row {
  id: root

  required property date today

  property alias monthLabel: calendarCard.monthLabel
  property alias weatherSlot: weatherSlot
  property alias slidersSlot: slidersSlot
  property alias mediaSlot: mediaSlot

  spacing: 12

  function playCascade(): void {
    const speed = Motion.speed("popover");
    clockEnter.stop();
    profileEnter.stop();
    calendarEnter.stop();
    if (speed === 0) {
      clockWrap.opacity = 1;
      clockWrap.y = 0;
      profileWrap.opacity = 1;
      profileWrap.y = 0;
      calendarWrap.opacity = 1;
      calendarWrap.y = 0;
      return;
    }
    for (const wrap of [clockWrap, profileWrap, calendarWrap]) {
      wrap.opacity = 0;
      wrap.y = 8;
    }
    clockEnter.restart();
    profileEnter.restart();
    calendarEnter.restart();
  }

  function reset(): void {
    calendarCard.reset();
  }

  function focusGrid(): void {
    calendarCard.focusGrid();
  }

  Column {
    spacing: 12

    Item {
      id: clockWrap

      width: 120
      height: clockCard.height

      ClockCard {
        id: clockCard
      }

      SequentialAnimation {
        id: clockEnter

        PauseAnimation {
          duration: Motion.stagger(0, Motion.cascadeStepMs, "popover")
        }

        ParallelAnimation {
          NumberAnimation {
            target: clockWrap
            property: "opacity"
            to: 1
            duration: Motion.duration(Motion.popoverEnterMs, "popover")
            easing.type: Easing.OutCubic
          }

          NumberAnimation {
            target: clockWrap
            property: "y"
            to: 0
            duration: Motion.duration(Motion.popoverEnterMs, "popover")
            easing.type: Easing.OutCubic
          }
        }
      }
    }

    Loader {
      id: slidersSlot

      active: false
    }

    Rectangle {
      visible: !slidersSlot.active
      width: 120
      height: Math.max(120, rightColumn.height - clockWrap.height - 12)
      radius: 12
      color: Theme.elevated
      border.width: 1
      border.color: statsHover.hovered ? Theme.mutedForeground : Theme.border

      HoverHandler {
        id: statsHover

        cursorShape: Qt.PointingHandCursor
      }

      Behavior on border.color {
        enabled: Motion.speed("popover") !== 0
        ColorAnimation {
          duration: Motion.duration(Motion.fadeMs, "popover")
        }
      }

      Row {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        Repeater {
          model: ["cpu", "thermometer", "memory-stick"]

          Column {
            required property string modelData

            width: 24
            height: parent.height
            spacing: 10

            Rectangle {
              anchors.horizontalCenter: parent.horizontalCenter
              width: 22
              height: parent.height - 26
              radius: 11
              color: Theme.border
            }

            Icon {
              anchors.horizontalCenter: parent.horizontalCenter
              width: 16
              height: 16
              name: modelData
              tint: Theme.mutedForeground
            }
          }
        }
      }
    }
  }

  Column {
    id: rightColumn

    spacing: 12

    Row {
      spacing: 12

      Loader {
        id: weatherSlot

        active: false
      }

      Rectangle {
        visible: !weatherSlot.active
        width: 276
        height: 98
        radius: 12
        color: Theme.elevated
        border.width: 1
        border.color: weatherHover.hovered ? Theme.mutedForeground : Theme.border

        HoverHandler {
          id: weatherHover

          cursorShape: Qt.PointingHandCursor
        }

        Behavior on border.color {
          enabled: Motion.speed("popover") !== 0
          ColorAnimation {
            duration: Motion.duration(Motion.fadeMs, "popover")
          }
        }

        Row {
          anchors.centerIn: parent
          spacing: 12

          Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: 28
            height: 28
            name: "cloud-sun"
            tint: Theme.mutedForeground
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 13
            text: qsTr("No weather data")
          }
        }
      }

      Item {
        id: profileWrap

        width: 276
        height: profileCard.height

        ProfileCard {
          id: profileCard

          width: 276
        }

        SequentialAnimation {
          id: profileEnter

          PauseAnimation {
            duration: Motion.stagger(1, Motion.cascadeStepMs, "popover")
          }

          ParallelAnimation {
            NumberAnimation {
              target: profileWrap
              property: "opacity"
              to: 1
              duration: Motion.duration(Motion.popoverEnterMs, "popover")
              easing.type: Easing.OutCubic
            }

            NumberAnimation {
              target: profileWrap
              property: "y"
              to: 0
              duration: Motion.duration(Motion.popoverEnterMs, "popover")
              easing.type: Easing.OutCubic
            }
          }
        }
      }
    }

    Row {
      spacing: 12

      Item {
        id: calendarWrap

        width: 300
        height: calendarCard.height

        CalendarCard {
          id: calendarCard

          today: root.today
        }

        SequentialAnimation {
          id: calendarEnter

          PauseAnimation {
            duration: Motion.stagger(2, Motion.cascadeStepMs, "popover")
          }

          ParallelAnimation {
            NumberAnimation {
              target: calendarWrap
              property: "opacity"
              to: 1
              duration: Motion.duration(Motion.popoverEnterMs, "popover")
              easing.type: Easing.OutCubic
            }

            NumberAnimation {
              target: calendarWrap
              property: "y"
              to: 0
              duration: Motion.duration(Motion.popoverEnterMs, "popover")
              easing.type: Easing.OutCubic
            }
          }
        }
      }

      Loader {
        id: mediaSlot

        active: false
      }

      Rectangle {
        visible: !mediaSlot.active
        width: 252
        height: calendarCard.height
        radius: 12
        color: Theme.elevated
        border.width: 1
        border.color: mediaHover.hovered ? Theme.mutedForeground : Theme.border

        HoverHandler {
          id: mediaHover

          cursorShape: Qt.PointingHandCursor
        }

        Behavior on border.color {
          enabled: Motion.speed("popover") !== 0
          ColorAnimation {
            duration: Motion.duration(Motion.fadeMs, "popover")
          }
        }

        Column {
          anchors.centerIn: parent
          spacing: 10

          Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 28
            height: 28
            name: "music"
            tint: Theme.mutedForeground
          }

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 13
            text: qsTr("No media playing")
          }
        }
      }
    }
  }
}
