import QtQuick
import Quickshell
import Quickshell.Wayland
import "lib/placement.js" as Placement
import "lib/tray.js" as TrayLogic
import "lib/blur.js" as BlurLogic
import "ui" as Ui

// Custom DBusMenu window for a tray icon: 232 px wide, plain-text rows,
// a back row for submenus, and a fade on open and close.
PopupWindow {
  id: root

  property string barEdge: "bottom"
  property Item trigger: null
  property var menuHandle: null
  property var returnFocus: null
  property var trail: []
  property int currentRow: 0
  property bool open: false

  signal menuOpened()

  readonly property var currentMenu: root.trail.length > 0
    ? root.trail[root.trail.length - 1].menu : root.menuHandle
  readonly property string parentLabel: root.trail.length > 0
    ? root.trail[root.trail.length - 1].label : ""
  readonly property bool inSubmenu: root.trail.length > 0
  readonly property string home: Quickshell.env("HOME") || ""
  readonly property string direction: Placement.panelEdge(root.barEdge)
  readonly property int openingEdge: {
    switch (root.direction) {
    case "bottom": return Edges.Bottom;
    case "left": return Edges.Left;
    case "right": return Edges.Right;
    default: return Edges.Top;
    }
  }
  readonly property int rowCount: (root.inSubmenu ? 1 : 0) + rowRepeater.count

  anchor.item: root.trigger
  anchor.edges: root.openingEdge
  anchor.gravity: root.openingEdge
  anchor.adjustment: PopupAdjustment.Slide
  implicitWidth: content.implicitWidth
  implicitHeight: content.implicitHeight
  color: "transparent"
  BackgroundEffect.blurRegion: BlurLogic.usesRegion(Config.barBlur, Config.barBlurBackend)
    ? trayMenuBlurRegion
    : null

  BlurRegion {
    id: trayMenuBlurRegion

    plate: content
    cornerRadius: content.radius
  }
  visible: false
  grabFocus: true

  QsMenuOpener {
    id: opener

    menu: root.currentMenu
  }

  function openFor(handle: var, triggerItem: Item, focusItem: Item): void {
    trail = [];
    menuHandle = handle;
    trigger = triggerItem;
    returnFocus = focusItem || null;
    currentRow = 0;
    open = true;
    visible = true;
    content.opacity = 0;
    if (Motion.speed("popover") === 0) {
      content.opacity = 1;
    } else {
      showAnim.restart();
    }
    keyRoot.forceActiveFocus(Qt.PopupFocusReason);
    root.menuOpened();
    console.log("noir-shell: tray menu open");
  }

  function closeNow(): void {
    if (!root.open && !root.visible) {
      return;
    }
    finishClose(false);
  }

  function closeMenu(refocus: bool): void {
    if (!root.open && !root.visible) {
      return;
    }
    if (Motion.speed("popover") === 0) {
      finishClose(refocus);
      return;
    }
    pendingRefocus = refocus;
    hideAnim.restart();
  }

  property bool pendingRefocus: false

  function finishClose(refocus: bool): void {
    hideAnim.stop();
    showAnim.stop();
    open = false;
    visible = false;
    trail = [];
    menuHandle = null;
    trigger = null;
    const focusTarget = root.returnFocus;
    returnFocus = null;
    if (refocus && focusTarget) {
      focusTarget.forceActiveFocus(Qt.PopupFocusReason);
    }
  }

  onVisibleChanged: {
    if (!visible && root.open) {
      finishClose(false);
    }
  }

  Ui.EaseNumber {
    id: showAnim

    target: content
    property: "opacity"
    to: 1
    kind: "enter"
    surface: "popover"
  }

  Ui.EaseNumber {
    id: hideAnim

    target: content
    property: "opacity"
    to: 0
    kind: "exit"
    surface: "popover"
    onStopped: {
      if (root.open) {
        root.finishClose(root.pendingRefocus);
      }
    }
  }

  function isFocusableAt(row: int): bool {
    if (row < 0 || row >= root.rowCount) {
      return false;
    }
    if (root.inSubmenu && row === 0) {
      return true;
    }
    const cell = rowRepeater.itemAt(row - (root.inSubmenu ? 1 : 0));
    return cell ? cell.isFocusable : false;
  }

  function firstFocusable(): int {
    for (let i = 0; i < root.rowCount; i++) {
      if (root.isFocusableAt(i)) {
        return i;
      }
    }
    return -1;
  }

  function lastFocusable(): int {
    for (let i = root.rowCount - 1; i >= 0; i--) {
      if (root.isFocusableAt(i)) {
        return i;
      }
    }
    return -1;
  }

  function activateRow(row: int): void {
    if (root.inSubmenu && row === 0) {
      goBack();
      return;
    }
    const cell = rowRepeater.itemAt(row - (root.inSubmenu ? 1 : 0));
    if (cell) {
      cell.activate();
    }
  }

  function activateEntry(entry: var): void {
    if (!entry || entry.isSeparator || entry.enabled === false) {
      return;
    }
    if (entry.hasChildren) {
      trail = trail.concat([{ menu: entry, label: TrayLogic.menuLabel(entry.text) }]);
      currentRow = 0;
      keyRoot.forceActiveFocus(Qt.PopupFocusReason);
      return;
    }
    entry.triggered();
    closeMenu(false);
  }

  function goBack(): void {
    if (!root.inSubmenu) {
      return;
    }
    trail = trail.slice(0, trail.length - 1);
    currentRow = 0;
    keyRoot.forceActiveFocus(Qt.PopupFocusReason);
  }

  Item {
    id: keyRoot

    focus: true
    Keys.onPressed: event => {
      if (event.key === Qt.Key_Escape) {
        root.closeMenu(true);
        event.accepted = true;
      } else if (event.key === Qt.Key_Up) {
        const prev = root.currentRow;
        let next = prev;
        for (let i = 0; i < root.rowCount; i++) {
          next = (next - 1 + root.rowCount) % root.rowCount;
          if (root.isFocusableAt(next)) {
            break;
          }
        }
        root.currentRow = next;
        event.accepted = true;
      } else if (event.key === Qt.Key_Down) {
        const prev = root.currentRow;
        let next = prev;
        for (let i = 0; i < root.rowCount; i++) {
          next = (next + 1) % root.rowCount;
          if (root.isFocusableAt(next)) {
            break;
          }
        }
        root.currentRow = next;
        event.accepted = true;
      } else if (event.key === Qt.Key_Home) {
        const first = root.firstFocusable();
        if (first >= 0) {
          root.currentRow = first;
        }
        event.accepted = true;
      } else if (event.key === Qt.Key_End) {
        const last = root.lastFocusable();
        if (last >= 0) {
          root.currentRow = last;
        }
        event.accepted = true;
      } else if (event.key === Qt.Key_Left) {
        if (root.inSubmenu) {
          root.goBack();
          event.accepted = true;
        }
      } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
        root.activateRow(root.currentRow);
        event.accepted = true;
      }
    }
  }

  Rectangle {
    id: content

    implicitWidth: 232
    implicitHeight: menuColumn.implicitHeight + 8
    radius: 12
    color: Qt.alpha(Theme.neutral, Config.barOpacity < 1 ? Config.barOpacity : (Config.barBlur ? 0.72 : 1))
    border.width: 1
    border.color: Theme.border

    Column {
      id: menuColumn

      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.margins: 4
      spacing: 2

      Item {
        visible: root.inSubmenu
        width: parent.width
        height: visible ? 32 : 0

        Rectangle {
          anchors.fill: parent
          radius: 6
          color: (backHover.hovered || root.currentRow === 0) ? Theme.elevated : "transparent"
        }

        Row {
          anchors.left: parent.left
          anchors.leftMargin: 8
          anchors.right: parent.right
          anchors.rightMargin: 8
          anchors.verticalCenter: parent.verticalCenter
          spacing: 8

          Ui.Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            name: "chevron-left"
            tint: Theme.foreground
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 24
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 13
            text: root.parentLabel
            elide: Text.ElideRight
            textFormat: Text.PlainText
          }
        }

        MouseArea {
          id: backHover

          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.goBack()
        }

        Accessible.role: Accessible.Button
        Accessible.name: root.parentLabel
      }

      Repeater {
        id: rowRepeater

        model: opener.children

        Item {
          id: row

          required property var modelData
          required property int index

          readonly property bool isSeparator: modelData.isSeparator === true
          readonly property bool isEnabled: modelData.enabled !== false && !isSeparator
          readonly property bool isFocusable: !isSeparator && modelData.enabled !== false
          readonly property string label: TrayLogic.menuLabel(modelData.text)
          readonly property string iconPath: TrayLogic.iconSource(modelData.icon, root.home)
          readonly property bool isChecked: modelData.checkState === Qt.Checked

          function activate(): void {
            root.activateEntry(modelData);
          }

          width: menuColumn.width
          height: isSeparator ? 9 : 32

          Rectangle {
            visible: !row.isSeparator
            anchors.fill: parent
            radius: 6
            color: ((rowHover.hovered && row.isFocusable) || root.currentRow === (root.inSubmenu ? row.index + 1 : row.index))
              ? Theme.elevated : "transparent"
          }

          Rectangle {
            visible: row.isSeparator
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 1
            color: Theme.border
          }

          Row {
            visible: !row.isSeparator
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Item {
              anchors.verticalCenter: parent.verticalCenter
              width: 16
              height: 16

              Ui.Icon {
                anchors.fill: parent
                visible: row.isChecked
                name: "check"
                tint: Theme.primary
              }
            }

            Image {
              visible: row.iconPath !== ""
              anchors.verticalCenter: parent.verticalCenter
              width: 16
              height: 16
              fillMode: Image.PreserveAspectFit
              source: row.iconPath
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width - 24 - (row.iconPath !== "" ? 24 : 0) - (modelData.hasChildren ? 24 : 0)
              color: row.isEnabled ? Theme.foreground : Theme.faintForeground
              font.family: "Inter"
              font.pixelSize: 13
              text: row.label
              elide: Text.ElideRight
              textFormat: Text.PlainText
            }

            Ui.Icon {
              visible: modelData.hasChildren === true
              anchors.verticalCenter: parent.verticalCenter
              width: 16
              height: 16
              name: "chevron-right"
              tint: Theme.foreground
            }
          }

          MouseArea {
            id: rowHover

            anchors.fill: parent
            enabled: row.isFocusable
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: row.activate()
          }

          Accessible.role: Accessible.Button
          Accessible.name: row.label
        }
      }
    }
  }
}
