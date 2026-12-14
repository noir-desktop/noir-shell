import QtQuick
import "lib/usage.js" as UsageLogic

// AI usage bar item: asterisk icon, the session usage text and a mini usage
// bar. First in the center group, before the metrics item. The click opens
// the AI usage panel and every text comes from lib/usage.js.
BarItem {
  id: root

  readonly property var projected: AiUsage.snapshot ? UsageLogic.project(AiUsage.snapshot, AiUsage.nowMs) : null
  readonly property var primary: UsageLogic.primaryWindow(root.projected)
  readonly property bool live: AiUsage.state === "ready" || AiUsage.state === "stale"
  readonly property string statusName: root.primary ? UsageLogic.status(root.primary, AiUsage.nowMs) : "ok"
  readonly property color statusColor: root.statusName === "critical"
    ? Theme.destructive
    : root.statusName === "ahead" ? Theme.warning : Theme.primary

  iconName: "asterisk"
  iconTint: root.live ? root.statusColor : Theme.mutedForeground
  active: aiPanel.open
  opacity: AiUsage.state === "stale" ? 0.6 : 1
  accessibleName: "AI usage"
  Accessible.description: {
    if (AiUsage.state === "loading") {
      return qsTr("Loading AI usage");
    }
    if (AiUsage.state === "signed-out") {
      return qsTr("Claude is not signed in");
    }
    if (AiUsage.state === "expired") {
      return qsTr("Claude session expired");
    }
    if (AiUsage.state === "error") {
      return qsTr("Usage service unreachable");
    }
    if (!root.primary) {
      return qsTr("No usage data");
    }
    let text = qsTr("Claude %1 percent").arg(Math.round(root.primary.percent));
    if (root.primary.endMs !== null && root.primary.endMs !== undefined) {
      text += qsTr(", resets in %1").arg(UsageLogic.spokenCountdown(root.primary.endMs - AiUsage.nowMs));
    }
    return text;
  }
  onClicked: {
    overview.closeNow();
    audioPanel.closeNow();
    bluetoothPanel.closeNow();
    sessionMenu.closeNow();
    systemPanel.closeNow();
    aiPanel.open = !aiPanel.open;
  }

  Behavior on opacity {
    enabled: Motion.speed("bar") !== 0
    NumberAnimation {
      duration: Motion.duration(Motion.blendMs, "bar")
    }
  }

  contentItem: Row {
    anchors.centerIn: parent
    spacing: 6

    Icon {
      anchors.verticalCenter: parent.verticalCenter
      name: "asterisk"
      tint: root.iconTint
    }

    Text {
      id: usageText

      anchors.verticalCenter: parent.verticalCenter
      visible: bar.width >= 1000
      color: Theme.foreground
      font.family: "JetBrains Mono"
      font.pixelSize: 12
      font.weight: Font.Medium
      text: root.live ? UsageLogic.barLabel(AiUsage.snapshot, AiUsage.nowMs) : "--"
      onTextChanged: {
        if (Motion.speed("bar") !== 0) {
          textFade.restart();
        } else {
          usageText.opacity = 1;
        }
      }

      NumberAnimation {
        id: textFade

        target: usageText
        property: "opacity"
        from: 0.3
        to: 1
        duration: Motion.duration(Motion.blendMs, "bar")
      }
    }

    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      visible: bar.width >= 1000
      width: 36
      height: 4
      radius: 2
      color: Theme.border

      Rectangle {
        id: miniFill

        anchors.verticalCenter: parent.verticalCenter
        width: root.primary ? Math.min(1, Math.max(0, root.primary.percent / 100)) * 36 : 0
        height: 4
        radius: 2
        color: root.live ? root.statusColor : Theme.mutedForeground

        Behavior on width {
          enabled: Motion.speed("bar") !== 0
          NumberAnimation {
            duration: Motion.duration(Motion.blendMs, "bar")
          }
        }
      }
    }
  }
}
