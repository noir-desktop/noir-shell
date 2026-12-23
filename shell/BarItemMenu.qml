pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import "lib/barlayout.js" as BarLayout
import "lib/plugins.js" as PluginsLogic
import "ui" as Ui

// Right-click context menu for one bar item: Hide removes it from the bar
// via bar.hidden_items; Settings opens the item's settings page in the
// bar's Settings panel.
Panel {
  id: root

  property string itemId: ""
  property int currentRow: 0

  signal hideRequested(string itemId)
  signal settingsRequested(string pageId, var returnFocusItem)

  readonly property bool hasSettings: PluginsLogic.isLocalId(root.itemId)
    ? (PluginHost.isConfigurable(root.itemId) || root.itemId === "local.noir-launcher")
    : true

  readonly property var rows: root.hasSettings
    ? [
        { id: "hide", label: qsTr("Hide"), icon: "eye-off" },
        { id: "settings", label: qsTr("Settings"), icon: "settings" }
      ]
    : [
        { id: "hide", label: qsTr("Hide"), icon: "eye-off" }
      ]

  panelId: "bar-item-menu"
  title: ""
  contentWidth: 168
  contentPadding: 6
  durationEntry: true
  entryMs: Motion.popoverEnterMs
  motionSurface: "popover"

  onOpenChanged: {
    if (open) {
      currentRow = 0;
      menuColumn.forceActiveFocus();
    }
  }

  function activate(actionId: string): void {
    const targetId = root.itemId;
    const focusItem = root.returnFocusTarget;
    root.open = false;
    if (actionId === "hide") {
      root.hideRequested(targetId);
    } else if (actionId === "settings") {
      root.settingsRequested(BarLayout.settingsPageForItem(targetId, SettingsPages.pages), focusItem);
    }
  }

  Column {
    id: menuColumn

    width: parent.width
    spacing: 2
    focus: true

    Keys.onPressed: event => {
      if (event.key === Qt.Key_Up) {
        root.currentRow = (root.currentRow + root.rows.length - 1) % root.rows.length;
        event.accepted = true;
      } else if (event.key === Qt.Key_Down) {
        root.currentRow = (root.currentRow + 1) % root.rows.length;
        event.accepted = true;
      } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
        root.activate(root.rows[root.currentRow].id);
        event.accepted = true;
      }
    }

    Repeater {
      model: root.rows

      Controls.AbstractButton {
        id: rowBtn

        required property var modelData
        required property int index

        width: menuColumn.width
        height: 32
        padding: 0
        focusPolicy: Qt.StrongFocus
        Accessible.role: Accessible.MenuItem
        Accessible.name: modelData.label

        onClicked: root.activate(modelData.id)
        Keys.onReturnPressed: clicked()
        Keys.onEnterPressed: clicked()

        HoverHandler {
          cursorShape: Qt.PointingHandCursor
          onHoveredChanged: {
            if (hovered) {
              root.currentRow = rowBtn.index;
            }
          }
        }

        contentItem: Item {
          Row {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Ui.Icon {
              anchors.verticalCenter: parent.verticalCenter
              width: 14
              height: 14
              name: rowBtn.modelData.icon
              tint: rowBtn.hovered || root.currentRow === rowBtn.index ? Theme.primary : Theme.mutedForeground
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: rowBtn.modelData.label
              textFormat: Text.PlainText
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 13
              font.weight: Font.Medium
            }
          }
        }

        background: Rectangle {
          radius: 8
          color: rowBtn.hovered || root.currentRow === rowBtn.index ? Qt.alpha(Theme.primary, 0.15) : "transparent"
          border.width: rowBtn.visualFocus ? 2 : 0
          border.color: Theme.primary
        }
      }
    }
  }
}
