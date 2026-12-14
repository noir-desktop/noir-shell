import QtQuick
import "ui" as Ui

// Overview popover on the shared panel frame: the tab row (hidden until a
// second tab registers) above the Overview body. It fades in and rises
// 8 px over the popover duration; the cards arrive with a 30 ms cascade.
// Later rows register their own tab and fill their Overview slot.
Panel {
  id: root

  required property date today

  property var tabDefs: [
    { id: "overview", label: qsTr("Overview"), icon: "layout-grid" },
    { id: "media", label: qsTr("Media"), icon: "music" },
    { id: "weather", label: qsTr("Weather"), icon: "cloud-sun" },
    { id: "settings", label: qsTr("Settings"), icon: "settings" }
  ]
  property var tabContents: [null, null, null, null]

  panelId: "overview"
  durationEntry: true
  entryMs: Motion.popoverEnterMs
  motionSurface: "popover"
  contentPadding: 0
  contentWidth: 720

  property int initialTabIndex: 0

  property alias monthLabel: overview.monthLabel
  property alias tabs: tabsRow

  function tabIndex(id: string): int {
    for (let i = 0; i < tabDefs.length; i++) {
      if (tabDefs[i].id === id) {
        return i;
      }
    }
    return 0;
  }

  function openTab(id: string): void {
    const idx = tabIndex(id);
    if (open) {
      if (tabsRow.currentIndex === idx) {
        open = false;
      } else {
        tabsRow.currentIndex = idx;
      }
      return;
    }
    initialTabIndex = idx;
    open = true;
  }

  function registerTab(tab: var): void {
    for (let i = 0; i < tabDefs.length; i++) {
      if (tabDefs[i].id === tab.id) {
        const nextContents = tabContents.slice();
        nextContents[i] = tab.content;
        tabContents = nextContents;
        return;
      }
    }
    tabDefs = tabDefs.concat([{ id: tab.id, label: tab.label, icon: tab.icon }]);
    tabContents = tabContents.concat([tab.content]);
  }

  function reset(): void {
    tabsRow.currentIndex = initialTabIndex;
    initialTabIndex = 0;
    overview.reset();
  }

  onOpenChanged: {
    Weather.setPanelOpen(open);
    if (open) {
      reset();
      if (tabsRow.currentIndex === 0) {
        overview.playCascade();
        Qt.callLater(overview.focusGrid);
      }
    }
  }

  Component.onCompleted: {
    overview.openWeather.connect(() => root.openTab("weather"));
    overview.openMedia.connect(() => root.openTab("media"));
    registerTab({id: "weather", label: qsTr("Weather"), icon: "cloud-sun", content: weatherTabComponent});
    registerTab({id: "media", label: qsTr("Media"), icon: "music", content: mediaTabComponent});
    registerTab({id: "settings", label: qsTr("Settings"), icon: "settings", content: settingsTabComponent});
  }

  Component {
    id: weatherTabComponent

    WeatherTab {
    }
  }

  Component {
    id: mediaTabComponent

    MediaTab {
    }
  }

  Component {
    id: settingsTabComponent

    SettingsHost {
    }
  }

  Column {
    width: 720
    spacing: 0

    PopoverTabs {
      id: tabsRow

      width: 720
      tabs: root.tabDefs
      currentIndex: 0
      onSelected: index => tabsRow.currentIndex = index
    }

    Item {
      width: 720
      height: bodyColumn.implicitHeight + 24

      Column {
        id: bodyColumn

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12

        Overview {
          id: overview

          width: 696
          today: root.today
          visible: tabsRow.currentIndex === 0
          height: visible ? implicitHeight : 0
        }

        Loader {
          width: 696
          height: active && item ? item.implicitHeight : (active ? overview.implicitHeight : 0)
          active: tabsRow.currentIndex > 0 && root.tabContents[tabsRow.currentIndex] !== null
          sourceComponent: active ? root.tabContents[tabsRow.currentIndex] : null
        }

        Rectangle {
          visible: tabsRow.currentIndex > 0 && root.tabContents[tabsRow.currentIndex] === null
          width: 696
          height: overview.implicitHeight
          radius: 12
          color: Theme.elevated
          border.width: 1
          border.color: Theme.border

          Column {
            anchors.centerIn: parent
            spacing: 10

            Ui.Icon {
              anchors.horizontalCenter: parent.horizontalCenter
              width: 28
              height: 28
              name: root.tabDefs[tabsRow.currentIndex].icon
              tint: Theme.mutedForeground
            }

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              color: Theme.mutedForeground
              font.family: "Inter"
              font.pixelSize: 13
              text: root.tabDefs[tabsRow.currentIndex].label
            }
          }
        }
      }
    }
  }
}
