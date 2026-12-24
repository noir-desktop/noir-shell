import QtQuick
import QtQuick.Layouts
import "lib/barlayout.js" as BarLayout
import "lib/frame.js" as FrameLogic
import "ui" as Ui

// Items card: the board mirrors the screen (Top above, Bottom below, Left
// and Right on the sides, Hidden in the center). Chips drag between zones,
// bars and the Hidden tray; Alt plus arrows moves the focused chip, Delete
// hides it and Enter on a Hidden chip shows it again. Writes go out
// through writeEntries and writeHidden; the board itself only reads.
Ui.Card {
  id: root

  title: qsTr("Items")

  property var boardLayout: Config.barItems
  property var hiddenIds: Config.barHiddenItems
  property var edgeModes: Config.barEdges

  // The strips are drawn like the real bar: its color and the thickness the
  // user configured (never under the 28 px of a chip).
  readonly property color barColor: Qt.alpha(Theme.background, Config.barOpacity < 1 ? Config.barOpacity : 1)

  function thickness(edge: string): real {
    return Math.max(28, FrameLogic.barThickness(edge, Config.frameStyle, Config.barHeight, Config.barHeightExplicit));
  }

  signal writeEntries(var entries)
  signal writeHidden(var hidden)

  property string dragItemId: ""
  property string dragIcon: ""
  property string dragLabel: ""
  property real ghostBaseX: 0
  property real ghostBaseY: 0
  property real ghostX: 0
  property real ghostY: 0
  property var dragChip: null
  // Drop zones (the bar zones and the Hidden tray) register here; the drop
  // is resolved from the pointer position, not from Qt drag events.
  property var zoneItems: []
  property var hoverZone: null
  property int hoverMarker: -1

  // Items the real bar does not draw: the built-in launcher steps aside
  // while the noir-launcher plugin item exists (same rule as Bar.qml).
  property var shadowedIds: {
    try {
      return PluginHost.entryFor("local.noir-launcher") !== null ? ["launcher"] : [];
    } catch (e) {
      return [];
    }
  }

  function chipIcon(id: string): string {
    try {
      const manifest = PluginHost.iconFor(id);
      if (manifest !== "") {
        return manifest;
      }
    } catch (e) {
    }
    return BarLayout.itemIcon(id, { sidebarEdge: Config.widgetSidebarEdge });
  }

  function isHidden(id: string): bool {
    return (root.hiddenIds || []).indexOf(id) !== -1;
  }

  function zoneChips(edge: string, group: string): var {
    const entry = (root.boardLayout || {})[edge] || {};
    const ids = entry[group] || [];
    return ids.filter(id => !root.isHidden(id) && root.shadowedIds.indexOf(id) === -1);
  }

  function trayChips(): var {
    const ids = root.hiddenIds || [];
    return ids.filter(id => BarLayout.isKnownItem(id) && root.shadowedIds.indexOf(id) === -1);
  }

  function findSpot(id: string): var {
    const layout = root.boardLayout || {};
    for (const edge of ["top", "bottom", "left", "right"]) {
      for (const group of ["leading", "center", "trailing"]) {
        if ((layout[edge] && layout[edge][group] || []).indexOf(id) !== -1) {
          return { edge: edge, group: group };
        }
      }
    }
    return { edge: "", group: "" };
  }

  function zoneDrop(edge: string, group: string, index: int, itemId: string): void {
    if (edge === "") {
      const hidden = BarLayout.hideItem(root.boardLayout, root.hiddenIds, itemId);
      if (hidden.ok) {
        root.writeHidden(hidden.hidden);
      }
      return;
    }
    const moved = BarLayout.moveItem(root.boardLayout, itemId, { edge: edge, group: group, index: index });
    if (!moved.ok) {
      return;
    }
    // One write: two back-to-back writes would both start from the file as
    // it was, and the second would undo the first.
    const entries = BarLayout.boardEntries(moved.layout);
    if (root.isHidden(itemId)) {
      const shown = BarLayout.showItem(moved.layout, root.hiddenIds, itemId);
      if (shown.ok) {
        entries.push({ path: ["bar", "hidden_items"], value: shown.hidden });
      }
    }
    root.writeEntries(entries);
  }

  function chipStep(edge: string, itemId: string, direction: string): void {
    const stepped = BarLayout.stepItem(root.boardLayout, edge, itemId, direction);
    if (stepped.ok) {
      root.writeEntries(BarLayout.boardEntries(stepped.layout));
    }
  }

  function chipDelete(itemId: string): void {
    const hidden = BarLayout.hideItem(root.boardLayout, root.hiddenIds, itemId);
    if (hidden.ok) {
      root.writeHidden(hidden.hidden);
    }
  }

  function chipActivate(itemId: string): void {
    const shown = BarLayout.showItem(root.boardLayout, root.hiddenIds, itemId);
    if (shown.ok) {
      root.writeHidden(shown.hidden);
    }
  }

  function resetBoard(): void {
    const items = {
      top: BarLayout.emptyGroups(),
      bottom: BarLayout.defaultSingleLayout(),
      left: BarLayout.emptyGroups(),
      right: BarLayout.emptyGroups()
    };
    const entries = BarLayout.boardEntries(items);
    for (const edge of ["top", "bottom", "left", "right"]) {
      entries.push({ path: ["bar", "edges", edge, "mode"], value: edge === "bottom" ? "visible" : "hidden" });
    }
    entries.push({ path: ["bar", "hidden_items"], value: [] });
    root.writeEntries(entries);
  }

  function registerZone(item): void {
    root.zoneItems = root.zoneItems.concat([item]);
  }

  function unregisterZone(item): void {
    root.zoneItems = root.zoneItems.filter(zone => zone !== item);
  }

  // The zone under a point in frame coordinates, or null.
  function zoneAt(px: real, py: real): var {
    for (let i = 0; i < root.zoneItems.length; i++) {
      const zone = root.zoneItems[i];
      const at = zone.mapToItem(root.frameItem, 0, 0);
      if (px >= at.x && px < at.x + zone.width && py >= at.y && py < at.y + zone.height) {
        return zone;
      }
    }
    return null;
  }

  // Where the dragged chip's center is now: the zone, the slot in it and
  // the zone-local point.
  function dropTarget(): var {
    const px = root.ghostX + ghost.width / 2;
    const py = root.ghostY + ghost.height / 2;
    const zone = root.zoneAt(px, py);
    if (zone === null) {
      return { zone: null, index: -1 };
    }
    if (zone.isTray === true) {
      return { zone: zone, index: 0 };
    }
    const local = zone.mapFromItem(root.frameItem, px, py);
    return { zone: zone, index: BarLayout.zoneIndexAt(zone.chipRects(), local.x, local.y, zone.vertical) };
  }

  function beginDrag(chip): void {
    root.dragChip = chip;
    root.dragItemId = chip.itemId;
    root.dragIcon = chip.iconName;
    root.dragLabel = chip.iconOnly ? "" : chip.label;
    const at = chip.mapToItem(root.frameItem, 0, 0);
    root.ghostBaseX = at.x;
    root.ghostBaseY = at.y;
    root.ghostX = at.x;
    root.ghostY = at.y;
  }

  function moveDrag(dx: real, dy: real): void {
    root.ghostX = root.ghostBaseX + dx;
    root.ghostY = root.ghostBaseY + dy;
    const target = root.dropTarget();
    root.hoverZone = target.zone;
    root.hoverMarker = target.index;
  }

  // A drop outside every zone changes nothing: the chip simply stays where
  // it was, because the real chip never leaves its slot.
  function endDrag(): void {
    const chip = root.dragChip;
    const target = root.dropTarget();
    const itemId = root.dragItemId;
    root.dragItemId = "";
    root.dragChip = null;
    root.hoverZone = null;
    root.hoverMarker = -1;
    if (chip === null || chip.cancelled || target.zone === null || itemId === "") {
      return;
    }
    if (target.zone.isTray === true) {
      root.zoneDrop("", "", 0, itemId);
      return;
    }
    root.zoneDrop(target.zone.zone.edge, target.zone.zone.group, target.index, itemId);
  }

  // Top strip: three horizontal zones.
  RowLayout {
    width: parent.width
    spacing: 0

    Repeater {
      model: [
        { edge: "top", group: "leading", label: qsTr("Leading") },
        { edge: "top", group: "center", label: qsTr("Center") },
        { edge: "top", group: "trailing", label: qsTr("Trailing") }
      ]

      Item {
        id: zoneRoot

        required property var modelData

        property var zone: modelData
        readonly property bool hovered: root.hoverZone === zoneRoot
        readonly property int hoverIndex: hovered ? root.hoverMarker : -1
        readonly property bool vertical: zone.edge === "left" || zone.edge === "right"

        Component.onCompleted: root.registerZone(zoneRoot)
        Component.onDestruction: root.unregisterZone(zoneRoot)
        property bool dimmed: (root.edgeModes || {})[zone.edge] === "hidden"

        // Equal widths whatever the chips need; chips wrap inside the zone
        // and the strip grows in height instead of overflowing.
        objectName: "zone-" + zone.edge + "-" + zone.group
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 100
        Layout.minimumWidth: 0
        Layout.preferredHeight: Math.max(root.thickness(zone.edge), zoneContent.implicitHeight + 2)
        opacity: dimmed ? 0.45 : 1

        function chipRects(): var {
          const out = [];
          for (let i = 0; i < chipRow.children.length; i++) {
            const c = chipRow.children[i];
            if (c && c.itemId !== undefined) {
              const p = c.mapToItem(chipBox, 0, 0);
              out.push({ x: p.x, y: p.y, width: c.width, height: c.height });
            }
          }
          return out;
        }


        Item {
          id: chipBox

          anchors.fill: parent

          Rectangle {
            anchors.fill: parent
            color: root.barColor
          }

          Rectangle {
            anchors.fill: parent
            visible: parent.parent.hovered
            color: Theme.primary
            opacity: 0.12
          }

          Rectangle {
            width: 2
            anchors.top: parent.top
            anchors.topMargin: 4
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            visible: parent.parent.hovered && parent.parent.hoverIndex >= 0
            color: Theme.primary
            x: {
              const rects = parent.parent.chipRects();
              const i = parent.parent.hoverIndex;
              if (i < 0 || !parent.parent.hovered) {
                return -10;
              }
              if (i >= rects.length) {
                return rects.length === 0 ? 6 : rects[rects.length - 1].x + rects[rects.length - 1].width + 3;
              }
              return Math.max(4, rects[i].x - 3);
            }
          }

          Column {
            id: zoneContent

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            anchors.topMargin: 1
            spacing: 2

            // The zone name only shows while the zone is empty.
            Text {
              visible: chipRowItems.count === 0
              text: zone.label
              font.pixelSize: 11
              color: Theme.mutedForeground
              height: visible ? implicitHeight : 0
              verticalAlignment: Text.AlignVCenter
            }

            // Chips sit at the start, center or end of the zone, like the
            // real bar; the row only wraps when it no longer fits.
            Item {
              id: chipRowHost

              width: parent.width
              height: chipRow.height

              Flow {
                id: chipRow

                property real singleRowWidth: {
                  let total = 0;
                  for (let i = 0; i < chipRowItems.count; i++) {
                    const item = chipRowItems.itemAt(i);
                    total += (item ? item.implicitWidth : 0) + (i > 0 ? spacing : 0);
                  }
                  return total;
                }

                width: Math.min(chipRowHost.width, Math.max(1, singleRowWidth))
                anchors.left: zone.group === "leading" ? parent.left : undefined
                anchors.horizontalCenter: zone.group === "center" ? parent.horizontalCenter : undefined
                anchors.right: zone.group === "trailing" ? parent.right : undefined
                spacing: 4

                Repeater {
                  id: chipRowItems

                  model: root.zoneChips(zone.edge, zone.group)

                  BarBoardChip {
                    id: chip

                    required property string modelData

                    itemId: modelData
                    edge: zone.edge
                    group: zone.group
                    index: index
                    iconName: root.chipIcon(modelData)
                    label: BarLayout.itemLabel(modelData)
                    objectName: "chip-" + zone.edge + "-" + zone.group + "-" + modelData
                    onDragStarted: root.beginDrag(chip)
                    onDragMoved: (dx, dy) => root.moveDrag(dx, dy)
                    onDragEnded: root.endDrag()
                    onStepRequested: direction => root.chipStep(zone.edge, itemId, direction)
                    onDeleteRequested: root.chipDelete(itemId)
                    onActivateRequested: root.chipActivate(itemId)
                  }
                }
              }
            }
          }
        }
      }
    }
  }

  // Middle row: left strip, Hidden tray, right strip.
  RowLayout {
    width: parent.width
    spacing: 8

    ColumnLayout {
      objectName: "strip-left"
      Layout.fillWidth: false
      Layout.fillHeight: true
      Layout.preferredWidth: root.thickness("left")
      Layout.maximumWidth: root.thickness("left")
      spacing: 0

      Repeater {
        model: [
          { edge: "left", group: "leading" },
          { edge: "left", group: "center" },
          { edge: "left", group: "trailing" }
        ]

        Item {
          id: zoneRoot

          required property var modelData

          property var zone: modelData
          readonly property bool hovered: root.hoverZone === zoneRoot
          readonly property int hoverIndex: hovered ? root.hoverMarker : -1
          readonly property bool vertical: zone.edge === "left" || zone.edge === "right"

          Component.onCompleted: root.registerZone(zoneRoot)
          Component.onDestruction: root.unregisterZone(zoneRoot)
          property bool dimmed: (root.edgeModes || {})[zone.edge] === "hidden"

          Layout.alignment: Qt.AlignHCenter
          Layout.preferredWidth: root.thickness(zone.edge)
          Layout.fillHeight: true
          Layout.preferredHeight: 56
          opacity: dimmed ? 0.45 : 1

          function chipRects(): var {
            const out = [];
            for (let i = 0; i < chipColumn.children.length; i++) {
              const c = chipColumn.children[i];
              if (c && c.itemId !== undefined) {
                const p = c.mapToItem(sideBox, 0, 0);
                out.push({ x: p.x, y: p.y, width: c.width, height: c.height });
              }
            }
            return out;
          }


          Item {
            id: sideBox

            anchors.fill: parent

            Rectangle {
              anchors.fill: parent
              color: root.barColor
            }

            Rectangle {
              anchors.fill: parent
              visible: parent.parent.hovered
              color: Theme.primary
              opacity: 0.12
            }

            Rectangle {
              height: 2
              anchors.left: parent.left
              anchors.leftMargin: 4
              anchors.right: parent.right
              anchors.rightMargin: 4
              visible: parent.parent.hovered && parent.parent.hoverIndex >= 0
              color: Theme.primary
              y: {
                const rects = parent.parent.chipRects();
                const i = parent.parent.hoverIndex;
                if (i < 0 || !parent.parent.hovered) {
                  return -10;
                }
                if (i >= rects.length) {
                  return rects.length === 0 ? 6 : rects[rects.length - 1].y + rects[rects.length - 1].height + 3;
                }
                return Math.max(4, rects[i].y - 3);
              }
            }

            // Start, middle or end of the zone, like the real side bar.
            Column {
              id: chipColumn

              anchors.left: parent.left
              anchors.right: parent.right
              anchors.margins: 6
              anchors.top: zone.group === "leading" ? parent.top : undefined
              anchors.verticalCenter: zone.group === "center" ? parent.verticalCenter : undefined
              anchors.bottom: zone.group === "trailing" ? parent.bottom : undefined
              spacing: 4

              Repeater {
                model: root.zoneChips(zone.edge, zone.group)

                BarBoardChip {
                  id: sideChip

                  required property string modelData

                  anchors.horizontalCenter: parent.horizontalCenter
                  itemId: modelData
                  edge: zone.edge
                  group: zone.group
                  index: index
                  iconName: root.chipIcon(modelData)
                  label: BarLayout.itemLabel(modelData)
                  objectName: "chip-" + zone.edge + "-" + zone.group + "-" + modelData
                  onDragStarted: root.beginDrag(sideChip)
                  onDragMoved: (dx, dy) => root.moveDrag(dx, dy)
                  onDragEnded: root.endDrag()
                  onStepRequested: direction => root.chipStep(zone.edge, itemId, direction)
                  onDeleteRequested: root.chipDelete(itemId)
                  onActivateRequested: root.chipActivate(itemId)
                }
              }
            }
          }
        }
      }
    }

    Item {
      id: tray

      objectName: "tray"
      readonly property bool hovered: root.hoverZone === tray
      readonly property bool isTray: true
      readonly property bool vertical: false

      Component.onCompleted: root.registerZone(tray)
      Component.onDestruction: root.unregisterZone(tray)
      Layout.fillWidth: true
      Layout.minimumHeight: 184

      Item {
        anchors.fill: parent

        Rectangle {
          anchors.fill: parent
          radius: 8
          color: "transparent"
          border.width: 1
          border.color: Theme.border
        }

        Rectangle {
          anchors.fill: parent
          radius: 8
          visible: tray.hovered
          color: Theme.primary
          opacity: 0.12
        }

        Column {
          anchors.fill: parent
          anchors.margins: 6
          spacing: 4

          Text {
            text: qsTr("Hidden")
            font.pixelSize: 13
            font.weight: Font.DemiBold
            color: Theme.foreground
          }

          Text {
            width: parent.width
            text: qsTr("Drop an item here to hide it. Drag it back onto a bar to show it again.")
            font.pixelSize: 11
            wrapMode: Text.WordWrap
            color: Theme.mutedForeground
          }

          Flow {
            width: parent.width
            spacing: 4

            Repeater {
              model: root.trayChips()

              BarBoardChip {
                id: trayChip

                required property string modelData

                property var spot: root.findSpot(modelData)

                itemId: modelData
                edge: spot.edge
                group: spot.group
                index: index
                inTray: true
                iconName: root.chipIcon(modelData)
                label: BarLayout.itemLabel(modelData)
                objectName: "chip-tray-" + modelData
                onDragStarted: root.beginDrag(trayChip)
                onDragMoved: (dx, dy) => root.moveDrag(dx, dy)
                onDragEnded: root.endDrag()
                onStepRequested: direction => root.chipStep(spot.edge, itemId, direction)
                onDeleteRequested: root.chipDelete(itemId)
                onActivateRequested: root.chipActivate(itemId)
              }
            }
          }
        }
      }
    }

    ColumnLayout {
      objectName: "strip-right"
      Layout.fillWidth: false
      Layout.fillHeight: true
      Layout.preferredWidth: root.thickness("right")
      Layout.maximumWidth: root.thickness("right")
      spacing: 0

      Repeater {
        model: [
          { edge: "right", group: "leading" },
          { edge: "right", group: "center" },
          { edge: "right", group: "trailing" }
        ]

        Item {
          id: zoneRoot

          required property var modelData

          property var zone: modelData
          readonly property bool hovered: root.hoverZone === zoneRoot
          readonly property int hoverIndex: hovered ? root.hoverMarker : -1
          readonly property bool vertical: zone.edge === "left" || zone.edge === "right"

          Component.onCompleted: root.registerZone(zoneRoot)
          Component.onDestruction: root.unregisterZone(zoneRoot)
          property bool dimmed: (root.edgeModes || {})[zone.edge] === "hidden"

          Layout.alignment: Qt.AlignHCenter
          Layout.preferredWidth: root.thickness(zone.edge)
          Layout.fillHeight: true
          Layout.preferredHeight: 56
          opacity: dimmed ? 0.45 : 1

          function chipRects(): var {
            const out = [];
            for (let i = 0; i < rightColumn.children.length; i++) {
              const c = rightColumn.children[i];
              if (c && c.itemId !== undefined) {
                const p = c.mapToItem(rightBox, 0, 0);
                out.push({ x: p.x, y: p.y, width: c.width, height: c.height });
              }
            }
            return out;
          }


          Item {
            id: rightBox

            anchors.fill: parent

            Rectangle {
              anchors.fill: parent
              color: root.barColor
            }

            Rectangle {
              anchors.fill: parent
              visible: parent.parent.hovered
              color: Theme.primary
              opacity: 0.12
            }

            Rectangle {
              height: 2
              anchors.left: parent.left
              anchors.leftMargin: 4
              anchors.right: parent.right
              anchors.rightMargin: 4
              visible: parent.parent.hovered && parent.parent.hoverIndex >= 0
              color: Theme.primary
              y: {
                const rects = parent.parent.chipRects();
                const i = parent.parent.hoverIndex;
                if (i < 0 || !parent.parent.hovered) {
                  return -10;
                }
                if (i >= rects.length) {
                  return rects.length === 0 ? 6 : rects[rects.length - 1].y + rects[rects.length - 1].height + 3;
                }
                return Math.max(4, rects[i].y - 3);
              }
            }

            // Start, middle or end of the zone, like the real side bar.
            Column {
              id: rightColumn

              anchors.left: parent.left
              anchors.right: parent.right
              anchors.margins: 6
              anchors.top: zone.group === "leading" ? parent.top : undefined
              anchors.verticalCenter: zone.group === "center" ? parent.verticalCenter : undefined
              anchors.bottom: zone.group === "trailing" ? parent.bottom : undefined
              spacing: 4

              Repeater {
                model: root.zoneChips(zone.edge, zone.group)

                BarBoardChip {
                  id: rightChip

                  required property string modelData

                  anchors.horizontalCenter: parent.horizontalCenter
                  itemId: modelData
                  edge: zone.edge
                  group: zone.group
                  index: index
                  iconName: root.chipIcon(modelData)
                  label: BarLayout.itemLabel(modelData)
                  objectName: "chip-" + zone.edge + "-" + zone.group + "-" + modelData
                  onDragStarted: root.beginDrag(rightChip)
                  onDragMoved: (dx, dy) => root.moveDrag(dx, dy)
                  onDragEnded: root.endDrag()
                  onStepRequested: direction => root.chipStep(zone.edge, itemId, direction)
                  onDeleteRequested: root.chipDelete(itemId)
                  onActivateRequested: root.chipActivate(itemId)
                }
              }
            }
          }
        }
      }
    }
  }

  // Bottom strip: three labelled horizontal zones.
  // Bottom strip: three horizontal zones.
  RowLayout {
    width: parent.width
    spacing: 0

    Repeater {
      model: [
        { edge: "bottom", group: "leading", label: qsTr("Leading") },
        { edge: "bottom", group: "center", label: qsTr("Center") },
        { edge: "bottom", group: "trailing", label: qsTr("Trailing") }
      ]

      Item {
        id: zoneRoot

        required property var modelData

        property var zone: modelData
        readonly property bool hovered: root.hoverZone === zoneRoot
        readonly property int hoverIndex: hovered ? root.hoverMarker : -1
        readonly property bool vertical: zone.edge === "left" || zone.edge === "right"

        Component.onCompleted: root.registerZone(zoneRoot)
        Component.onDestruction: root.unregisterZone(zoneRoot)
        property bool dimmed: (root.edgeModes || {})[zone.edge] === "hidden"

        // Equal widths whatever the chips need; chips wrap inside the zone
        // and the strip grows in height instead of overflowing.
        objectName: "zone-" + zone.edge + "-" + zone.group
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 100
        Layout.minimumWidth: 0
        Layout.preferredHeight: Math.max(root.thickness(zone.edge), zoneContent.implicitHeight + 2)
        opacity: dimmed ? 0.45 : 1

        function chipRects(): var {
          const out = [];
          for (let i = 0; i < bottomRow.children.length; i++) {
            const c = bottomRow.children[i];
            if (c && c.itemId !== undefined) {
              const p = c.mapToItem(bottomBox, 0, 0);
              out.push({ x: p.x, y: p.y, width: c.width, height: c.height });
            }
          }
          return out;
        }


        Item {
          id: bottomBox

          anchors.fill: parent

          Rectangle {
            anchors.fill: parent
            color: root.barColor
          }

          Rectangle {
            anchors.fill: parent
            visible: parent.parent.hovered
            color: Theme.primary
            opacity: 0.12
          }

          Rectangle {
            width: 2
            anchors.top: parent.top
            anchors.topMargin: 4
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            visible: parent.parent.hovered && parent.parent.hoverIndex >= 0
            color: Theme.primary
            x: {
              const rects = parent.parent.chipRects();
              const i = parent.parent.hoverIndex;
              if (i < 0 || !parent.parent.hovered) {
                return -10;
              }
              if (i >= rects.length) {
                return rects.length === 0 ? 6 : rects[rects.length - 1].x + rects[rects.length - 1].width + 3;
              }
              return Math.max(4, rects[i].x - 3);
            }
          }

          Column {
            id: zoneContent

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            anchors.topMargin: 1
            spacing: 2

            // The zone name only shows while the zone is empty.
            Text {
              visible: bottomRowItems.count === 0
              text: zone.label
              font.pixelSize: 11
              color: Theme.mutedForeground
              height: visible ? implicitHeight : 0
              verticalAlignment: Text.AlignVCenter
            }

            // Chips sit at the start, center or end of the zone, like the
            // real bar; the row only wraps when it no longer fits.
            Item {
              id: bottomRowHost

              width: parent.width
              height: bottomRow.height

              Flow {
                id: bottomRow

                property real singleRowWidth: {
                  let total = 0;
                  for (let i = 0; i < bottomRowItems.count; i++) {
                    const item = bottomRowItems.itemAt(i);
                    total += (item ? item.implicitWidth : 0) + (i > 0 ? spacing : 0);
                  }
                  return total;
                }

                width: Math.min(bottomRowHost.width, Math.max(1, singleRowWidth))
                anchors.left: zone.group === "leading" ? parent.left : undefined
                anchors.horizontalCenter: zone.group === "center" ? parent.horizontalCenter : undefined
                anchors.right: zone.group === "trailing" ? parent.right : undefined
                spacing: 4

                Repeater {
                  id: bottomRowItems

                  model: root.zoneChips(zone.edge, zone.group)

                  BarBoardChip {
                    id: bottomChip

                    required property string modelData

                    itemId: modelData
                    edge: zone.edge
                    group: zone.group
                    index: index
                    iconName: root.chipIcon(modelData)
                    label: BarLayout.itemLabel(modelData)
                    objectName: "chip-" + zone.edge + "-" + zone.group + "-" + modelData
                    onDragStarted: root.beginDrag(bottomChip)
                    onDragMoved: (dx, dy) => root.moveDrag(dx, dy)
                    onDragEnded: root.endDrag()
                    onStepRequested: direction => root.chipStep(zone.edge, itemId, direction)
                    onDeleteRequested: root.chipDelete(itemId)
                    onActivateRequested: root.chipActivate(itemId)
                  }
                }
              }
            }
          }
        }
      }
    }
  }

  Row {
    spacing: 8

    Ui.Button {
      variant: "default"
      label: qsTr("Reset")
      accessibleName: qsTr("Reset item board")
      onClicked: root.resetBoard()
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      color: Theme.mutedForeground
      font.pixelSize: 11
      wrapMode: Text.WordWrap
      width: root.width - 120
      text: qsTr("Drag chips between bars and zones. Alt plus arrow keys moves the focused chip, Delete hides it, Enter restores a hidden chip.")
    }
  }

  // Floating ghost chip that follows the pointer while dragging.
  Item {
    id: ghost

    parent: root.frameItem
    visible: root.dragItemId !== ""
    width: ghostButton.implicitWidth
    height: ghostButton.implicitHeight
    x: root.ghostX
    y: root.ghostY

    Ui.Button {
      id: ghostButton

      enabled: false
      opacity: 0.85
      iconName: root.dragIcon
      label: root.dragLabel
    }
  }
}
