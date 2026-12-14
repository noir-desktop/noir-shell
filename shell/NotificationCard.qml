import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import "lib/notifications.js" as Logic
import "ui" as Ui

Item {
  id: root

  required property var entry
  property bool isNewest: false
  property string startDirection: "top"

  readonly property bool isCritical: entry && entry.urgency === "critical"
  readonly property bool sideways: startDirection === "left" || startDirection === "right"
  readonly property real startOffset: (startDirection === "bottom" || startDirection === "right")
    ? -Motion.riseDistance : Motion.riseDistance
  readonly property int timeoutSeconds: entry
    ? Logic.toastPolicy(entry, {
        dnd: Notifications.dnd,
        defaultSeconds: Config.notificationDefaultTimeout
      }).seconds
    : 0

  property real slideOffset: startOffset

  implicitWidth: 400
  implicitHeight: cardRect.implicitHeight
  opacity: 0

  transform: Translate {
    x: root.sideways ? root.slideOffset : 0
    y: root.sideways ? 0 : root.slideOffset
  }

  Component.onCompleted: {
    const ms = Motion.duration(Motion.blendMs, "notification");
    if (ms <= 0) {
      slideOffset = 0;
      opacity = 1;
      return;
    }
    enterSlide.duration = ms;
    enterFade.duration = ms;
    enterAnim.restart();
  }

  ParallelAnimation {
    id: enterAnim

    NumberAnimation {
      id: enterSlide
      target: root
      property: "slideOffset"
      to: 0
      easing.type: Easing.OutCubic
    }
    NumberAnimation {
      id: enterFade
      target: root
      property: "opacity"
      to: 1
      easing.type: Easing.OutCubic
    }
  }

  Behavior on x {
    enabled: Motion.speed("notification") > 0
    NumberAnimation {
      duration: Motion.duration(Motion.blendMs, "notification")
      easing.type: Easing.OutCubic
    }
  }

  Behavior on y {
    enabled: Motion.speed("notification") > 0
    NumberAnimation {
      duration: Motion.duration(Motion.blendMs, "notification")
      easing.type: Easing.OutCubic
    }
  }

  SystemClock {
    id: minuteClock
    precision: SystemClock.Minutes
  }

  HoverHandler {
    id: cardHover
  }

  Timer {
    id: hideTimer

    interval: Math.max(1000, root.timeoutSeconds * 1000)
    running: root.timeoutSeconds > 0 && !cardHover.hovered
    repeat: false
    onTriggered: {
      if (root.entry) {
        Notifications.hideToast(root.entry.id);
      }
    }
  }

  MultiEffect {
    anchors.fill: cardRect
    source: cardRect
    autoPaddingEnabled: true
    shadowEnabled: true
    shadowColor: "black"
    shadowOpacity: 0.4
    shadowBlur: 0.8
    shadowVerticalOffset: 8
  }

  Rectangle {
    id: cardRect

    width: 400
    implicitHeight: layout.implicitHeight + 32
    radius: 16
    color: Theme.neutral
    border.width: 1
    border.color: Theme.border

    ColumnLayout {
      id: layout

      anchors {
        left: parent.left
        right: parent.right
        top: parent.top
        margins: 16
      }
      spacing: 8

      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Item {
          width: 16
          height: 16

          readonly property string resolvedIcon: root.entry && root.entry.appIcon !== ""
            ? Quickshell.iconPath(root.entry.appIcon, true)
            : ""

          Image {
            id: appIconImage
            anchors.fill: parent
            source: parent.resolvedIcon
            sourceSize.width: 16
            sourceSize.height: 16
            visible: parent.resolvedIcon !== "" && status === Image.Ready
          }

          Ui.Icon {
            anchors.centerIn: parent
            name: "app-window"
            width: 16
            height: 16
            tint: Theme.mutedForeground
            visible: !appIconImage.visible
          }
        }

        Text {
          text: root.entry && root.entry.appName !== "" ? root.entry.appName : qsTr("Unknown app")
          textFormat: Text.PlainText
          maximumLineCount: 1
          elide: Text.ElideRight
          color: Theme.mutedForeground
          font.pixelSize: 12
          Layout.fillWidth: true
        }

        Row {
          spacing: 4
          visible: root.isCritical

          Ui.Icon {
            name: "circle-alert"
            width: 14
            height: 14
            tint: Theme.destructive
            anchors.verticalCenter: parent.verticalCenter
          }

          Text {
            text: qsTr("Critical")
            color: Theme.destructive
            font.pixelSize: 11
            font.weight: Font.Medium
            anchors.verticalCenter: parent.verticalCenter
          }
        }

        Text {
          text: root.entry ? Logic.relativeTime(minuteClock.date.getTime(), root.entry.receivedMs) : ""
          color: Theme.mutedForeground
          font.pixelSize: 11
        }

        Rectangle {
          id: dismissButton

          width: 24
          height: 24
          radius: 12
          color: dismissHover.hovered ? Theme.elevated : "transparent"
          border.width: root.isCritical ? 1 : 0
          border.color: Theme.destructive

          Accessible.role: Accessible.Button
          Accessible.name: qsTr("Dismiss")

          Ui.Icon {
            anchors.centerIn: parent
            name: "x"
            width: 14
            height: 14
            tint: root.isCritical ? Theme.destructive : Theme.mutedForeground
          }

          HoverHandler {
            id: dismissHover
            cursorShape: Qt.PointingHandCursor
          }

          TapHandler {
            onTapped: {
              if (root.entry) {
                Notifications.dismiss(root.entry.id);
              }
            }
          }
        }
      }

      Text {
        Layout.fillWidth: true
        text: root.entry ? root.entry.summary : ""
        textFormat: Text.PlainText
        maximumLineCount: 1
        elide: Text.ElideRight
        color: Theme.foreground
        font.pixelSize: 13
        font.weight: Font.DemiBold
      }

      Text {
        Layout.fillWidth: true
        visible: text !== ""
        text: root.entry ? root.entry.body : ""
        textFormat: Text.PlainText
        maximumLineCount: 3
        elide: Text.ElideRight
        wrapMode: Text.Wrap
        color: Theme.mutedForeground
        font.pixelSize: 12
      }

      Rectangle {
        id: actionButton

        visible: root.entry && root.entry.hasAction
        implicitWidth: actionLabel.implicitWidth + 24
        implicitHeight: 28
        radius: 8
        color: actionHover.hovered ? Theme.elevated : Theme.secondary
        border.width: 1
        border.color: (root.isNewest || activeFocus) ? Theme.primary : Theme.border

        Accessible.role: Accessible.Button
        Accessible.name: root.entry ? root.entry.destinationLabel : ""

        Text {
          id: actionLabel
          anchors.centerIn: parent
          text: root.entry ? root.entry.destinationLabel : ""
          textFormat: Text.PlainText
          color: Theme.foreground
          font.pixelSize: 12
          font.weight: Font.Medium
        }

        HoverHandler {
          id: actionHover
          cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
          onTapped: {
            if (root.entry) {
              Notifications.open(root.entry.id);
            }
          }
        }
      }
    }
  }
}
