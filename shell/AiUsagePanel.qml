pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "lib/usage.js" as UsageLogic

// Anchored AI usage panel: header with refresh, settings and close buttons,
// the four provider tabs (only Claude is live yet), the account line, the
// usage cards (Task 5) and the Updated footer.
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

  function handleKey(event: var): void {
    if (event.key !== Qt.Key_Left && event.key !== Qt.Key_Right) {
      return;
    }
    const tabs = [claudeTab, codexTab, agyTab, museTab];
    const enabled = [];
    for (let i = 0; i < tabs.length; i++) {
      if (tabs[i].enabled) {
        enabled.push(tabs[i]);
      }
    }
    if (enabled.length === 0) {
      return;
    }
    let current = -1;
    for (let i = 0; i < tabs.length; i++) {
      if (tabs[i].activeFocus) {
        current = enabled.indexOf(tabs[i]);
        break;
      }
    }
    const step = event.key === Qt.Key_Right ? 1 : -1;
    const next = enabled[(current + step + enabled.length) % enabled.length];
    next.forceActiveFocus(Qt.TabFocusReason);
    event.accepted = true;
  }

  readonly property var shownWindows: AiUsage.snapshot
    ? UsageLogic.project(AiUsage.snapshot, AiUsage.nowMs).windows
    : []
  readonly property bool showCards: (AiUsage.state === "ready" || AiUsage.state === "stale") && AiUsage.snapshot !== null

  function fadeCards(): void {
    const target = AiUsage.state === "stale" ? 0.6 : 1;
    if (Motion.speed("panel") === 0) {
      cardsView.opacity = target;
      return;
    }
    cardsFade.to = target;
    cardsFade.restart();
  }

  function playEnter(): void {
    tabsEnter.play();
    accountEnter.play();
    for (let i = 0; i < cardsRepeater.count; i++) {
      const item = cardsRepeater.itemAt(i);
      if (item) {
        item.order = 2 + i;
        item.play();
      }
    }
    if (extraCard.visible) {
      extraCard.order = 2 + cardsRepeater.count;
      extraCard.play();
    }
  }

  onOpenChanged: {
    if (open) {
      playEnter();
    }
  }

  onShowCardsChanged: {
    if (root.showCards) {
      if (Motion.speed("panel") === 0) {
        cardsView.opacity = AiUsage.state === "stale" ? 0.6 : 1;
      } else {
        cardsView.opacity = 0;
        root.fadeCards();
      }
    }
  }

  trailing: RowLayout {
    spacing: 4

    Controls.AbstractButton {
      id: refreshButton

      implicitWidth: 28
      implicitHeight: 28
      hoverEnabled: true
      enabled: !AiUsage.busy
      Accessible.role: Accessible.Button
      Accessible.name: qsTr("Refresh usage")
      onClicked: AiUsage.refresh()

      HoverHandler {
        cursorShape: Qt.PointingHandCursor
      }

      Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
          clicked();
          event.accepted = true;
        }
      }

      contentItem: Icon {
        id: refreshIcon

        anchors.centerIn: parent
        name: "refresh-cw"
        tint: Theme.foreground
        opacity: refreshButton.enabled ? 1 : 0.5

        NumberAnimation {
          id: refreshSpin

          target: refreshIcon
          property: "rotation"
          from: 0
          to: 360
          duration: 900
          loops: Animation.Infinite
          running: AiUsage.busy && Motion.speed("panel") !== 0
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

      contentItem: Icon {
        anchors.centerIn: parent
        name: "settings"
        tint: Theme.foreground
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

      contentItem: Icon {
        anchors.centerIn: parent
        name: "x"
        tint: Theme.foreground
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
        duration: Motion.stagger(order, Motion.cascadeStepMs, "panel")
      }
      NumberAnimation {
        target: parent
        property: "opacity"
        from: 0
        to: 1
        duration: Motion.duration(Motion.blendMs, "panel")
      }
    }
  }

  component ProviderTab: Controls.AbstractButton {
    id: tab

    property string iconName: ""
    property bool isActive: false

    Layout.fillWidth: true
    implicitHeight: 36
    hoverEnabled: true
    Accessible.role: Accessible.Button

    Keys.onPressed: event => {
      if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
        clicked();
        event.accepted = true;
      }
    }

    contentItem: RowLayout {
      anchors.centerIn: parent
      spacing: 8

      Icon {
        name: tab.iconName
        tint: tab.isActive ? Theme.background : Theme.mutedForeground
      }

      Text {
        color: tab.isActive ? Theme.background : Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 13
        font.weight: Font.Medium
        text: tab.text
      }
    }

    background: Rectangle {
      radius: 8
      color: tab.isActive ? Theme.primary : tab.hovered && tab.enabled ? Theme.elevated : "transparent"
      border.width: tab.visualFocus ? 2 : 0
      border.color: Theme.primary
    }
  }

  ColumnLayout {
    width: root.contentWidth
    spacing: 12

    Enter {
      id: tabsEnter

      Layout.fillWidth: true
      order: 0

      RowLayout {
        id: tabRow

        Layout.fillWidth: true
        spacing: 4

        ProviderTab {
          id: claudeTab

          iconName: "asterisk"
          text: qsTr("Claude")
          isActive: true
          Accessible.name: qsTr("Claude")
          onClicked: AiUsage.refresh()
        }

        ProviderTab {
          id: codexTab

          iconName: "terminal"
          text: qsTr("Codex")
          enabled: false
          Accessible.name: qsTr("Codex")
          Accessible.description: qsTr("Not available yet")
        }

        ProviderTab {
          id: agyTab

          iconName: "orbit"
          text: qsTr("Agy")
          enabled: false
          Accessible.name: qsTr("Agy")
          Accessible.description: qsTr("Not available yet")
        }

        ProviderTab {
          id: museTab

          iconName: "audio-waveform"
          text: qsTr("Muse")
          enabled: false
          Accessible.name: qsTr("Muse")
          Accessible.description: qsTr("Not available yet")
        }
      }
    }

    Enter {
      id: accountEnter

      Layout.fillWidth: true
      order: 1

      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Icon {
          name: "asterisk"
          tint: Theme.primary
        }

        Text {
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 14
          font.weight: Font.DemiBold
          text: qsTr("Claude Code")
        }

        Text {
          visible: AiUsage.plan !== ""
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: AiUsage.plan
        }
      }
    }

    StateRow {
      visible: AiUsage.state === "stale"
      iconName: "circle-alert"
      iconTint: Theme.warning
      message: qsTr("Offline. Showing data from %1.").arg(UsageLogic.formatUpdated(AiUsage.nowMs - AiUsage.fetchedAtMs))
    }

    StateRow {
      visible: AiUsage.state === "loading" && !AiUsage.snapshot
      iconName: "refresh-cw"
      spinning: true
      message: qsTr("Reading usage…")
    }

    StateRow {
      visible: AiUsage.state === "signed-out"
      iconName: "key-round"
      message: qsTr("Claude is not signed in")
      detail: qsTr("Run claude and sign in, then refresh.")
      actionLabel: qsTr("Refresh usage")
      onActionTriggered: AiUsage.refresh()
    }

    StateRow {
      visible: AiUsage.state === "expired"
      iconName: "circle-alert"
      iconTint: Theme.warning
      message: qsTr("Claude session expired")
      detail: qsTr("Open Claude Code once to renew it.")
      actionLabel: qsTr("Refresh usage")
      onActionTriggered: AiUsage.refresh()
    }

    StateRow {
      visible: AiUsage.state === "error"
      iconName: "circle-alert"
      iconTint: Theme.destructive
      message: qsTr("Usage service unreachable")
      detail: qsTr("Check the connection and try again.")
      actionLabel: qsTr("Retry usage")
      emphasizeAction: true
      onActionTriggered: AiUsage.refresh()
    }

    Flickable {
      id: cardsView

      property string watchedState: AiUsage.state
      onWatchedStateChanged: {
        if (root.showCards) {
          root.fadeCards();
        }
      }

      visible: root.showCards
      Layout.fillWidth: true
      implicitHeight: Math.min(cardsColumn.implicitHeight, 560)
      contentWidth: width
      contentHeight: cardsColumn.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      Controls.ScrollBar.vertical: Controls.ScrollBar {
      }

      NumberAnimation {
        id: cardsFade

        target: cardsView
        property: "opacity"
        duration: Motion.duration(Motion.fadeMs, "panel")
      }

      ColumnLayout {
        id: cardsColumn

        width: parent.width
        spacing: 12

        Repeater {
          id: cardsRepeater

          model: root.shownWindows

          UsageCard {
            required property var modelData
            required property int index

            order: 2 + index
            cardTitle: UsageLogic.windowTitle(modelData.id)
            percent: modelData.percent
            status: UsageLogic.status(modelData, AiUsage.nowMs)
            elapsed: {
              const p = UsageLogic.pace(modelData, AiUsage.nowMs);
              return p.elapsed === undefined ? -1 : p.elapsed;
            }
            showMarker: modelData.startMs !== null && modelData.startMs !== undefined
              && modelData.endMs !== null && modelData.endMs !== undefined
            caption: UsageLogic.paceCaption(modelData, AiUsage.nowMs)
            Accessible.name: UsageLogic.describeWindow(modelData, AiUsage.nowMs)
          }
        }

        UsageCard {
          id: extraCard

          visible: AiUsage.snapshot && AiUsage.snapshot.extra && AiUsage.snapshot.extra.enabled
          order: 2 + cardsRepeater.count
          cardTitle: qsTr("Extra usage")
          percent: AiUsage.snapshot && AiUsage.snapshot.extra ? AiUsage.snapshot.extra.percent : 0
          status: AiUsage.snapshot && AiUsage.snapshot.extra && AiUsage.snapshot.extra.percent >= 90 ? "critical" : "ok"
          elapsed: -1
          showMarker: false
          captionMono: true
          caption: AiUsage.snapshot && AiUsage.snapshot.extra
            ? UsageLogic.formatMoney(AiUsage.snapshot.extra.used, AiUsage.snapshot.extra.limit, AiUsage.snapshot.extra.currency)
            : ""
          Accessible.name: AiUsage.snapshot && AiUsage.snapshot.extra
            ? qsTr("Extra usage, %1 percent, %2").arg(Math.round(AiUsage.snapshot.extra.percent)).arg(UsageLogic.formatMoney(AiUsage.snapshot.extra.used, AiUsage.snapshot.extra.limit, AiUsage.snapshot.extra.currency))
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
      text: qsTr("Updated %1").arg(UsageLogic.formatUpdated(AiUsage.nowMs - AiUsage.fetchedAtMs))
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
