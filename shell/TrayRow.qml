import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "lib/placement.js" as Placement
import "lib/tray.js" as TrayLogic
import "ui" as Ui

// Pinned tray icons and the chevron for the hidden-icons popover.
// Lives in a Loader with active: Config.barTray, so nothing here exists
// when the tray is off.
Item {
  id: root

  property bool vertical: false
  property string barEdge: "bottom"
  property bool suppressTooltips: false
  property bool panelOpen: false
  property var menu: null

  onSuppressTooltipsChanged: {
    if (suppressTooltips) {
      trayTip.hideNow();
    }
  }

  readonly property Item chevron: root.vertical ? columnChevron : rowChevron
  signal chevronClicked()

  function openIconMenu(index: int, icon: Item): void {
    const entry = root.split.bar[index];
    if (!entry || entry.hasMenu !== true || !root.menu) {
      return;
    }
    root.menu.openFor(entry.ref.menu, icon, icon);
  }

  readonly property string home: Quickshell.env("HOME") || ""
  readonly property var liveItems: SystemTray.items ? SystemTray.items.values : []
  readonly property var plainItems: root.liveItems.map(item => ({
      ref: item,
      id: item.id,
      title: item.title,
      tooltipTitle: item.tooltipTitle,
      status: item.status === Status.NeedsAttention ? "attention"
        : (item.status === Status.Active ? "active" : "passive"),
      icon: TrayLogic.iconSource(item.icon, root.home),
      hasMenu: item.hasMenu,
      onlyMenu: item.onlyMenu
    }))
  readonly property var split: TrayLogic.partition(root.plainItems,
    { pinned: Config.barTrayPinned, hideRest: Config.barTrayHideRest })
  readonly property bool hasHidden: root.split.hidden.length > 0

  implicitWidth: root.vertical ? 28 : row.implicitWidth
  implicitHeight: root.vertical ? column.implicitHeight : 28

  function logNow(): void {
    const line = TrayLogic.logSummary(root.plainItems.length, root.split);
    if (line !== "") {
      console.log(line);
    }
  }

  Connections {
    target: SystemTray.items
    function onValuesChanged() {
      if (root.liveItems.length > 0) {
        root.logNow();
      }
    }
  }

  Timer {
    id: emptyTimer

    interval: 3000
    running: true
    repeat: false
    onTriggered: root.logNow()
  }

  Ui.Tooltip {
    id: trayTip

    manual: true
    delay: 500
    placement: Placement.panelEdge(root.barEdge)
    text: trayTip.currentKey
  }

  Row {
    id: row

    visible: !root.vertical
    anchors.centerIn: parent
    spacing: 4

    Repeater {
      model: root.split.bar

      TrayIcon {
        id: barIcon

        required property var modelData
        required property int index

        iconSource: modelData.icon || ""
        attention: modelData.status === "attention"
        accessibleName: TrayLogic.tooltipText(modelData)
        Accessible.description: TrayLogic.tooltipText(modelData)
        onClicked: {
          trayTip.hideNow();
          if (modelData.onlyMenu) {
            root.openIconMenu(index, barIcon);
          } else {
            modelData.ref.activate();
            console.log("noir-shell: tray activate");
          }
        }
        onSecondaryClicked: {
          trayTip.hideNow();
          modelData.ref.secondaryActivate();
          console.log("noir-shell: tray secondary");
        }
        onMenuRequested: {
          trayTip.hideNow();
          root.openIconMenu(index, barIcon);
        }
        onMenuKeyPressed: {
          trayTip.hideNow();
          root.openIconMenu(index, barIcon);
        }
        onHoveredChanged: {
          if (hovered && !root.suppressTooltips) {
            trayTip.requestShow(barIcon, TrayLogic.tooltipText(modelData));
          } else {
            trayTip.hideNow();
          }
        }
        onVisualFocusChanged: {
          if (visualFocus && !root.suppressTooltips) {
            trayTip.showNow(barIcon, TrayLogic.tooltipText(modelData));
          } else {
            trayTip.hideNow();
          }
        }
      }
    }

    TrayIcon {
      id: rowChevron

      visible: root.hasHidden || root.panelOpen
      iconSource: ""
      fallbackIcon: TrayLogic.chevronIcon(root.barEdge, root.panelOpen)
      attention: root.split.attention
      open: root.panelOpen
      accessibleName: "Hidden tray icons"
      Accessible.description: qsTr("Show hidden tray icons")
      onClicked: {
        trayTip.hideNow();
        root.chevronClicked();
      }
      onHoveredChanged: {
        if (hovered && !root.suppressTooltips) {
          trayTip.requestShow(rowChevron, root.panelOpen ? qsTr("Hide tray icons") : qsTr("Hidden tray icons"));
        } else {
          trayTip.hideNow();
        }
      }
      onVisualFocusChanged: {
        if (visualFocus && !root.suppressTooltips) {
          trayTip.showNow(rowChevron, root.panelOpen ? qsTr("Hide tray icons") : qsTr("Hidden tray icons"));
        } else {
          trayTip.hideNow();
        }
      }
    }
  }

  Column {
    id: column

    visible: root.vertical
    anchors.centerIn: parent
    spacing: 4

    Repeater {
      model: root.split.bar

      TrayIcon {
        id: columnIcon

        required property var modelData
        required property int index

        iconSource: modelData.icon || ""
        attention: modelData.status === "attention"
        accessibleName: TrayLogic.tooltipText(modelData)
        Accessible.description: TrayLogic.tooltipText(modelData)
        onClicked: {
          trayTip.hideNow();
          if (modelData.onlyMenu) {
            root.openIconMenu(index, columnIcon);
          } else {
            modelData.ref.activate();
            console.log("noir-shell: tray activate");
          }
        }
        onSecondaryClicked: {
          trayTip.hideNow();
          modelData.ref.secondaryActivate();
          console.log("noir-shell: tray secondary");
        }
        onMenuRequested: {
          trayTip.hideNow();
          root.openIconMenu(index, columnIcon);
        }
        onMenuKeyPressed: {
          trayTip.hideNow();
          root.openIconMenu(index, columnIcon);
        }
        onHoveredChanged: {
          if (hovered && !root.suppressTooltips) {
            trayTip.requestShow(columnIcon, TrayLogic.tooltipText(modelData));
          } else {
            trayTip.hideNow();
          }
        }
        onVisualFocusChanged: {
          if (visualFocus && !root.suppressTooltips) {
            trayTip.showNow(columnIcon, TrayLogic.tooltipText(modelData));
          } else {
            trayTip.hideNow();
          }
        }
      }
    }

    TrayIcon {
      id: columnChevron

      visible: root.hasHidden || root.panelOpen
      iconSource: ""
      fallbackIcon: TrayLogic.chevronIcon(root.barEdge, root.panelOpen)
      attention: root.split.attention
      open: root.panelOpen
      accessibleName: "Hidden tray icons"
      Accessible.description: qsTr("Show hidden tray icons")
      onClicked: {
        trayTip.hideNow();
        root.chevronClicked();
      }
      onHoveredChanged: {
        if (hovered && !root.suppressTooltips) {
          trayTip.requestShow(columnChevron, root.panelOpen ? qsTr("Hide tray icons") : qsTr("Hidden tray icons"));
        } else {
          trayTip.hideNow();
        }
      }
      onVisualFocusChanged: {
        if (visualFocus && !root.suppressTooltips) {
          trayTip.showNow(columnChevron, root.panelOpen ? qsTr("Hide tray icons") : qsTr("Hidden tray icons"));
        } else {
          trayTip.hideNow();
        }
      }
    }
  }
}
