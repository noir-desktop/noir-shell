import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Shapes
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Wayland
import "lib/frame.js" as FrameLogic
import "lib/screens.js" as Screens
import "lib/widgets.js" as WidgetsLogic
import "lib/widgetsidebar.js" as SidebarLogic
import "ui" as Ui

// Overlay panel listing the docked widget cards. It opens on the bar
// output from the configured screen edge and overlays the windows without
// moving them. Closed means unloaded: the card content lives in a Loader
// that is active only while open or sliding out, and no timer runs here.
PanelWindow {
  id: root

  readonly property var activeScreens: WidgetSidebar.activeOutput !== ""
    ? Screens.select(Quickshell.screens, WidgetSidebar.activeOutput)
    : []
  readonly property var barScreen: root.activeScreens.length > 0
    ? root.activeScreens[0]
    : WidgetsLogic.widgetScreen(Quickshell.screens, Config.barMonitor)
  onBarScreenChanged: {
    if (root.open) {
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
    }
  }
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
  readonly property real effectiveAlpha: Config.barOpacity < 1 ? Config.barOpacity : (Config.barBlur ? 0.72 : 1)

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

  // Sidebar edit state: drag-to-reorder and drag-out-to-desktop both
  // start from the grip tab in edit mode. dragFrom/dragTo are slots in
  // shownIds; the dragged card follows the pointer while the siblings
  // preview the move through dragOffsets.
  property string dragId: ""
  property int dragFrom: -1
  property int dragTo: -1
  property bool dragOut: false
  property real pressWX: 0
  property real pressWY: 0
  property real dragWX: 0
  property real dragWY: 0
  property real dragCY: 0
  property string pendingGripId: ""
  property string refocusId: ""

  readonly property int cardSpacing: 24
  readonly property var cardHeights: root.shownIds.map(function (cardId) { return root.cardHeight(cardId); })
  readonly property real cardsTotalHeight: {
    let h = 0;
    for (let i = 0; i < root.cardHeights.length; i++) {
      if (i > 0) {
        h += root.cardSpacing;
      }
      h += root.cardHeights[i];
    }
    return h;
  }
  function cardBaseY(idx: int): real {
    const pad = WidgetEditor.active ? 16 : 0;
    let yPos = pad;
    for (let i = 0; i < idx && i < root.cardHeights.length; i++) {
      yPos += root.cardHeights[i] + root.cardSpacing;
    }
    return yPos;
  }
  readonly property var externalDragRect: {
    if (!root.panelDropActive) {
      return null;
    }
    const ghost = WidgetEditor.dragGhost;
    if (ghost !== null) {
      return ghost;
    }
    const fc = WidgetEditor.focusedCard;
    return fc !== null ? (WidgetEditor.cardRects[fc.id] || null) : null;
  }
  readonly property string externalDragId: {
    if (!root.panelDropActive) {
      return "";
    }
    const ghost = WidgetEditor.dragGhost;
    if (ghost !== null) {
      return ghost.cardId || "";
    }
    const fc = WidgetEditor.focusedCard;
    return fc !== null ? (fc.id || "") : "";
  }
  readonly property real externalCardHeight: root.externalDragId !== "" ? root.cardHeight(root.externalDragId) : 160
  readonly property int externalDropSlot: {
    if (!root.panelDropActive || root.externalDragRect === null) {
      return -1;
    }
    const centerY = root.externalDragRect.y + root.externalDragRect.height / 2;
    const localY = centerY - root.rect.y - 16 - 44 - (WidgetEditor.active ? 16 : 0);
    return SidebarLogic.insertIndexAt(root.cardHeights, root.cardSpacing, localY);
  }
  readonly property var dragOffsets: {
    if (root.dragId !== "" && !root.dragOut && root.dragFrom >= 0 && root.dragTo >= 0) {
      return SidebarLogic.reorderOffsets(root.cardHeights, root.cardSpacing, root.dragFrom, root.dragTo);
    }
    if (root.panelDropActive && root.externalDropSlot >= 0) {
      return SidebarLogic.insertOffsets(root.cardHeights, root.cardSpacing, root.externalDropSlot, root.externalCardHeight);
    }
    return [];
  }
  readonly property int activePlaceholderSlot: (root.dragId !== "" && !root.dragOut && root.dragTo >= 0)
    ? root.dragTo
    : (root.panelDropActive && root.externalDropSlot >= 0 ? root.externalDropSlot : -1)
  readonly property real activePlaceholderHeight: (root.dragId !== "" && !root.dragOut)
    ? root.cardHeight(root.dragId)
    : (root.panelDropActive ? root.externalCardHeight : 0)
  readonly property real activePlaceholderY: {
    if (root.activePlaceholderSlot < 0) {
      return 0;
    }
    const pad = WidgetEditor.active ? 16 : 0;
    let yPos = pad;
    if (root.dragId !== "" && !root.dragOut && root.dragFrom >= 0) {
      const order = SidebarLogic.moveIdTo(root.shownIds, root.dragFrom, root.dragTo);
      const pos = order.indexOf(root.dragId);
      for (let i = 0; i < pos; i++) {
        yPos += root.cardHeight(order[i]) + root.cardSpacing;
      }
      return yPos;
    }
    for (let j = 0; j < root.activePlaceholderSlot && j < root.cardHeights.length; j++) {
      yPos += root.cardHeights[j] + root.cardSpacing;
    }
    return yPos;
  }

  // Display order with the dragged card moved to its drop slot.
  function droppedOrder(): var {
    if (root.dragFrom < 0 || root.dragTo < 0 || root.dragFrom === root.dragTo) {
      return root.shownIds.slice();
    }
    return SidebarLogic.moveIdTo(root.shownIds, root.dragFrom, root.dragTo);
  }

  function resetDrag(): void {
    root.dragId = "";
    root.dragFrom = -1;
    root.dragTo = -1;
    root.dragOut = false;
    root.pendingGripId = "";
    scrollTimer.stop();
  }

  // Keyboard reorder (Alt+Up/Down on a pin button): persist the move and
  // hand focus back to the same card once the delegates rebuild.
  function moveDocked(cardId: string, dir: int): void {
    const next = SidebarLogic.moveId(root.shownIds, cardId, dir);
    if (next.join(",") === root.shownIds.join(",")) {
      return;
    }
    root.refocusId = cardId;
    Config.setKeys(SidebarLogic.dockOrderEntries(next));
  }

  // Drop outside the panel: the card leaves the sidebar and lands on the
  // desktop under the pointer, keeping its saved size.
  function undockAt(cardId: string, wx: real, wy: real): void {
    const left = root.area !== null ? root.area.insets.left : 0;
    const top = root.area !== null ? root.area.insets.top : 0;
    const layout = Config.widgetLayout[cardId];
    const savedW = layout !== undefined && typeof layout.width === "number" ? layout.width : NaN;
    const savedH = layout !== undefined && typeof layout.height === "number" ? layout.height : NaN;
    const fallback = WidgetsLogic.DEFAULT_LAYOUT[cardId];
    const w = isFinite(savedW) ? savedW : (fallback !== undefined ? fallback.width : 344);
    const h = isFinite(savedH) ? savedH : (fallback !== undefined ? fallback.height : 200);
    const areaW = root.area !== null ? root.area.areaW : 0;
    const areaH = root.area !== null ? root.area.areaH : 0;
    const pos = WidgetsLogic.clampPosition(wx - left - w / 2, wy - top - h / 2, w, h, areaW, areaH);
    const name = root.barScreen !== null ? root.barScreen.name : "";
    Config.setKeys([
      { path: ["widgets", "layout", cardId, "monitor"], value: name },
      { path: ["widgets", "layout", cardId, "x"], value: pos.x },
      { path: ["widgets", "layout", cardId, "y"], value: pos.y },
      { path: ["widgets", "layout", cardId, "docked"], value: false }
    ]);
  }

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
  WlrLayershell.namespace: Config.barBlur ? "noir-shell-sidebar" : "noir-shell-sidebar-noblur"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

  // True while a desktop card is dragged over the open sidebar panel.
  readonly property bool panelDropActive: {
    if (!WidgetEditor.active || !WidgetEditor.dragging || root.dragId !== "" || root.barScreen === null) {
      return false;
    }
    const ghost = WidgetEditor.dragGhost;
    if (ghost !== null) {
      return ghost.targetScreen === root.barScreen.name
        && SidebarLogic.hitsDropZone(ghost, root.rect);
    }
    const fc = WidgetEditor.focusedCard;
    if (fc !== null && fc.screen === root.barScreen.name) {
      const live = WidgetEditor.cardRects[fc.id];
      return live !== undefined && live.screen === root.barScreen.name
        && SidebarLogic.hitsDropZone(live, root.rect);
    }
    return false;
  }

  // In edit mode the mask covers only the panel so desktop cards and the
  // edit toolbar stay clickable, expanding to the whole screen only while
  // dragging a card out of the sidebar. Outside edit mode the full-screen
  // mask catches outside clicks to close the panel.
  readonly property bool maskActive: root.open || root.closing
  readonly property bool maskFullScreen: root.maskActive && (!WidgetEditor.active || root.dragId !== "")
  mask: Region {
    Region {
      x: !root.maskActive ? 0 : (root.maskFullScreen ? 0 : panel.x)
      y: !root.maskActive ? 0 : (root.maskFullScreen ? 0 : panel.y)
      width: !root.maskActive || root.barScreen === null ? 0 : (root.maskFullScreen ? root.barScreen.width : panel.width)
      height: !root.maskActive || root.barScreen === null ? 0 : (root.maskFullScreen ? root.barScreen.height : panel.height)
    }
  }

  onVisibleChanged: {
    if (visible) {
      keyScope.forceActiveFocus();
    }
  }

  Connections {
    target: WidgetEditor

    function onActiveChanged(): void {
      if (!WidgetEditor.active) {
        root.resetDrag();
      }
    }
  }

  // Edge autoscroll while a reorder drag nears the viewport top or
  // bottom; the drop slot follows the pointer under the scrolling list.
  Timer {
    id: scrollTimer

    interval: 50
    repeat: true
    onTriggered: {
      if (root.dragId === "" || root.dragOut) {
        return;
      }
      const limit = Math.max(0, cardScroller.contentHeight - cardScroller.height);
      if (limit <= 0) {
        return;
      }
      const local = cardScroller.mapFromItem(keyScope, root.dragWX, root.dragWY);
      const edge = 48;
      const step = 24;
      const top = cardScroller.contentY;
      let next = top;
      if (local.y < edge) {
        next = Math.max(0, top - step);
      } else if (local.y > cardScroller.height - edge) {
        next = Math.min(limit, top + step);
      }
      if (next !== top) {
        cardScroller.contentY = next;
        root.dragCY += next - top;
        root.dragTo = Math.min(SidebarLogic.insertIndexAt(root.cardHeights, root.cardSpacing, root.dragCY),
          root.shownIds.length - 1);
      }
    }
  }

  onOpenChanged: {
    if (!root.open) {
      root.resetDrag();
    }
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

    // Transparent backdrop: a click outside the panel closes it (disabled
    // in edit mode so desktop cards remain interactive).
    MouseArea {
      anchors.fill: parent
      visible: !WidgetEditor.active
      enabled: !WidgetEditor.active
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
        radius: Config.frameRadius
        color: Qt.alpha(Theme.background, root.effectiveAlpha)
        border.width: root.panelDropActive ? 2 : 1
        border.color: root.panelDropActive ? Theme.primary : Theme.border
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

            Controls.AbstractButton {
              id: editPill

              visible: !WidgetEditor.active
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              leftPadding: 12
              rightPadding: 12
              implicitWidth: implicitContentWidth + leftPadding + rightPadding
              implicitHeight: 30
              focusPolicy: Qt.StrongFocus
              hoverEnabled: true
              Accessible.role: Accessible.Button
              Accessible.name: qsTr("Edit widgets")

              HoverHandler {
                cursorShape: Qt.PointingHandCursor
              }

              Keys.onPressed: event => {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                  clicked();
                  event.accepted = true;
                }
              }

              contentItem: Row {
                spacing: 6

                Item {
                  anchors.verticalCenter: parent.verticalCenter
                  width: 14
                  height: 14

                  Image {
                    id: pencilSource

                    anchors.fill: parent
                    fillMode: Image.PreserveAspectFit
                    sourceSize.width: 14
                    sourceSize.height: 14
                    smooth: true
                    source: Qt.resolvedUrl("icons/pencil.svg")
                    visible: false
                  }

                  Rectangle {
                    id: pencilTint

                    anchors.fill: parent
                    color: Theme.foreground
                    visible: false
                  }

                  OpacityMask {
                    anchors.fill: parent
                    source: pencilTint
                    maskSource: pencilSource
                    visible: pencilSource.status === Image.Ready
                  }
                }

                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  color: Theme.foreground
                  font.family: "Inter"
                  font.pixelSize: 12
                  font.weight: Font.Medium
                  textFormat: Text.PlainText
                  text: qsTr("Edit widgets")
                }
              }

              background: Rectangle {
                radius: Ui.Tokens.radiusPill
                color: editPill.down ? Theme.neutral
                  : editPill.hovered ? Qt.tint(Theme.elevated, Qt.alpha(Theme.foreground, 0.1))
                  : Qt.tint(Theme.elevated, Qt.alpha(Theme.foreground, 0.05))
                border.width: editPill.visualFocus ? 2 : 1
                border.color: Theme.primary
              }

              onClicked: {
                WidgetSidebar.returnFocusItem = null;
                WidgetEditor.edit();
              }
            }

            Row {
              visible: WidgetEditor.active
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              spacing: 8

              Ui.PanelPill {
                anchors.verticalCenter: parent.verticalCenter
                iconName: "refresh-cw"
                label: qsTr("Reset")
                Accessible.name: qsTr("Reset widget layout")
                onClicked: WidgetEditor.reset()
              }

              Ui.PanelPill {
                anchors.verticalCenter: parent.verticalCenter
                iconName: "check"
                label: qsTr("Done")
                accentBorder: true
                Accessible.name: qsTr("Done editing widgets")
                onClicked: WidgetEditor.done()
              }
            }
          }

          Flickable {
            id: cardScroller

            x: -10
            width: parent.width + 20
            height: Math.max(0, parent.parent.height - y - 16)
            contentWidth: width
            contentHeight: cardsContainer.height
            clip: !root.dragOut
            boundsBehavior: Flickable.StopAtBounds
            interactive: root.dragId === ""

            Item {
              id: cardsContainer

              readonly property real topPad: WidgetEditor.active ? 16 : 0
              x: 10
              width: 344
              height: root.shownIds.length > 0
                ? (root.cardsTotalHeight + topPad * 2 + (root.panelDropActive ? root.externalCardHeight + root.cardSpacing : 0))
                : emptyState.implicitHeight

              // Slot preview showing where the dragged card (internal reorder
              // or incoming desktop card) will land.
              Rectangle {
                id: dropPlaceholder

                visible: root.activePlaceholderSlot >= 0 && root.activePlaceholderHeight > 0
                x: 0
                y: root.activePlaceholderY
                width: 344
                height: root.activePlaceholderHeight
                z: 0
                radius: Ui.Tokens.radiusCard
                color: Qt.alpha(Theme.primary, 0.10)
                border.width: 2
                border.color: Theme.primary

                Behavior on y {
                  enabled: root.animate
                  NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                }
              }

              Repeater {
                model: root.shownIds

                delegate: Item {
                  id: cardDelegate

                  required property int index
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
                  z: cardDelegate.isDragged ? 5 : 1

                  readonly property int slotIndex: cardDelegate.index
                  readonly property bool isDragged: root.dragId !== "" && root.dragId === cardDelegate.cardId
                  readonly property real slotOffset: {
                    if (cardDelegate.isDragged) {
                      return 0;
                    }
                    const offs = root.dragOffsets;
                    return cardDelegate.slotIndex < offs.length ? offs[cardDelegate.slotIndex] : 0;
                  }
                  readonly property real targetY: {
                    const _heights = root.cardHeights;
                    const _pad = cardsContainer.topPad;
                    return root.cardBaseY(cardDelegate.slotIndex) + cardDelegate.slotOffset;
                  }
                  property real dragStartY: 0

                  x: cardDelegate.isDragged && root.dragOut ? root.dragWX - root.pressWX : 0
                  y: cardDelegate.isDragged
                    ? (cardDelegate.dragStartY + (root.dragWY - root.pressWY))
                    : cardDelegate.targetY

                  Behavior on y {
                    enabled: root.animate && !cardDelegate.isDragged
                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                  }

                  Accessible.role: Accessible.Grouping
                  Accessible.name: cardId + qsTr(" widget")

                  function reportCardLive(): void {
                    if (!WidgetEditor.active || root.barScreen === null) {
                      return;
                    }
                    const pos = cardDelegate.mapToItem(keyScope, 0, 0);
                    const left = root.area !== null ? root.area.insets.left : 0;
                    const top = root.area !== null ? root.area.insets.top : 0;
                    WidgetEditor.setCardLive(cardDelegate.cardId, {
                      screen: root.barScreen.name,
                      x: pos.x - left,
                      y: pos.y - top,
                      width: cardDelegate.width,
                      height: cardDelegate.height
                    });
                  }

                  HoverHandler {
                    id: cardHover
                  }

                  // Edit outline matching desktop cards: dotted gray at rest,
                  // dashed amber while dragging.
                  Shape {
                    id: outlineShape

                    anchors.fill: parent
                    anchors.margins: -3
                    visible: WidgetEditor.active
                    z: 1

                    ShapePath {
                      readonly property real r: 18

                      strokeColor: cardDelegate.isDragged ? Theme.primary : Theme.outline
                      strokeWidth: 2
                      strokeStyle: ShapePath.DashLine
                      dashPattern: cardDelegate.isDragged ? [5, 4] : [1, 3]
                      fillColor: "transparent"
                      startX: 1 + r
                      startY: 1

                      PathLine { x: outlineShape.width - 1 - 18; y: 1 }
                      PathArc { x: outlineShape.width - 1; y: 1 + 18; radiusX: 18; radiusY: 18 }
                      PathLine { x: outlineShape.width - 1; y: outlineShape.height - 1 - 18 }
                      PathArc { x: outlineShape.width - 1 - 18; y: outlineShape.height - 1; radiusX: 18; radiusY: 18 }
                      PathLine { x: 1 + 18; y: outlineShape.height - 1 }
                      PathArc { x: 1; y: outlineShape.height - 1 - 18; radiusX: 18; radiusY: 18 }
                      PathLine { x: 1; y: 1 + 18 }
                      PathArc { x: 1 + 18; y: 1; radiusX: 18; radiusY: 18 }
                    }
                  }

                  // Six-dot grip tab straddling the top-left border, like
                  // the desktop cards; turns amber while dragging.
                  Rectangle {
                    id: gripTab

                    visible: WidgetEditor.active
                    x: 16
                    y: -11
                    width: 32
                    height: 16
                    radius: 8
                    z: 2
                    color: cardDelegate.isDragged ? Theme.primary : Theme.elevated

                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Reorder %1 widget").arg(cardDelegate.cardId)

                    Grid {
                      anchors.centerIn: parent
                      columns: 3
                      rows: 2
                      rowSpacing: 3
                      columnSpacing: 3

                      Repeater {
                        model: 6

                        Rectangle {
                          width: 4
                          height: 4
                          radius: 2
                          color: cardDelegate.isDragged ? Theme.onPrimary : Theme.mutedForeground
                        }
                      }
                    }
                  }

                  // Full-card drag surface in edit mode, matching desktop
                  // cards: dragging reorders inside the sidebar or pulls
                  // the card out onto the desktop.
                  MouseArea {
                    id: dragMouse

                    anchors.fill: parent
                    z: 2
                    hoverEnabled: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    preventStealing: true
                    visible: WidgetEditor.active
                    enabled: WidgetEditor.active
                      && (root.dragId === "" || root.dragId === cardDelegate.cardId)

                    onPressed: mouse => {
                      if (root.pendingGripId !== "" && root.pendingGripId !== cardDelegate.cardId) {
                        return;
                      }
                      if (root.dragId !== "" && root.dragId !== cardDelegate.cardId) {
                        return;
                      }
                      const win = dragMouse.mapToItem(keyScope, mouse.x, mouse.y);
                      cardDelegate.dragStartY = cardDelegate.y;
                      root.pressWX = win.x;
                      root.pressWY = win.y;
                      root.dragWX = win.x;
                      root.dragWY = win.y;
                      root.dragCY = cardDelegate.y + cardDelegate.height / 2 - cardsContainer.topPad;
                      root.pendingGripId = cardDelegate.cardId;
                    }
                    onPositionChanged: mouse => {
                      if (root.pendingGripId !== cardDelegate.cardId
                        && root.dragId !== cardDelegate.cardId) {
                        return;
                      }
                      const win = dragMouse.mapToItem(keyScope, mouse.x, mouse.y);
                      if (root.dragId === "") {
                        const dx = win.x - root.pressWX;
                        const dy = win.y - root.pressWY;
                        if (Math.sqrt(dx * dx + dy * dy) < 8) {
                          return;
                        }
                        root.dragId = cardDelegate.cardId;
                        root.dragFrom = cardDelegate.slotIndex;
                        root.dragTo = cardDelegate.slotIndex;
                        scrollTimer.start();
                      }
                      root.dragWX = win.x;
                      root.dragWY = win.y;
                      root.dragCY = cardDelegate.y + cardDelegate.height / 2 - cardsContainer.topPad;
                      root.dragOut = win.x < panel.x - 8 || win.x > panel.x + panel.width + 8
                        || win.y < panel.y - 8 || win.y > panel.y + panel.height + 8;
                      if (!root.dragOut) {
                        root.dragTo = Math.min(
                          SidebarLogic.insertIndexAt(root.cardHeights, root.cardSpacing, root.dragCY),
                          root.shownIds.length - 1);
                      }
                    }
                    onReleased: mouse => {
                      const active = root.dragId === cardDelegate.cardId;
                      const wasOut = root.dragOut;
                      const win = dragMouse.mapToItem(keyScope, mouse.x, mouse.y);
                      const id = cardDelegate.cardId;
                      const from = root.dragFrom;
                      const slot = Math.min(
                        SidebarLogic.insertIndexAt(root.cardHeights, root.cardSpacing,
                          cardDelegate.y + cardDelegate.height / 2 - cardsContainer.topPad),
                        root.shownIds.length - 1);
                      root.resetDrag();
                      if (!active) {
                        return;
                      }
                      if (wasOut) {
                        root.undockAt(id, win.x, win.y);
                        return;
                      }
                      if (slot !== from) {
                        Config.setKeys(SidebarLogic.dockOrderEntries(
                          SidebarLogic.moveIdTo(root.shownIds, from, slot)));
                      }
                    }
                    onCanceled: root.resetDrag()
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

                  // Gear button left of the close button in edit mode, matching
                  // desktop cards; opens the card settings popover.
                  Controls.AbstractButton {
                    id: gearButton

                    visible: WidgetEditor.active && !cardDelegate.isDragged
                    enabled: WidgetEditor.active && !cardDelegate.isDragged
                    x: cardDelegate.width - 40
                    y: -14
                    width: 22
                    height: 22
                    z: 3
                    hoverEnabled: true
                    focusPolicy: Qt.StrongFocus
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Card settings")

                    HoverHandler {
                      cursorShape: Qt.PointingHandCursor
                    }

                    background: Rectangle {
                      radius: 11
                      color: gearButton.hovered ? Qt.tint(Theme.elevated, Qt.alpha(Theme.foreground, 0.1)) : Theme.elevated
                      border.width: gearButton.visualFocus ? 2 : 1
                      border.color: gearButton.visualFocus ? Theme.primary : Theme.border
                    }

                    contentItem: Item {
                      Ui.Icon {
                        anchors.centerIn: parent
                        width: 12
                        height: 12
                        name: "settings"
                        tint: Theme.foreground
                      }
                    }

                    onClicked: {
                      if (root.barScreen !== null) {
                        cardDelegate.reportCardLive();
                        WidgetEditor.togglePopover(root.barScreen.name, cardDelegate.cardId);
                      }
                    }
                  }

                  // Close button straddling the top-right corner in edit
                  // mode, like the desktop cards; it removes the widget
                  // (it comes back from Settings).
                  Controls.AbstractButton {
                    id: closeButton

                    visible: WidgetEditor.active && !cardDelegate.isDragged
                    enabled: WidgetEditor.active && !cardDelegate.isDragged
                    x: cardDelegate.width - 14
                    y: -14
                    width: 22
                    height: 22
                    z: 3
                    hoverEnabled: true
                    focusPolicy: Qt.StrongFocus
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Remove %1 widget").arg(cardDelegate.cardId)

                    HoverHandler {
                      cursorShape: Qt.PointingHandCursor
                    }

                    background: Rectangle {
                      radius: 11
                      color: closeButton.hovered ? Qt.tint(Theme.elevated, Qt.alpha(Theme.foreground, 0.1)) : Theme.elevated
                      border.width: closeButton.visualFocus ? 2 : 1
                      border.color: closeButton.visualFocus ? Theme.primary : Theme.border
                    }

                    contentItem: Item {
                      Ui.Icon {
                        anchors.centerIn: parent
                        width: 12
                        height: 12
                        name: "x"
                        tint: Theme.foreground
                      }
                    }

                    onClicked: WidgetEditor.removeCard(cardDelegate.cardId)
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
                    visible: !WidgetEditor.active && (cardHover.hovered || hovered || visualFocus)
                    hoverEnabled: true
                    focusPolicy: Qt.StrongFocus
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Undock %1 widget").arg(cardDelegate.cardId)

                    Component.onCompleted: {
                      if (root.refocusId === cardDelegate.cardId) {
                        root.refocusId = "";
                        pinButton.forceActiveFocus();
                      }
                    }

                    Keys.onPressed: event => {
                      if ((event.modifiers & Qt.AltModifier) === 0) {
                        return;
                      }
                      if (event.key === Qt.Key_Up) {
                        root.moveDocked(cardDelegate.cardId, -1);
                        event.accepted = true;
                      } else if (event.key === Qt.Key_Down) {
                        root.moveDocked(cardDelegate.cardId, 1);
                        event.accepted = true;
                      }
                    }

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
                id: emptyState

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
