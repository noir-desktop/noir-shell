import QtQuick
import QtQuick.Controls as Controls
import "ui" as Ui

// The collapsed Settings navigation: one narrow column of icons (expand,
// search, then every page, with a thin rule between groups). It only reports
// what was asked; SettingsNav owns the state.
Flickable {
  id: root

  property var entries: []
  property string currentId: ""
  property string sidebarEdge: "right"

  signal selectRequested(string id)
  signal expandRequested
  signal searchRequested

  function buttonAt(index: int): var {
    const entry = pages.itemAt(index);
    return entry ? entry.button : null;
  }

  function stepFrom(id: string, delta: int): void {
    for (let i = 0; i < root.entries.length; i++) {
      if (root.entries[i].id === id) {
        const target = root.buttonAt(Math.max(0, Math.min(root.entries.length - 1, i + delta)));
        if (target) {
          target.forceActiveFocus(Qt.TabFocusReason);
        }
        return;
      }
    }
  }

  clip: true
  contentWidth: width
  contentHeight: column.implicitHeight
  interactive: contentHeight > height
  boundsBehavior: Flickable.StopAtBounds

  Column {
    id: column

    width: root.width
    spacing: 4

    Ui.IconButton {
      objectName: "rail-toggle"
      x: (parent.width - width) / 2
      size: "md"
      iconName: "panel-left"
      accessibleName: qsTr("Expand settings sidebar")
      onClicked: root.expandRequested()

      Ui.Tooltip {
        text: qsTr("Expand sidebar")
        placement: "right"
      }
    }

    Ui.IconButton {
      objectName: "rail-search"
      x: (parent.width - width) / 2
      size: "md"
      iconName: "search"
      accessibleName: qsTr("Search settings")
      onClicked: root.searchRequested()

      Ui.Tooltip {
        text: qsTr("Search settings")
        placement: "right"
      }
    }

    Repeater {
      id: pages

      model: root.entries

      Column {
        id: entry

        required property var modelData

        property alias button: railButton

        width: column.width
        spacing: 4

        Rectangle {
          visible: entry.modelData.separator
          x: (parent.width - width) / 2
          width: 16
          height: entry.modelData.separator ? 1 : 0
          color: Theme.border
        }

        Controls.AbstractButton {
          id: railButton

          objectName: "rail-" + entry.modelData.id
          x: (parent.width - width) / 2
          width: 36
          height: 32
          checkable: true
          checked: entry.modelData.id === root.currentId
          focusPolicy: Qt.StrongFocus
          hoverEnabled: true
          Accessible.role: Accessible.PageTab
          Accessible.name: entry.modelData.label
          Accessible.checked: checked

          Ui.Tooltip {
            text: entry.modelData.label
            placement: "right"
          }

          onClicked: root.selectRequested(entry.modelData.id)

          HoverHandler {
            cursorShape: Qt.PointingHandCursor
          }

          Keys.onPressed: event => {
            if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
              event.accepted = true;
              root.stepFrom(entry.modelData.id, event.key === Qt.Key_Down ? 1 : -1);
            } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
              event.accepted = true;
              root.selectRequested(entry.modelData.id);
            }
          }

          background: Rectangle {
            radius: 16
            color: railButton.checked ? Qt.alpha(Theme.primary, 0.15) : (railButton.hovered ? Qt.alpha(Theme.foreground, 0.04) : "transparent")

            Rectangle {
              anchors.fill: parent
              color: "transparent"
              radius: 16
              border.width: 2
              border.color: Theme.primary
              visible: railButton.visualFocus
            }
          }

          contentItem: Item {
            Ui.Icon {
              anchors.centerIn: parent
              width: 16
              height: 16
              name: entry.modelData.id === "widget-sidebar"
                ? (root.sidebarEdge === "left" ? "panel-left" : "panel-right")
                : entry.modelData.icon
              tint: railButton.checked ? Theme.primary : Theme.foreground
            }
          }
        }
      }
    }
  }
}
