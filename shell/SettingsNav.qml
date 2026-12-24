import QtQuick
import QtQuick.Controls as Controls
import "lib/settings.js" as SettingsLogic
import "ui" as Ui

// Grouped Settings navigation card: profile pill, search field, page
// groups in registry order and the bottom pages pinned at the bottom.
// The window and the panel share this component through SettingsContent.
Item {
  id: nav

  property string currentId: ""
  property alias searchText: searchField.text
  readonly property bool collapsed: SettingsPages.navCollapsed
  readonly property int railWidth: 56
  // 0 on the rail, 1 on the full list; in between while the width springs.
  readonly property real expandProgress: SettingsLogic.navProgress(nav.width, nav.railWidth, 248)
  readonly property var railPages: SettingsLogic.railEntries(nav.visibleGroups, nav.visibleBottom)

  function expand(): void {
    SettingsPages.navCollapsed = false;
  }

  signal selectRequested(string id)

  function focusSearch(): void {
    searchField.forceActiveFocus(Qt.OtherFocusReason);
  }

  // Flat id list of the visible nav entries, for keyboard movement.
  readonly property var visibleIds: {
    const out = [];
    for (const group of nav.visibleGroups) {
      for (const page of group.pages) {
        out.push(page.id);
      }
    }
    for (const page of nav.visibleBottom) {
      out.push(page.id);
    }
    return out;
  }

  readonly property var visibleGroups: SettingsLogic.navGroups(
    SettingsLogic.filterPages(SettingsPages.pages, nav.searchText))

  readonly property var visibleBottom: SettingsLogic.bottomPages(
    SettingsLogic.filterPages(SettingsPages.pages, nav.searchText))

  function groupRepeaterAt(groupIndex: int): var {
    return groupRepeater.itemAt(groupIndex);
  }

  function focusItem(index: int): void {
    if (index < 0 || index >= nav.visibleIds.length) {
      return;
    }
    if (nav.collapsed) {
      const railButton = rail.buttonAt(index);
      if (railButton) {
        railButton.forceActiveFocus(Qt.TabFocusReason);
      }
      return;
    }
    let seen = 0;
    for (let g = 0; g < groupRepeater.count; g++) {
      const column = groupRepeater.itemAt(g);
      if (!column || !column.entryRepeater) {
        continue;
      }
      const entries = column.entryRepeater;
      for (let i = 0; i < entries.count; i++) {
        if (seen === index) {
          const button = entries.itemAt(i);
          if (button) {
            button.forceActiveFocus(Qt.TabFocusReason);
          }
          return;
        }
        seen++;
      }
    }
    for (let b = 0; b < bottomRepeater.count; b++) {
      if (seen === index) {
        const button = bottomRepeater.itemAt(b);
        if (button) {
          button.forceActiveFocus(Qt.TabFocusReason);
        }
        return;
      }
      seen++;
    }
  }

  function stepFrom(id: string, delta: int): void {
    const flat = nav.visibleIds.indexOf(id);
    nav.focusItem(SettingsLogic.nextIndex(flat, delta, nav.visibleIds.length));
  }

  implicitWidth: 248
  implicitHeight: Math.max(360, topStack.implicitHeight + 24)

  Rectangle {
    id: navCard

    anchors.fill: parent
    color: Theme.surface
    radius: 16
    Accessible.role: Accessible.PageTabList
    Accessible.name: qsTr("Settings pages")

    Flickable {
      id: topFlick

      visible: nav.expandProgress > 0.02
      opacity: nav.expandProgress
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.margins: 12
      clip: true
      contentWidth: width
      contentHeight: topStack.implicitHeight
      interactive: contentHeight > height
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: topStack

        width: topFlick.width
        spacing: 8

      Row {
        width: parent.width
        height: 44
        spacing: 8

        ProfileCard {
          compact: true
          width: parent.width - navToggle.width - parent.spacing
          height: 44
          onActivated: nav.selectRequested("personalization")
        }

        Ui.IconButton {
          id: navToggle

          objectName: "nav-toggle"
          anchors.verticalCenter: parent.verticalCenter
          size: "md"
          iconName: "panel-left"
          accessibleName: qsTr("Collapse settings sidebar")
          onClicked: SettingsPages.navCollapsed = true

          Ui.Tooltip {
            text: qsTr("Collapse sidebar")
            placement: "bottom"
          }
        }
      }

      Ui.TextField {
        id: searchField

        width: parent.width
        variant: "embedded"
        iconName: "search"
        placeholderText: qsTr("Search settings")
        selectByMouse: true
      }

      Repeater {
        id: groupRepeater

        model: nav.visibleGroups

        Column {
          required property var modelData

          property alias entryRepeater: entryRepeater

          width: topStack.width
          spacing: 2
          visible: modelData.pages.length > 0

          Text {
            visible: modelData.group !== "home"
            width: parent.width
            leftPadding: 12
            color: Theme.faintForeground
            font.family: "Inter"
            font.pixelSize: 11
            font.weight: Font.DemiBold
            text: modelData.label
          }

          Repeater {
            id: entryRepeater

            model: parent.modelData.pages

            Controls.AbstractButton {
              id: entryButton

              required property var modelData
              required property int index

              width: topStack.width
              height: 32
              checkable: true
              checked: modelData.id === nav.currentId
              focusPolicy: Qt.StrongFocus
              Accessible.role: Accessible.PageTab
              Accessible.name: modelData.label
              Accessible.checked: checked

              onClicked: nav.selectRequested(modelData.id)

              HoverHandler {
                cursorShape: Qt.PointingHandCursor
              }

              Keys.onPressed: event => {
                if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
                  event.accepted = true;
                  nav.stepFrom(modelData.id, event.key === Qt.Key_Down ? 1 : -1);
                } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
                  event.accepted = true;
                  nav.selectRequested(modelData.id);
                } else if (event.key === Qt.Key_Slash && !searchField.activeFocus) {
                  event.accepted = true;
                  nav.focusSearch();
                }
              }

              background: Rectangle {
                radius: 16
                color: entryButton.checked ? Qt.alpha(Theme.primary, 0.15) : (entryButton.hovered ? Qt.alpha(Theme.foreground, 0.04) : "transparent")

                Behavior on color {
                  Ui.EaseColor {
                    kind: "hover"
                    surface: "popover"
                  }
                }

                Rectangle {
                  anchors.fill: parent
                  color: "transparent"
                  radius: 16
                  border.width: 2
                  border.color: Theme.primary
                  visible: entryButton.visualFocus
                }
              }

              contentItem: Item {
                width: parent.width
                height: parent.height

                Row {
                  anchors.left: parent.left
                  anchors.leftMargin: 12
                  anchors.right: countBadge.visible ? countBadge.left : parent.right
                  anchors.rightMargin: countBadge.visible ? 8 : 12
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: 10

                  Ui.Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16
                    name: modelData.id === "widget-sidebar" ? (Config.widgetSidebarEdge === "left" ? "panel-left" : "panel-right") : modelData.icon
                    tint: entryButton.checked ? Theme.primary : Theme.foreground
                  }

                  Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 26
                    color: entryButton.checked ? Theme.primary : Theme.foreground
                    font.family: "Inter"
                    font.pixelSize: 13
                    font.weight: entryButton.checked ? Font.DemiBold : Font.Normal
                    text: modelData.label
                    elide: Text.ElideRight
                  }
                }

                Text {
                  id: countBadge

                  visible: modelData.id === "plugins"
                  anchors.right: parent.right
                  anchors.rightMargin: 12
                  anchors.verticalCenter: parent.verticalCenter
                  color: entryButton.checked ? Theme.primary : Theme.faintForeground
                  font.family: "JetBrains Mono"
                  font.pixelSize: 11
                  text: PluginHost.localPlugins.length
                }
              }
            }
          }
        }
      }
      Repeater {
        id: bottomRepeater

        model: nav.visibleBottom

        Controls.AbstractButton {
          id: bottomButton

          required property var modelData

          width: topStack.width
          height: 32
          checkable: true
          checked: modelData.id === nav.currentId
          focusPolicy: Qt.StrongFocus
          Accessible.role: Accessible.PageTab
          Accessible.name: modelData.label
          Accessible.checked: checked

          onClicked: nav.selectRequested(modelData.id)

          HoverHandler {
            cursorShape: Qt.PointingHandCursor
          }

          Keys.onPressed: event => {
            if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
              event.accepted = true;
              nav.stepFrom(modelData.id, event.key === Qt.Key_Down ? 1 : -1);
            } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
              event.accepted = true;
              nav.selectRequested(modelData.id);
            }
          }

          background: Rectangle {
            radius: 16
            color: bottomButton.checked ? Qt.alpha(Theme.primary, 0.15) : (bottomButton.hovered ? Qt.alpha(Theme.foreground, 0.04) : "transparent")
          }

          contentItem: Row {
            spacing: 10
            leftPadding: 12

            Ui.Icon {
              anchors.verticalCenter: parent.verticalCenter
              width: 16
              height: 16
              name: modelData.icon
              tint: bottomButton.checked ? Theme.primary : Theme.foreground
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              color: bottomButton.checked ? Theme.primary : Theme.foreground
              font.family: "Inter"
              font.pixelSize: 13
              font.weight: bottomButton.checked ? Font.DemiBold : Font.Normal
              text: modelData.label
              elide: Text.ElideRight
            }
          }
        }
      }
    }
    }

    SettingsNavRail {
      id: rail

      objectName: "nav-rail"
      visible: nav.expandProgress < 0.98
      opacity: 1 - nav.expandProgress
      anchors.fill: parent
      anchors.margins: 8
      entries: nav.railPages
      currentId: nav.currentId
      sidebarEdge: Config.widgetSidebarEdge
      onSelectRequested: id => nav.selectRequested(id)
      onExpandRequested: nav.expand()
      onSearchRequested: {
        nav.expand();
        Qt.callLater(nav.focusSearch);
      }
    }
  }
}
