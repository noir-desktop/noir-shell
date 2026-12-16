import QtQuick
import QtQuick.Layouts

// Proxies a bar item by its string ID into one of the bar's GridLayout groups.
LayoutItemProxy {
  id: root

  required property string itemId
  required property var barWindow

  readonly property Item itemTarget: barWindow ? barWindow.itemForId(itemId) : null
  readonly property bool vertical: barWindow ? barWindow.vertical : false
  readonly property int iconBtnWidth: barWindow ? barWindow.iconButtonWidth : 28
  readonly property int trailingItemWidth: vertical ? iconBtnWidth : 28

  target: itemTarget
  visible: target !== null && barWindow.itemVisible(itemId)
  Layout.alignment: Qt.AlignCenter

  Layout.fillHeight: (itemId === "clock" || itemId === "weather") && !vertical

  Layout.leftMargin: itemId === "workspaces"
    ? (vertical ? 0 : 5.5)
    : (itemId === "media" || itemId === "clock" ? (vertical ? 0 : 8) : 0)
  Layout.rightMargin: itemId === "clock" ? (vertical ? 0 : 8) : 0
  Layout.topMargin: itemId === "workspaces" && vertical ? 5.5 : 0

  Layout.preferredWidth: {
    if (!itemTarget) return 0;
    switch (itemId) {
    case "launcher": return Math.min(iconBtnWidth, 28);
    case "workspaces": return itemTarget.implicitWidth;
    case "media": return vertical ? iconBtnWidth : Math.min(itemTarget.implicitWidth, 240);
    case "settings":
    case "wallpaper": return vertical ? iconBtnWidth : 28;
    case "metrics":
    case "ai": return vertical ? iconBtnWidth : itemTarget.implicitWidth;
    case "weather": return vertical ? iconBtnWidth : itemTarget.implicitWidth;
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
    case "clock": return vertical ? 32 : itemTarget.implicitHeight;
    case "tray": return itemTarget.implicitHeight;
    default: return 28;
    }
  }
}
