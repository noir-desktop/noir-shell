import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "lib/calendar.js" as CalendarLogic

// Bottom bar for one screen. It reserves its height through the layer-shell
// exclusive zone (F1). Every later row adds its item to one group and one
// child Region to the input mask.
PanelWindow {
  id: bar

  required property var modelData

  screen: modelData
  anchors {
    left: true
    right: true
    bottom: true
  }
  implicitHeight: Config.barHeight
  exclusiveZone: Config.barHeight
  color: "transparent"
  WlrLayershell.namespace: "noir-shell-bar"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
  // Every new interactive item adds one child Region.
  mask: Region {
    id: inputMask

    Region {
      item: launcherItem
    }
    Region {
      item: clockItem
    }
  }

  readonly property real glassAlpha: 0.5

  Component.onCompleted: {
    console.log("noir-shell: bar on " + modelData.name + " height=" + bar.implicitHeight + " zone=" + bar.exclusiveZone);
    console.log("noir-shell: bar surface blur=" + Config.barBlur + " alpha=" + (Config.barBlur ? glassAlpha : 1) + " namespace=noir-shell-bar");
    console.log("noir-shell: input regions " + inputMask.regions.length);
    console.log("noir-shell: clock " + clockItem.text);
  }

  Rectangle {
    id: strip

    anchors.fill: parent
    color: Config.barBlur ? Qt.alpha(Theme.background, glassAlpha) : Theme.background
  }

  Rectangle {
    id: topBorder

    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 1
    color: Theme.border
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  property bool launcherError: false

  Connections {
    target: Launcher
    function onFailed(program: string): void {
      bar.launcherError = true;
      errorClearTimer.restart();
    }
    function onSucceeded(): void {
      bar.launcherError = false;
    }
  }

  Timer {
    id: errorClearTimer

    interval: 2000
    repeat: false
    onTriggered: bar.launcherError = false
  }

  RowLayout {
    id: leftGroup

    anchors.left: parent.left
    anchors.leftMargin: 8
    anchors.verticalCenter: parent.verticalCenter
    height: parent.height
    spacing: 12

    BarItem {
      id: launcherItem

      Layout.preferredWidth: 28
      Layout.preferredHeight: 28
      Layout.alignment: Qt.AlignVCenter
      iconName: "layout-grid"
      accent: true
      error: bar.launcherError
      accessibleName: "Launcher"
      Accessible.description: bar.launcherError ? qsTr("The launcher could not start") : qsTr("Open the launcher")
      onClicked: Launcher.run()
    }
  }

  RowLayout {
    id: centerGroup

    anchors.centerIn: parent
    height: parent.height
    spacing: 12
  }

  RowLayout {
    id: rightGroup

    anchors.right: parent.right
    anchors.rightMargin: 8
    anchors.verticalCenter: parent.verticalCenter
    height: parent.height
    spacing: 12

    BarItem {
      id: clockItem

      Layout.fillHeight: true
      text: CalendarLogic.formatClock(clock.date, Qt.locale())
      active: calendar.open
      accessibleName: CalendarLogic.formatClock(clock.date, Qt.locale())
      Accessible.description: calendar.open
        ? qsTr("%1. Use Left and Right to change month, Home for this month, and Escape to close.").arg(calendar.monthLabel)
        : qsTr("Open the monthly calendar")
      onClicked: calendar.open = !calendar.open
    }
  }

  Calendar {
    id: calendar
    trigger: clockItem
    today: clock.date
  }
}
