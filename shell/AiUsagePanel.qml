pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "lib/usage.js" as UsageLogic
import "ui" as Ui

Panel {
  id: root

  panelId: "ai-usage"
  title: qsTr("AI usage")
  contentWidth: 464

  property bool settingsError: false

  function openSettings(): void {
    const path = Config.configDir + "/config.json";
    const child = settingsProcessComponent.createObject(root, {
      command: ["setsid", "xdg-open", path]
    });
    console.log("noir-shell: ai-usage settings open");
    child.running = true;
  }

  readonly property string providerId: AiUsage.barProvider
  readonly property var provider: AiUsage.providers[providerId]
  readonly property string providerName: UsageLogic.providerName(providerId)
  readonly property string state: provider.state
  readonly property var snapshot: provider.snapshot
  readonly property var extra: snapshot?.extra ?? null
  readonly property bool showCards: snapshot !== null && (state === "ready" || state === "stale")
  readonly property bool cliParseError: (providerId === "agy" || providerId === "muse") && provider.outcome === "parse"
  readonly property bool rateLimited: provider.outcome === "rate-limited"
  readonly property var shownCards: {
    if (!snapshot) {
      return [];
    }
    const groups = UsageLogic.groupWindows(UsageLogic.project(snapshot, AiUsage.nowMs));
    const cards = [];
    for (const group of groups) {
      for (let i = 0; i < group.cards.length; i++) {
        cards.push({ heading: i === 0 ? group.heading : "", window: group.cards[i] });
      }
    }
    return cards;
  }
  property string previousProvider: "claude"
  property real slideOffset: 0

  function handleKey(event: var): void {
    if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
      tabs.moveFocus(event.key === Qt.Key_Right ? 1 : -1);
      event.accepted = true;
    }
  }

  function signInHint(): string {
    switch (providerId) {
    case "codex": return qsTr("Run codex and sign in with ChatGPT, then refresh.");
    case "agy": return qsTr("Run agy and sign in, then refresh.");
    case "muse": return qsTr("Run muse and sign in, then refresh.");
    default: return qsTr("Run claude and sign in, then refresh.");
    }
  }

  function staleMessage(): string {
    const age = UsageLogic.formatUpdated(AiUsage.nowMs - provider.fetchedAtMs);
    switch (provider.outcome) {
    case "rate-limited": return qsTr("Too many usage requests. Showing data from %1.").arg(age);
    case "no-usage": return qsTr("Muse did not report usage. Showing data from %1.").arg(age);
    default:
      return (cliParseError ? qsTr("Usage could not be read. Showing data from %1.") : qsTr("Offline. Showing data from %1.")).arg(age);
    }
  }

  function playCards(): void {
    if (!open) {
      return;
    }
    for (let i = 0; i < cardsRepeater.count; i++) {
      cardsRepeater.itemAt(i)?.play();
    }
    if (extraCard.visible) {
      extraCard.play();
    }
  }

  onOpenChanged: {
    if (open) {
      tabsEnter.play();
      accountEnter.play();
      playCards();
    }
  }

  onProviderIdChanged: {
    const order = ["claude", "codex", "agy", "muse"];
    const direction = order.indexOf(providerId) > order.indexOf(previousProvider) ? 1 : -1;
    previousProvider = providerId;
    cardsView.contentY = 0;
    if (open && Motion.speed("panel") !== 0) {
      slideOffset = direction * Motion.riseDistance;
      providerSwitch.restart();
      Qt.callLater(accountEnter.play);
      Qt.callLater(playCards);
    }
  }

  onShowCardsChanged: {
    if (showCards && open) {
      if (Motion.speed("panel") !== 0) {
        cardFade.restart();
      }
      Qt.callLater(playCards);
    }
  }

  trailing: RowLayout {
    spacing: 10

    Controls.AbstractButton {
      id: refreshButton

      implicitWidth: 28
      implicitHeight: 28
      hoverEnabled: true
      enabled: AiUsage.canManualRefresh && !AiUsage.busy
      Accessible.role: Accessible.Button
      Accessible.name: qsTr("Refresh usage")
      onClicked: AiUsage.refresh(true)

      HoverHandler {
        cursorShape: Qt.PointingHandCursor
      }

      Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
          clicked();
          event.accepted = true;
        }
      }

      contentItem: Item {
        Ui.Icon {
          id: refreshIcon

          anchors.centerIn: parent
          width: 18
          height: width
          name: "refresh-cw"
          tint: Theme.mutedForeground
          opacity: refreshButton.enabled ? 1 : 0.5

          RotationAnimator {
            id: refreshSpin

            target: refreshIcon
            from: 0
            to: 360
            duration: Motion.duration(Motion.pulseMs, "panel")
            easing.type: Easing.Linear
            loops: Animation.Infinite
            running: AiUsage.busy && root.open && Motion.speed("panel") !== 0
            onRunningChanged: {
              if (!running) {
                refreshIcon.rotation = 0;
              }
            }
          }
        }
      }

      background: Rectangle {
        radius: 8
        color: refreshButton.down ? Theme.border : refreshButton.hovered ? Theme.elevated : "transparent"
        border.width: refreshButton.visualFocus ? 2 : 0
        border.color: Theme.primary
      }
    }

    Controls.AbstractButton {
      id: settingsButton

      implicitWidth: 28
      implicitHeight: 28
      hoverEnabled: true
      Accessible.role: Accessible.Button
      Accessible.name: qsTr("AI usage settings")
      onClicked: root.openSettings()

      HoverHandler {
        cursorShape: Qt.PointingHandCursor
      }

      Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
          clicked();
          event.accepted = true;
        }
      }

      contentItem: Item {
        Ui.Icon {
          anchors.centerIn: parent
          width: 18
          height: width
          name: "settings"
          tint: Theme.mutedForeground
        }
      }

      background: Rectangle {
        radius: 8
        color: settingsButton.down ? Theme.border : settingsButton.hovered ? Theme.elevated : "transparent"
        border.width: settingsButton.visualFocus || root.settingsError ? 2 : 0
        border.color: root.settingsError ? Theme.destructive : Theme.primary
      }
    }

    Controls.AbstractButton {
      id: closeButton

      implicitWidth: 28
      implicitHeight: 28
      hoverEnabled: true
      Accessible.role: Accessible.Button
      Accessible.name: qsTr("Close")
      onClicked: root.open = false

      HoverHandler {
        cursorShape: Qt.PointingHandCursor
      }

      Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
          clicked();
          event.accepted = true;
        }
      }

      contentItem: Item {
        Ui.Icon {
          anchors.centerIn: parent
          width: 18
          height: width
          name: "x"
          tint: Theme.mutedForeground
        }
      }

      background: Rectangle {
        radius: 8
        color: closeButton.down ? Theme.border : closeButton.hovered ? Theme.elevated : "transparent"
        border.width: closeButton.visualFocus ? 2 : 0
        border.color: Theme.primary
      }
    }
  }

  component Enter: ColumnLayout {
    id: entry

    property int order: 0

    function play(): void {
      if (Motion.speed("panel") === 0) {
        opacity = 1;
        return;
      }
      opacity = 0;
      enterAnim.restart();
    }

    SequentialAnimation {
      id: enterAnim

      PauseAnimation {
        duration: Motion.stagger(Math.min(order, 8), Motion.cascadeStepMs, "panel")
      }
      Ui.EaseNumber {
        target: entry
        property: "opacity"
        from: 0
        to: 1
        kind: "enter"
        surface: "panel"
      }
    }
  }

  ColumnLayout {
    width: root.contentWidth
    spacing: 12

    Enter {
      id: tabsEnter

      Layout.fillWidth: true
      order: 0

      ProviderTabs {
        id: tabs

        Layout.fillWidth: true
        providers: AiUsage.enabledProviders
        current: root.providerId
        onPicked: id => {
          if (id !== root.providerId) {
            console.log("noir-shell: ai-usage tab " + id);
            AiUsage.selectProvider(id);
          }
        }
      }
    }

    ColumnLayout {
      id: providerContent

      Layout.fillWidth: true
      spacing: 12
      transform: Translate { x: root.slideOffset }

      ParallelAnimation {
        id: providerSwitch

        NumberAnimation {
          target: root
          property: "slideOffset"
          to: 0
          duration: Motion.duration(Motion.tabSlideMs, "panel")
          easing.type: Easing.OutCubic
        }

        NumberAnimation {
          target: providerContent
          property: "opacity"
          from: 0.3
          to: 1
          duration: Motion.duration(Motion.tabSlideMs, "panel")
          easing.type: Easing.BezierSpline
          easing.bezierCurve: Motion.curveOut
        }
      }

      Enter {
        id: accountEnter

        Layout.fillWidth: true
        order: 1

        RowLayout {
          Layout.fillWidth: true
          spacing: 8

          Ui.Icon {
            name: UsageLogic.providerIcon(root.providerId)
            tint: Theme.primary
          }

          Text {
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.DemiBold
            text: root.providerName
          }

          Text {
            visible: root.provider.plan !== ""
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            textFormat: Text.PlainText
            text: root.provider.plan
          }
        }
      }

      Ui.StateRow {
        visible: root.state === "stale"
        iconName: "circle-alert"
        iconTint: Theme.warning
        message: root.staleMessage()
      }

      Ui.StateRow {
        visible: root.state === "loading" && !root.snapshot
        iconName: "refresh-cw"
        spinning: true
        message: qsTr("Reading usage…")
      }

      Ui.StateRow {
        visible: root.state === "signed-out"
        iconName: "key-round"
        message: qsTr("%1 is not signed in").arg(root.providerId === "claude" ? qsTr("Claude") : root.providerName)
        detail: root.signInHint()
        actionLabel: qsTr("Refresh usage")
        actionEnabled: AiUsage.canManualRefresh && !AiUsage.busy
        onActionTriggered: AiUsage.refresh(true)
      }

      Ui.StateRow {
        visible: root.state === "expired"
        iconName: "circle-alert"
        iconTint: Theme.warning
        message: root.providerId === "codex" ? qsTr("Codex session expired") : qsTr("Claude session expired")
        detail: qsTr("Open %1 once to renew it.").arg(root.providerName)
        actionLabel: qsTr("Refresh usage")
        actionEnabled: AiUsage.canManualRefresh && !AiUsage.busy
        onActionTriggered: AiUsage.refresh(true)
      }

      Ui.StateRow {
        visible: root.state === "error"
        iconName: "circle-alert"
        iconTint: root.rateLimited ? Theme.warning : Theme.destructive
        message: root.rateLimited ? qsTr("Too many usage requests")
          : root.cliParseError ? qsTr("Usage could not be read") : qsTr("Usage service unreachable")
        detail: root.rateLimited ? qsTr("%1 limited usage requests (HTTP 429). The bar will retry automatically.").arg(root.providerName)
          : root.cliParseError ? qsTr("The CLI answered something unexpected.") : qsTr("Check the connection and try again.")
        actionLabel: qsTr("Retry usage")
        emphasizeAction: true
        actionEnabled: !AiUsage.busy && AiUsage.nowMs >= root.provider.nextAllowedMs
        onActionTriggered: AiUsage.refresh(true)
      }

      Ui.StateRow {
        visible: root.state === "no-usage"
        iconName: "audio-waveform"
        message: qsTr("Muse did not report usage")
        detail: qsTr("Muse returned no subscription allowance.")
        actionLabel: qsTr("Refresh")
        actionEnabled: AiUsage.canManualRefresh && !AiUsage.busy
        onActionTriggered: AiUsage.refresh(true)
      }

      Ui.StateRow {
        visible: root.state === "not-installed"
        iconName: "circle-alert"
        message: qsTr("%1 is not installed").arg(root.providerName)
        detail: qsTr("Install %1 to see its usage.").arg(root.providerId)
      }

      Flickable {
        id: cardsView

        visible: root.showCards
        Layout.fillWidth: true
        implicitHeight: Math.min(cardsColumn.implicitHeight, 560)
        contentWidth: width
        contentHeight: cardsColumn.implicitHeight
        clip: true
        opacity: root.state === "stale" ? 0.6 : 1
        boundsBehavior: Flickable.StopAtBounds

        Controls.ScrollBar.vertical: Controls.ScrollBar {
        }

        Ui.EaseNumber {
          id: cardFade

          target: cardsColumn
          property: "opacity"
          from: 0
          to: 1
          kind: "enter"
          surface: "panel"
        }

        ColumnLayout {
          id: cardsColumn

          width: parent.width
          spacing: 12

          Repeater {
            id: cardsRepeater

            model: root.shownCards

            ColumnLayout {
              required property var modelData
              required property int index
              readonly property var window: modelData.window

              Layout.fillWidth: true
              spacing: 8

              function play(): void {
                card.play();
              }

              Text {
                visible: modelData.heading !== ""
                Layout.fillWidth: true
                text: modelData.heading
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.mutedForeground
                font.family: "Inter"
                font.pixelSize: 13
                font.weight: Font.DemiBold
                Accessible.role: Accessible.Heading
              }

              UsageCard {
                id: card

                order: 2 + index
                cardTitle: UsageLogic.cardTitle(window, root.providerId)
                percent: window.percent
                status: UsageLogic.status(window, AiUsage.nowMs)
                elapsed: UsageLogic.pace(window, AiUsage.nowMs).elapsed ?? -1
                showMarker: elapsed >= 0
                caption: UsageLogic.paceCaption(window, AiUsage.nowMs)
                Accessible.name: UsageLogic.describeWindow(window, AiUsage.nowMs, cardTitle)
              }
            }
          }

          UsageCard {
            id: extraCard

            visible: root.extra !== null
            order: 2 + cardsRepeater.count
            cardTitle: qsTr("Extra usage")
            percent: root.extra ? root.extra.percent : 0
            status: root.extra && root.extra.percent >= 90 ? "critical" : "ok"
            elapsed: -1
            showMarker: false
            captionMono: true
            caption: root.extra
              ? UsageLogic.formatMoney(root.extra.used, root.extra.limit, root.extra.currency)
              : ""
            Accessible.name: root.extra
              ? qsTr("Extra usage, %1 percent, %2").arg(Math.round(root.extra.percent)).arg(UsageLogic.formatMoney(root.extra.used, root.extra.limit, root.extra.currency))
              : qsTr("Extra usage")
          }
        }
      }

      Text {
        Layout.alignment: Qt.AlignHCenter
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        visible: root.showCards
        text: qsTr("Updated %1").arg(UsageLogic.formatUpdated(AiUsage.nowMs - root.provider.fetchedAtMs))
      }
    }
  }

  Component {
    id: settingsProcessComponent

    Process {
      property var command: []

      running: false
      onExited: exitCode => {
        if (exitCode !== 0) {
          console.warn("noir-shell: ai-usage settings failed xdg-open");
          root.settingsError = true;
          settingsErrorTimer.restart();
        }
        destroy();
      }
    }
  }

  Timer {
    id: settingsErrorTimer

    interval: 2000
    repeat: false
    onTriggered: root.settingsError = false
  }
}
