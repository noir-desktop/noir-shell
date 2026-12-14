import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "lib/tray.js" as TrayLogic

// Pinned tray icons and the chevron for the hidden-icons popover.
// Lives in a Loader with active: Config.barTray, so nothing here exists
// when the tray is off.
Item {
  id: root

  property bool vertical: false
  property bool panelOpen: false

  readonly property Item chevron: root.vertical ? columnChevron : rowChevron
  signal chevronClicked()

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

  Row {
    id: row

    visible: !root.vertical
    anchors.centerIn: parent
    spacing: 4

    Repeater {
      model: root.split.bar

      TrayIcon {
        required property var modelData

        iconSource: modelData.icon || ""
        attention: modelData.status === "attention"
        accessibleName: TrayLogic.tooltipText(modelData)
        Accessible.description: TrayLogic.tooltipText(modelData)
        onClicked: {
          if (!modelData.onlyMenu) {
            modelData.ref.activate();
            console.log("noir-shell: tray activate");
          }
        }
        onSecondaryClicked: {
          modelData.ref.secondaryActivate();
          console.log("noir-shell: tray secondary");
        }
      }
    }

    TrayIcon {
      id: rowChevron

      visible: root.hasHidden || root.panelOpen
      iconSource: ""
      fallbackIcon: root.panelOpen ? "chevron-up" : "chevron-down"
      attention: root.split.attention
      open: root.panelOpen
      accessibleName: "Hidden tray icons"
      Accessible.description: qsTr("Show hidden tray icons")
      onClicked: root.chevronClicked()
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
        required property var modelData

        iconSource: modelData.icon || ""
        attention: modelData.status === "attention"
        accessibleName: TrayLogic.tooltipText(modelData)
        Accessible.description: TrayLogic.tooltipText(modelData)
        onClicked: {
          if (!modelData.onlyMenu) {
            modelData.ref.activate();
            console.log("noir-shell: tray activate");
          }
        }
        onSecondaryClicked: {
          modelData.ref.secondaryActivate();
          console.log("noir-shell: tray secondary");
        }
      }
    }

    TrayIcon {
      id: columnChevron

      visible: root.hasHidden || root.panelOpen
      iconSource: ""
      fallbackIcon: root.panelOpen ? "chevron-up" : "chevron-down"
      attention: root.split.attention
      open: root.panelOpen
      accessibleName: "Hidden tray icons"
      Accessible.description: qsTr("Show hidden tray icons")
      onClicked: root.chevronClicked()
    }
  }
}
