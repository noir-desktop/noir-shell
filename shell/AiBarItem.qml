import QtQuick
import "lib/usage.js" as UsageLogic
import "ui" as Ui

BarItem {
  id: root

  readonly property string providerId: AiUsage.barProvider
  readonly property var provider: AiUsage.providers[providerId]
  readonly property string shortName: UsageLogic.providerShort(providerId)
  readonly property var projected: provider.snapshot ? UsageLogic.project(provider.snapshot, AiUsage.nowMs) : null
  readonly property var primary: UsageLogic.primaryWindow(root.projected)
  readonly property bool live: root.provider.state === "ready" || root.provider.state === "stale"
  readonly property string statusName: root.primary ? UsageLogic.status(root.primary, AiUsage.nowMs) : "ok"
  readonly property color statusColor: root.statusName === "critical"
    ? Theme.destructive
    : root.statusName === "ahead" ? Theme.warning : Theme.primary

  iconName: UsageLogic.providerIcon(providerId)
  iconTint: root.live ? root.statusColor : Theme.mutedForeground
  active: aiPanel.open
  opacity: root.provider.state === "stale" ? 0.6 : 1
  accessibleName: "AI usage"
  Accessible.description: {
    if (root.provider.state === "loading") {
      return qsTr("Loading %1 usage").arg(root.shortName);
    }
    if (root.provider.state === "signed-out") {
      return qsTr("%1 is not signed in").arg(root.shortName);
    }
    if (root.provider.state === "expired") {
      return qsTr("%1 session expired").arg(root.shortName);
    }
    if (root.provider.outcome === "rate-limited" && !root.primary) {
      return qsTr("%1 limited usage requests").arg(root.shortName);
    }
    if (root.provider.state === "error") {
      return qsTr("%1 usage is unavailable").arg(root.shortName);
    }
    if (!root.primary) {
      return root.provider.state === "not-installed"
        ? qsTr("%1 is not installed").arg(root.shortName)
        : qsTr("No usage data for %1").arg(root.shortName);
    }
    let text = qsTr("%1 %2 percent").arg(root.shortName).arg(Math.round(root.primary.percent));
    if (root.primary.endMs !== null && root.primary.endMs !== undefined) {
      text += qsTr(", resets in %1").arg(UsageLogic.spokenCountdown(root.primary.endMs - AiUsage.nowMs));
    }
    return text;
  }
  function cycle(step: int): void {
    AiUsage.selectProvider(UsageLogic.nextProvider(AiUsage.enabledProviders, providerId, step));
  }

  Keys.onLeftPressed: cycle(-1)
  Keys.onRightPressed: cycle(1)

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor
    onClicked: root.cycle(1)
  }

  onProviderIdChanged: {
    if (Motion.speed("bar") !== 0) {
      providerFade.restart();
      textFade.restart();
    }
  }

  onClicked: {
    closeContentPanels();
    audioPanel.closeNow();
    bluetoothPanel.closeNow();
    brightnessPanel.closeNow();
    wifiPanel.closeNow();
    trayPanelLoader.item?.closeNow();
    updatesPanel.closeNow();
    trayMenuLoader.item?.closeNow();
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

    Ui.Icon {
      id: providerGlyph

      anchors.verticalCenter: parent.verticalCenter
      name: root.iconName
      tint: root.iconTint
    }

    NumberAnimation {
      id: providerFade

      target: providerGlyph
      property: "opacity"
      from: 0.25
      to: 1
      duration: Motion.duration(Motion.blendMs, "bar")
    }

    Text {
      id: usageText

      anchors.verticalCenter: parent.verticalCenter
      visible: bar.width >= 1000
      color: Theme.foreground
      font.family: "JetBrains Mono"
      font.pixelSize: 12
      font.weight: Font.Medium
      text: root.live ? UsageLogic.barLabel(root.provider.snapshot, AiUsage.nowMs) : "--"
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
