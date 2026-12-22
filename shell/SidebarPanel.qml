import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Wayland
import "lib/frame.js" as FrameLogic
import "lib/widgets.js" as WidgetsLogic
import "lib/widgetsidebar.js" as SidebarLogic
import "ui" as Ui

// Overlay panel listing the docked widget cards. It opens on the bar
// output from the configured screen edge and overlays the windows without
// moving them. Closed means unloaded: the card content lives in a Loader
// that is active only while open or sliding out, and no timer runs here.
PanelWindow {
  id: root

  readonly property var barScreen: WidgetsLogic.widgetScreen(Quickshell.screens, Config.barMonitor)
  readonly property string edge: Config.widgetSidebarEdge === "left" ? "left" : "right"
  readonly property var area: root.barScreen !== null ? FrameLogic.usableAreaFor(Quickshell.screens, root.barScreen.name, {
    style: Config.frameStyle,
    layout: Config.barLayout,
    singleEdge: FrameLogic.EDGES.indexOf(Quickshell.env("NOIR_SHELL_BAR_EDGE")) !== -1
      ? Quickshell.env("NOIR_SHELL_BAR_EDGE")
      : "bottom",
    barHeight: Config.barHeight,
    barHeightExplicit: Config.barHeightExplicit,
    frameBorder: Config.frameBorder,
    frameRadius: Config.frameRadius
  }) : null
  readonly property var rect: root.area !== null
    ? SidebarLogic.panelRect({ width: root.area.areaW, height: root.area.areaH }, root.edge, 376, 16)
    : { x: 0, y: 0, width: 376, height: 0 }
  readonly property int showX: (root.area !== null ? root.area.insets.left : 0) + root.rect.x
  readonly property int showY: (root.area !== null ? root.area.insets.top : 0) + root.rect.y
  readonly property bool open: WidgetSidebar.open
  property bool closing: false
  readonly property bool animate: Motion.speed("panel") !== 0
  readonly property int slideMs: Motion.duration(Motion.fadeMs, "panel")
  readonly property real hiddenDX: root.edge === "left" ? -Motion.riseDistance : Motion.riseDistance

  // A docked card shows only when it would show on the desktop: a
  // built-in card needs its widgets flag, a plugin card needs the service
  // with a widget component. The header count matches this list.
  readonly property var candidateIds: {
    const ids = [];
    if (Config.widgetClock) {
      ids.push("clock");
    }
    if (Config.widgetSystem) {
      ids.push("system");
    }
    if (Config.widgetWeather) {
      ids.push("weather");
    }
    if (Config.widgetCalendar) {
      ids.push("calendar");
    }
    if (Config.widgetMusic) {
      ids.push("music");
    }
    const wanted = PluginHost.widgetPlugins;
    for (let i = 0; i < wanted.length; i++) {
      if (wanted[i].hasWidget && PluginHost.nativeFor(wanted[i].id) !== null
          && PluginHost.nativeFor(wanted[i].id).widgetComponent !== undefined) {
        ids.push(wanted[i].id);
      }
    }
    return ids;
  }
  readonly property var shownIds: SidebarLogic.dockedIds(root.candidateIds, Config.widgetLayout)

  function pluginInfo(cardId: string): var {
    const wanted = PluginHost.widgetPlugins;
    for (let i = 0; i < wanted.length; i++) {
      if (wanted[i].id === cardId) {
        return wanted[i];
      }
    }
    return null;
  }

  function isBuiltin(cardId: string): bool {
    return WidgetsLogic.CARD_IDS.indexOf(cardId) !== -1;
  }

  function componentForCard(cardId: string): Component {
    if (cardId === "clock") {
      return clockComponent;
    }
    if (cardId === "system") {
      return systemComponent;
    }
    if (cardId === "weather") {
      return weatherComponent;
    }
    if (cardId === "calendar") {
      return calendarComponent;
    }
    if (cardId === "music") {
      return musicComponent;
    }
    return null;
  }

  function cardHeight(cardId: string): real {
    const layout = Config.widgetLayout[cardId];
    const saved = layout ? layout.height : undefined;
    return SidebarLogic.sidebarCardSize(cardId, saved, 344).height;
  }

  screen: root.barScreen
  visible: (root.open || root.closing) && GameMode.active !== true && root.barScreen !== null
  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "noir-shell-sidebar"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

  // The mask is the whole output while open (the transparent part is the
  // click-outside backdrop) and empty while hidden.
  readonly property bool maskActive: root.open || root.closing
  mask: Region {
    Region {
      x: 0
      y: 0
      width: root.maskActive && root.barScreen !== null ? root.barScreen.width : 0
      height: root.maskActive && root.barScreen !== null ? root.barScreen.height : 0
    }
  }

  onVisibleChanged: {
    if (visible) {
      keyScope.forceActiveFocus();
    }
  }

  onOpenChanged: {
    if (root.open) {
      root.closing = false;
      if (root.animate) {
        panel.x = root.showX + root.hiddenDX;
        panel.opacity = 0;
        enterAnim.restart();
      } else {
        enterAnim.stop();
        exitAnim.stop();
        panel.x = root.showX;
        panel.opacity = 1;
      }
    } else if (root.animate && root.visible) {
      root.closing = true;
      exitAnim.restart();
    } else {
      root.closing = false;
    }
  }

  ParallelAnimation {
    id: enterAnim

    NumberAnimation {
      target: panel
      property: "x"
      to: root.showX
      duration: root.slideMs
      easing.type: Easing.OutCubic
    }
    NumberAnimation {
      target: panel
      property: "opacity"
      to: 1
      duration: root.slideMs
      easing.type: Easing.OutCubic
    }
  }

  ParallelAnimation {
    id: exitAnim

    NumberAnimation {
      target: panel
      property: "x"
      to: root.showX + root.hiddenDX
      duration: root.slideMs
      easing.type: Easing.OutCubic
    }
    NumberAnimation {
      target: panel
      property: "opacity"
      to: 0
      duration: root.slideMs
      easing.type: Easing.OutCubic
    }
    onFinished: root.closing = false
  }

  Component {
    id: clockComponent

    ClockWidget {
    }
  }

  Component {
    id: systemComponent

    SystemWidget {
    }
  }

  Component {
    id: weatherComponent

    WeatherWidget {
    }
  }

  Component {
    id: calendarComponent

    CalendarWidget {
    }
  }

  Component {
    id: musicComponent

    MusicWidget {
    }
  }

  FocusScope {
    id: keyScope

    anchors.fill: parent
    focus: true

    Accessible.role: Accessible.Grouping
    Accessible.name: qsTr("Widget sidebar")

    Keys.onPressed: event => {
      if (event.key === Qt.Key_Escape) {
        WidgetSidebar.close();
        event.accepted = true;
      }
    }

    // Transparent backdrop: a click outside the panel closes it.
    MouseArea {
      anchors.fill: parent
      onClicked: WidgetSidebar.close()
    }

    Item {
      id: panel

      x: root.showX
      y: root.showY
      width: 376
      height: root.rect.height

      Rectangle {
        anchors.fill: parent
        radius: Ui.Tokens.radiusCard
        color: Theme.elevated
        border.width: 1
        border.color: Theme.border
      }

      Loader {
        anchors.fill: parent
        anchors.margins: 16
        active: root.open || root.closing
        sourceComponent: panelContent
      }

      Component {
        id: panelContent

        Column {
          width: parent.width
          spacing: 12

          Item {
            width: parent.width
            height: 32

            Row {
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              spacing: 8

              Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.foreground
                font.family: "Inter"
                font.pixelSize: 20
                font.weight: Font.DemiBold
                textFormat: Text.PlainText
                text: qsTr("Widgets")
              }

              Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.mutedForeground
                font.family: "Inter"
                font.pixelSize: 13
                textFormat: Text.PlainText
                text: String(root.shownIds.length)
              }
            }

            Ui.PanelPill {
              id: editPill

              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              label: qsTr("Edit widgets")
              accentBorder: true
              Accessible.name: qsTr("Edit widgets")
              onClicked: {
                WidgetSidebar.returnFocusItem = null;
                WidgetSidebar.close();
                WidgetEditor.edit();
              }
            }
          }

          Flickable {
            width: parent.width
            height: Math.max(0, parent.parent.height - y - 16)
            contentWidth: width
            contentHeight: cardsColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
              id: cardsColumn

              width: parent.width
              spacing: 16

              Repeater {
                model: root.shownIds

                delegate: Item {
                  id: cardDelegate

                  required property string modelData

                  readonly property string cardId: modelData
                  readonly property bool builtin: root.isBuiltin(cardId)
                  readonly property var plugin: builtin ? null : root.pluginInfo(cardId)
                  readonly property var service: builtin ? null : PluginHost.nativeFor(cardId)
                  readonly property bool wantsSpectrum: service !== null
                    && service.wantsSpectrum === true

                  function syncDemand(): void {
                    if (wantsSpectrum) {
                      CavaSpectrum.addWidgetConsumer(cardDelegate);
                    } else {
                      CavaSpectrum.removeWidgetConsumer(cardDelegate);
                    }
                  }

                  Component.onCompleted: syncDemand()
                  Component.onDestruction: CavaSpectrum.removeWidgetConsumer(cardDelegate)
                  onWantsSpectrumChanged: syncDemand()

                  Binding {
                    target: service
                    property: "spectrum"
                    value: CavaSpectrum.widgetEligible ? CavaSpectrum.frame : []
                    when: wantsSpectrum
                  }

                  width: 344
                  height: root.cardHeight(cardId)

                  Accessible.role: Accessible.Grouping
                  Accessible.name: cardId + qsTr(" widget")

                  HoverHandler {
                    id: cardHover
                  }

                  Loader {
                    id: builtinLoader

                    anchors.fill: parent
                    active: cardDelegate.builtin
                    sourceComponent: active ? root.componentForCard(cardDelegate.cardId) : null
                  }

                  Binding {
                    target: builtinLoader.item
                    property: "cardStyle"
                    value: Config.widgetStyle[cardDelegate.cardId]
                  }

                  Binding {
                    target: builtinLoader.item
                    property: "cardId"
                    value: cardDelegate.cardId
                  }

                  WidgetCard {
                    id: pluginChrome

                    anchors.fill: parent
                    visible: !cardDelegate.builtin
                    title: cardDelegate.plugin !== null ? cardDelegate.plugin.name : ""
                    iconName: cardDelegate.plugin !== null ? (cardDelegate.plugin.icon || "") : ""

                    Loader {
                      anchors.fill: parent
                      sourceComponent: cardDelegate.service !== null
                        ? cardDelegate.service.widgetComponent : null
                    }
                  }

                  Binding {
                    target: pluginChrome
                    property: "cardStyle"
                    value: Config.widgetStyle[cardDelegate.cardId]
                  }

                  Binding {
                    target: pluginChrome
                    property: "cardId"
                    value: cardDelegate.cardId
                  }

                  Controls.AbstractButton {
                    id: pinButton

                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 8
                    anchors.rightMargin: 8
                    width: 28
                    height: 28
                    z: 2
                    visible: cardHover.hovered || hovered || visualFocus
                    hoverEnabled: true
                    focusPolicy: Qt.StrongFocus
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Undock %1 widget").arg(cardDelegate.cardId)

                    HoverHandler {
                      cursorShape: Qt.PointingHandCursor
                    }

                    background: Rectangle {
                      radius: 8
                      color: pinButton.hovered ? Qt.tint(Theme.elevated, Qt.alpha(Theme.foreground, 0.1)) : Theme.elevated
                      border.width: pinButton.visualFocus ? 2 : 1
                      border.color: pinButton.visualFocus ? Theme.primary : Theme.border
                    }

                    contentItem: Item {
                      Ui.Icon {
                        anchors.centerIn: parent
                        width: 14
                        height: 14
                        name: "pin"
                        tint: Theme.foreground
                      }
                    }

                    onClicked: Config.setKey(["widgets", "layout", cardDelegate.cardId, "docked"], false)
                  }
                }
              }

              Column {
                width: parent.width
                spacing: 8
                visible: root.shownIds.length === 0

                Ui.Icon {
                  anchors.horizontalCenter: parent.horizontalCenter
                  width: 22
                  height: 22
                  name: "layout-grid"
                  tint: Theme.mutedForeground
                }

                Text {
                  anchors.horizontalCenter: parent.horizontalCenter
                  color: Theme.foreground
                  font.family: "Inter"
                  font.pixelSize: 14
                  font.weight: Font.DemiBold
                  textFormat: Text.PlainText
                  text: qsTr("No docked widgets")
                }

                Text {
                  anchors.horizontalCenter: parent.horizontalCenter
                  horizontalAlignment: Text.AlignHCenter
                  width: parent.width
                  wrapMode: Text.WordWrap
                  color: Theme.mutedForeground
                  font.family: "Inter"
                  font.pixelSize: 13
                  textFormat: Text.PlainText
                  text: qsTr("Drag a widget onto the Sidebar in edit mode.")
                }
              }
            }
          }
        }
      }
    }
  }
}
