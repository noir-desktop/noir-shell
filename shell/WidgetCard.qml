import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Shapes
import Quickshell
import "lib/frame.js" as FrameLogic
import "lib/widgets.js" as WidgetsLogic
import "ui" as Ui

// One interactive desktop widget card shared by the built-in cards and by
// plugin widget cards. The card follows the pointer in edit mode, drops
// across outputs, jumps between outputs through its chips, and moves with
// the keyboard through WidgetEditor; it saves every move to the config
// itself. The window that hosts it only positions it and masks it.
Item {
  id: root

  required property string cardId
  required property string screenName
  required property real screenX
  required property real screenY
  required property real insetLeft
  required property real insetTop
  required property real areaW
  required property real areaH
  required property real savedX
  required property real savedY
  required property real normalOffsetX
  required property real normalOffsetY
  required property real cardW
  required property real cardH
  required property bool editMode
  required property Component content
  required property real fadeMs
  required property real risePx

  property var dragPos: null

  visible: opacity > 0.01
  opacity: 1

  Behavior on opacity {
    NumberAnimation {
      duration: root.fadeMs
      easing.type: Easing.OutCubic
    }
  }

  transform: Translate {
    y: (1 - root.opacity) * root.risePx
  }

  readonly property real baseX: root.savedX - (root.editMode ? 0 : root.normalOffsetX)
  readonly property real baseY: root.savedY - (root.editMode ? 0 : root.normalOffsetY)
  readonly property var pendingPos: (WidgetEditor.pendingKey !== null && WidgetEditor.pendingKey.id === root.cardId && WidgetEditor.pendingKey.monitor === root.screenName)
    ? { x: WidgetEditor.pendingKey.x, y: WidgetEditor.pendingKey.y }
    : null
  readonly property bool isFocused: WidgetEditor.focusedCard !== null && WidgetEditor.focusedCard.id === root.cardId && WidgetEditor.focusedCard.screen === root.screenName
  readonly property real liveX: root.dragPos !== null ? root.dragPos.x
    : (root.pendingPos !== null ? root.pendingPos.x : root.baseX)
  readonly property real liveY: root.dragPos !== null ? root.dragPos.y
    : (root.pendingPos !== null ? root.pendingPos.y : root.baseY)
  readonly property var liveRect: ({ x: root.liveX, y: root.liveY, width: root.cardW, height: root.cardH })

  x: root.liveRect.x
  y: root.liveRect.y
  width: root.cardW
  height: root.cardH

  Accessible.role: Accessible.Grouping
  Accessible.name: root.cardId + " widget, on " + root.screenName + ", position " + root.savedX + ", " + root.savedY

  function reportSize(): void {
    WidgetEditor.cardSizes[root.cardId] = { width: root.width, height: root.height };
  }

  // Usable area of any output: global geometry plus usable size, so
  // drops, chips and key moves clamp against the target output.
  function areaFor(outputName: string): var {
    return FrameLogic.usableAreaFor(Quickshell.screens, outputName, {
      style: Config.frameStyle,
      layout: Config.barLayout,
      singleEdge: FrameLogic.EDGES.indexOf(Quickshell.env("NOIR_SHELL_BAR_EDGE")) !== -1
        ? Quickshell.env("NOIR_SHELL_BAR_EDGE")
        : "bottom",
      barHeight: Config.barHeight,
      barHeightExplicit: Config.barHeightExplicit,
      frameBorder: Config.frameBorder,
      frameRadius: Config.frameRadius
    });
  }

  function jumpTo(outputName: string): void {
    WidgetEditor.flushKeys();
    const area = root.areaFor(outputName);
    if (area === null) {
      return;
    }
    const pos = WidgetsLogic.clampPosition(root.savedX, root.savedY, area.areaW, area.areaH, root.cardW, root.cardH);
    Config.setKeys([
      { path: ["widgets", "layout", root.cardId, "monitor"], value: outputName },
      { path: ["widgets", "layout", root.cardId, "x"], value: pos.x },
      { path: ["widgets", "layout", root.cardId, "y"], value: pos.y }
    ]);
    WidgetEditor.focusedCard = { screen: outputName, id: root.cardId };
  }

  Component.onCompleted: root.reportSize()

  // Dashed outline with a six-dot grip while editing, plus a solid
  // ring on the keyboard-focused card.
  Shape {
    id: outlineShape

    anchors.fill: parent
    anchors.margins: -3
    visible: WidgetEditor.active

    ShapePath {
      strokeColor: Theme.primary
      strokeWidth: 2
      strokeStyle: ShapePath.DashLine
      dashPattern: [6, 4]
      fillColor: "transparent"
      startX: 1
      startY: 1

      PathLine { x: outlineShape.width - 1; y: 1 }
      PathLine { x: outlineShape.width - 1; y: outlineShape.height - 1 }
      PathLine { x: 1; y: outlineShape.height - 1 }
      PathLine { x: 1; y: 1 }
    }

    // ShapePath has no visible property, so the focus ring stays
    // transparent instead of toggling visibility.
    ShapePath {
      strokeColor: root.isFocused ? Theme.primary : "transparent"
      strokeWidth: 2
      fillColor: "transparent"
      startX: 4
      startY: 4

      PathLine { x: outlineShape.width - 4; y: 4 }
      PathLine { x: outlineShape.width - 4; y: outlineShape.height - 4 }
      PathLine { x: 4; y: outlineShape.height - 4 }
      PathLine { x: 4; y: 4 }
    }
  }

  Grid {
    visible: WidgetEditor.active
    x: 10
    y: 10
    columns: 2
    rows: 3
    rowSpacing: 3
    columnSpacing: 3

    Repeater {
      model: 6

      Rectangle {
        width: 4
        height: 4
        radius: 2
        color: Theme.mutedForeground
      }
    }
  }

  Loader {
    anchors.fill: parent
    sourceComponent: root.content
  }

  // Output chips: one pill per connected output, the active one
  // filled. Clicking jumps the card there and follows it.
  Row {
    visible: WidgetEditor.active
    x: 0
    y: parent.height + 8
    width: parent.width
    clip: true
    spacing: 4

    Repeater {
      model: Quickshell.screens

      delegate: Controls.AbstractButton {
        required property ShellScreen modelData

        readonly property bool chipActive: modelData.name === root.screenName

        width: chipText.implicitWidth + 20
        height: 24
        hoverEnabled: true
        Accessible.name: "Move " + root.cardId + " widget to " + modelData.name

        background: Rectangle {
          radius: 12
          color: chipActive ? Theme.primary : Theme.elevated
          border.width: 1
          border.color: chipActive ? Theme.primary : Theme.border
        }

        contentItem: Text {
          id: chipText

          text: modelData.name
          color: chipActive ? Theme.onPrimary : Theme.foreground
          font.family: "Inter"
          font.pixelSize: 12
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          elide: Text.ElideRight
        }

        onClicked: root.jumpTo(modelData.name)
      }
    }
  }

  MouseArea {
    anchors.fill: parent
    enabled: root.editMode
    hoverEnabled: true
    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

    property real grabDX: 0
    property real grabDY: 0

    // A drag flushes pending key moves first so the saved layout
    // never goes back to a position the user already left.
    onPressed: mouse => {
      WidgetEditor.flushKeys();
      WidgetEditor.dragging = true;
      WidgetEditor.focusedCard = { screen: root.screenName, id: root.cardId };
      grabDX = mouse.x;
      grabDY = mouse.y;
    }
    onPositionChanged: mouse => {
      if (!pressed) {
        return;
      }
      parent.dragPos = WidgetsLogic.dragCard(
        { x: 0, y: 0, width: root.cardW, height: root.cardH },
        grabDX, grabDY,
        parent.x + mouse.x, parent.y + mouse.y,
        root.areaW, root.areaH);
      const gx = root.screenX + root.insetLeft + parent.x + mouse.x;
      const gy = root.screenY + root.insetTop + parent.y + mouse.y;
      const screens = Quickshell.screens.map(s => ({ name: s.name, x: s.x, y: s.y, width: s.width, height: s.height }));
      const target = WidgetsLogic.screenAt(gx, gy, screens);
      WidgetEditor.dropTargetName = target !== null ? target.name : "";
    }
    onReleased: mouse => {
      WidgetEditor.dragging = false;
      WidgetEditor.dropTargetName = "";
      if (parent.dragPos === null) {
        return;
      }
      const gx = root.screenX + root.insetLeft + parent.x + mouse.x;
      const gy = root.screenY + root.insetTop + parent.y + mouse.y;
      const screens = Quickshell.screens.map(s => ({ name: s.name, x: s.x, y: s.y, width: s.width, height: s.height }));
      const target = WidgetsLogic.screenAt(gx, gy, screens);
      const targetName = target !== null ? target.name : root.screenName;
      parent.dragPos = null;
      const area = root.areaFor(targetName);
      if (area === null) {
        return;
      }
      const pos = WidgetsLogic.usablePosition(gx, gy,
        { x: area.x, y: area.y, width: area.width, height: area.height },
        area.insets, root.cardW, root.cardH);
      Config.setKeys([
        { path: ["widgets", "layout", root.cardId, "monitor"], value: targetName },
        { path: ["widgets", "layout", root.cardId, "x"], value: pos.x },
        { path: ["widgets", "layout", root.cardId, "y"], value: pos.y }
      ]);
      if (targetName !== root.screenName) {
        WidgetEditor.focusedCard = { screen: targetName, id: root.cardId };
      }
    }
  }
}
