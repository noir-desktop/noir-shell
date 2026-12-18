import QtQuick
import QtQuick.Layouts

// Hosts a bar item by its string ID inside one of the bar's GridLayout groups.
Item {
  id: root

  required property string modelData
  required property string itemId
  required property QtObject barWindow

  readonly property Item itemTarget: barWindow ? barWindow.itemForId(itemId) : null
  property bool itemShown: false
  readonly property bool vertical: barWindow ? barWindow.vertical : false
  readonly property int iconBtnWidth: barWindow ? barWindow.iconButtonWidth : 28
  // Shared narrow cell: 28, shrinking with the bar below that, in both
  // orientations. Horizontal end margins derive from the same 28, so the
  // corner items stay on one line at any bar height.
  readonly property int narrowCell: Math.min(28, iconBtnWidth)
  readonly property int trailingItemWidth: narrowCell

  function syncVisible(): void {
    itemShown = itemTarget !== null && barWindow !== null && barWindow.itemVisible(itemId);
  }

  function attachTarget(): void {
    if (itemTarget) {
      itemTarget.parent = root;
      itemTarget.anchors.fill = root;
    }
    syncVisible();
  }

  onItemTargetChanged: attachTarget()
  Component.onCompleted: attachTarget()

  Connections {
    target: root.barWindow
    function onItemVisibilityMapChanged(): void {
      root.syncVisible();
    }
  }
  Component.onDestruction: {
    if (itemTarget && itemTarget.parent === root && barWindow && barWindow.itemPool) {
      itemTarget.anchors.fill = undefined;
      itemTarget.parent = barWindow.itemPool;
    }
  }

  visible: itemShown
  Layout.alignment: Qt.AlignCenter

  Layout.leftMargin: itemId === "workspaces"
    ? (vertical ? 0 : 5.5)
    : (itemId === "media" || itemId === "clock" ? (vertical ? 0 : 8) : 0)
  Layout.rightMargin: itemId === "clock" ? (vertical ? 0 : 8) : 0
  Layout.topMargin: itemId === "workspaces" && vertical ? 5.5 : 0

  Layout.preferredWidth: {
    if (!itemTarget) return 0;
    switch (itemId) {
    case "launcher": return narrowCell;
    case "workspaces": return itemTarget.implicitWidth;
    case "media": return vertical ? iconBtnWidth : Math.min(itemTarget.implicitWidth, 240);
    case "settings":
    case "wallpaper": return narrowCell;
    case "metrics":
    case "ai":
    case "battery": return vertical ? iconBtnWidth : itemTarget.implicitWidth;
    case "weather": return vertical ? iconBtnWidth : itemTarget.implicitWidth;
    case "plugins": return vertical ? iconBtnWidth : itemTarget.implicitWidth;
    case "clock": return vertical ? iconBtnWidth : itemTarget.implicitWidth;
    case "tray": return itemTarget.implicitWidth;
    case "updates": return Math.max(trailingItemWidth, itemTarget.implicitWidth);
    default: return trailingItemWidth;
    }
  }

  Layout.preferredHeight: {
    if (!itemTarget) return 0;
    switch (itemId) {
    case "workspaces": return itemTarget.implicitHeight;
    case "metrics":
    case "ai": return vertical ? 28 : itemTarget.implicitHeight;
    case "weather": return vertical ? 36 : 28;
    case "plugins": return vertical ? itemTarget.implicitHeight : 28;
    case "clock": return vertical ? 32 : itemTarget.implicitHeight;
    case "tray": return itemTarget.implicitHeight;
    default: return 28;
    }
  }
}
