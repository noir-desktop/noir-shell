import QtQuick
import QtQuick.Layouts
import Quickshell
import "lib/notifications.js" as Logic
import "ui" as Ui

Item {
  id: root

  required property var entry
  property bool isNewest: false
  property bool toastActive: true
  property string startDirection: "top"

  readonly property bool isCritical: entry?.urgency === "critical"
  readonly property bool sideways: startDirection === "left" || startDirection === "right"
  readonly property real startOffset: (startDirection === "bottom" || startDirection === "right")
    ? -Motion.riseDistance : Motion.riseDistance
  readonly property real timeoutSeconds: entry
    ? Logic.toastPolicy(entry, {
        dnd: Notifications.dnd,
        defaultSeconds: Config.notificationDefaultTimeout
      }).seconds
    : 0

  property real slideOffset: startOffset
  property real remainingMs: 0
  property real timerStartedMs: 0
  property real progress: 1.0
  readonly property real totalMs: Math.round(timeoutSeconds * 1000)
  readonly property real receivedMs: entry ? entry.receivedMs : 0

  onReceivedMsChanged: Qt.callLater(restartCountdown)
  onToastActiveChanged: {
    if (!toastActive) {
      hideTimer.stop();
      progressAnim.stop();
    }
  }

  function resumeCountdown(): void {
    if (toastActive && remainingMs > 0) {
      timerStartedMs = Date.now();
      hideTimer.restart();
      if (totalMs > 0) {
        progress = Math.max(0, Math.min(1, remainingMs / totalMs));
        progressAnim.duration = remainingMs;
        progressAnim.restart();
      }
    }
  }

  function restartCountdown(): void {
    hideTimer.stop();
    progressAnim.stop();
    remainingMs = totalMs;
    progress = totalMs > 0 ? 1.0 : 0.0;
    if (!cardHover.hovered) {
      resumeCountdown();
    }
  }

  implicitWidth: 400
  implicitHeight: cardRect.implicitHeight
  opacity: 0

  transform: Translate {
    x: root.sideways ? root.slideOffset : 0
    y: root.sideways ? 0 : root.slideOffset
  }

  Component.onCompleted: {
    restartCountdown();
    const ms = Motion.duration(Motion.blendMs, "notification");
    if (ms <= 0) {
      slideOffset = 0;
      opacity = 1;
      return;
    }
    FrameProbe.begin("toast:enter");
    enterSlide.duration = Motion.duration(Motion.enterMs, "notification");
    enterFade.duration = Motion.duration(Motion.enterMs, "notification");
    enterAnim.restart();
  }

  ParallelAnimation {
    id: enterAnim

    NumberAnimation {
      id: enterSlide
      target: root
      property: "slideOffset"
      to: 0
      easing.type: Easing.BezierSpline
      easing.bezierCurve: Motion.curveOut
    }
    NumberAnimation {
      id: enterFade
      target: root
      property: "opacity"
      to: 1
      easing.type: Easing.BezierSpline
      easing.bezierCurve: Motion.curveOut
    }
  }

  SystemClock {
    id: minuteClock
    precision: SystemClock.Minutes
  }

  HoverHandler {
    id: cardHover
    onHoveredChanged: {
      if (hovered && hideTimer.running) {
        hideTimer.stop();
        progressAnim.stop();
        root.remainingMs = Math.max(1, root.remainingMs - (Date.now() - root.timerStartedMs));
        if (root.totalMs > 0) {
          root.progress = Math.max(0, Math.min(1, root.remainingMs / root.totalMs));
        }
      } else if (!hovered) {
        root.resumeCountdown();
      }
    }
  }

  NumberAnimation {
    id: progressAnim

    target: root
    property: "progress"
    to: 0
    easing.type: Easing.Linear
  }

  Timer {
    id: hideTimer

    interval: root.remainingMs
    repeat: false
    onTriggered: {
      root.remainingMs = 0;
      root.progress = 0;
      if (root.entry && root.toastActive) {
        Notifications.hideToast(root.entry.id);
      }
    }
  }

  readonly property real effectiveAlpha: Config.barOpacity < 1 ? Config.barOpacity : (Config.frameStyle === "edge" ? 1 : (Config.barBlur ? 0.5 : 1))

  Rectangle {
    id: cardRect

    width: 400
    implicitHeight: layout.implicitHeight + 32
    radius: 16
    clip: true
    color: Qt.alpha(Theme.background, cardHover.hovered ? 1 : root.effectiveAlpha)
    border.width: 1
    border.color: Theme.border

    Behavior on color {
      Ui.EaseColor {
        kind: "hover"
        surface: "notification"
      }
    }

    Item {
      id: progressTrack

      visible: root.totalMs > 0 && root.toastActive
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      height: 2

      Rectangle {
        width: parent.width * root.progress
        height: parent.height
        color: root.isCritical ? Theme.error : Theme.primary
        opacity: 0.85
      }
    }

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
          Layout.preferredWidth: 24
          Layout.preferredHeight: 18
          Layout.alignment: Qt.AlignTop

          readonly property string resolvedIcon: root.entry && root.entry.appIcon !== ""
            ? Quickshell.iconPath(root.entry.appIcon, true)
            : ""

          Image {
            id: appIconImage
            anchors.centerIn: parent
            width: 18
            height: 18
            source: parent.resolvedIcon
            sourceSize.width: 18
            sourceSize.height: 18
            visible: parent.resolvedIcon !== "" && status === Image.Ready
          }

          Ui.Icon {
            anchors.centerIn: parent
            name: "app-window"
            width: 18
            height: 18
            tint: Theme.mutedForeground
            visible: !appIconImage.visible
          }
        }

        Column {
          Layout.fillWidth: true
          spacing: 2

          Text {
            width: parent.width
            text: root.entry && root.entry.appName !== "" ? root.entry.appName : qsTr("Unknown app")
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            lineHeightMode: Text.FixedHeight
            lineHeight: 17
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            font.weight: Font.DemiBold
          }

          Text {
            width: parent.width
            text: root.entry ? root.entry.summary : ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            lineHeightMode: Text.FixedHeight
            lineHeight: 19
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
          }
        }

        Text {
          Layout.alignment: Qt.AlignTop
          text: root.entry ? Logic.relativeTime(minuteClock.date.getTime(), root.entry.receivedMs) : ""
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
        }

        Rectangle {
          id: dismissButton

          Layout.preferredWidth: 28
          Layout.preferredHeight: 28
          Layout.alignment: Qt.AlignTop
          radius: height / 2
          color: dismissHover.hovered ? Theme.elevated : Theme.border
          border.width: root.isCritical ? 1 : 0
          border.color: Theme.primary

          Accessible.role: Accessible.Button
          Accessible.name: qsTr("Dismiss")
          Accessible.onPressAction: activate()

          function activate(): void {
            if (root.entry && root.toastActive) {
              Notifications.dismiss(root.entry.id);
            }
          }

          Ui.Icon {
            anchors.centerIn: parent
            name: "x"
            width: 18
            height: 18
            tint: Theme.mutedForeground
          }

          HoverHandler {
            id: dismissHover
            cursorShape: Qt.PointingHandCursor
          }

          TapHandler { onTapped: dismissButton.activate() }
        }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 6
        visible: root.isCritical

        Ui.Icon {
          name: "circle-alert"
          width: 18
          height: 18
          tint: Theme.destructive
        }

        Text {
          text: qsTr("Critical")
          color: Theme.destructive
          font.family: "Inter"
          font.pixelSize: 12
          font.weight: Font.DemiBold
        }
      }

      Text {
        Layout.fillWidth: true
        visible: text !== ""
        text: root.entry ? root.entry.body : ""
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        lineHeightMode: Text.FixedHeight
        lineHeight: 19
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 14
      }

      Rectangle {
        id: actionButton

        visible: !!root.entry && root.entry.hasAction
        implicitWidth: Math.min(actionLabel.implicitWidth + 16, layout.width)
        implicitHeight: Math.max(28, actionLabel.implicitHeight + 8)
        Layout.alignment: Qt.AlignRight
        radius: height / 2
        color: actionHover.hovered ? Theme.elevated : Theme.border
        border.width: root.isNewest || activeFocus ? 1 : 0
        border.color: Theme.primary

        Accessible.role: Accessible.Button
        Accessible.name: root.entry ? root.entry.destinationLabel : ""
        Accessible.onPressAction: activate()

        function activate(): void {
          if (root.entry && root.toastActive) {
            Notifications.open(root.entry.id);
          }
        }

        Text {
          id: actionLabel
          anchors.centerIn: parent
          width: parent.width - 16
          horizontalAlignment: Text.AlignHCenter
          text: root.entry ? root.entry.destinationLabel : ""
          textFormat: Text.PlainText
          wrapMode: Text.Wrap
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 12
          font.weight: Font.Medium
        }

        HoverHandler {
          id: actionHover
          cursorShape: Qt.PointingHandCursor
        }

        TapHandler { onTapped: actionButton.activate() }
      }
    }
  }
}
