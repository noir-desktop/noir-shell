import QtQuick
import QtQuick.Controls as Controls
import "lib/settings.js" as SettingsLogic
import "ui" as Ui

// Settings panel host: a 196 px navigation card on the left and the page area
// on the right. Selects the first top page on open, or the page asked for
// with SettingsPages.select. The page fades in over the popover speed.
Item {
  id: host

  property string currentId: ""
  readonly property var ordered: SettingsLogic.orderedPages(SettingsPages.pages)
  readonly property var topPages: ordered.filter(page => page.placement === "top")
  readonly property var bottomPages: ordered.filter(page => page.placement === "bottom")

  implicitWidth: 696
  implicitHeight: Math.max(navCard.implicitHeight, pageArea.implicitHeight)

  function currentEntry(): var {
    for (let i = 0; i < ordered.length; i++) {
      if (ordered[i] && ordered[i].id === host.currentId) {
        return ordered[i];
      }
    }
    return null;
  }

  function selectInitial(): void {
    host.currentId = SettingsLogic.startPageId(SettingsPages.pages, SettingsPages.requestedId);
    SettingsPages.requestedId = "";
  }

  function focusItem(index: int): void {
    if (index < 0 || index >= ordered.length) {
      return;
    }
    const target = index < topPages.length ? topRepeater.itemAt(index) : bottomRepeater.itemAt(index - topPages.length);
    if (target) {
      target.forceActiveFocus(Qt.TabFocusReason);
    }
  }

  Component.onCompleted: selectInitial()

  Connections {
    target: SettingsPages

    function onPagesChanged(): void {
      let kept = false;
      for (let i = 0; i < SettingsPages.pages.length; i++) {
        if (SettingsPages.pages[i] && SettingsPages.pages[i].id === host.currentId) {
          kept = true;
        }
      }
      if (!kept) {
        host.selectInitial();
      }
    }

    function onRequestedIdChanged(): void {
      if (SettingsPages.requestedId !== "") {
        host.currentId = SettingsPages.requestedId;
        SettingsPages.requestedId = "";
      }
    }
  }

  onCurrentIdChanged: pageFade.restart()

  Rectangle {
    id: navCard

    width: 196
    height: host.height
    color: Theme.elevated
    radius: 12
    Accessible.role: Accessible.PageTabList
    Accessible.name: qsTr("Settings pages")

    implicitHeight: Math.max(topColumn.implicitHeight + bottomColumn.implicitHeight + 16 + 48, 360)

    ProfileCard {
      compact: true
      x: 8
      y: 8
      width: navCard.width - 16
      height: 40
    }

    Column {
      id: topColumn

      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.topMargin: 56
      anchors.leftMargin: 8
      anchors.rightMargin: 8
      spacing: 2

      Repeater {
        id: topRepeater

        model: host.topPages

        Controls.AbstractButton {
          id: topButton

          width: 180
          height: 30
          checkable: true
          checked: modelData.id === host.currentId
          focusPolicy: Qt.StrongFocus
          Accessible.role: Accessible.PageTab
          Accessible.name: modelData.label
          Accessible.checked: checked

          onClicked: {
            host.currentId = modelData.id;
            checked = Qt.binding(() => modelData.id === host.currentId);
          }

          HoverHandler {
            cursorShape: Qt.PointingHandCursor
          }

          Keys.onPressed: event => {
            if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
              event.accepted = true;
              host.focusItem(SettingsLogic.nextIndex(index, event.key === Qt.Key_Down ? 1 : -1, host.ordered.length));
            } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
              event.accepted = true;
              host.currentId = modelData.id;
            }
          }

          background: Rectangle {
            radius: 15
            color: topButton.checked ? Qt.alpha(Theme.primary, 0.15) : (topButton.hovered ? Qt.alpha(Theme.foreground, 0.04) : "transparent")

            Behavior on color {
              enabled: Motion.speed("popover") !== 0
              ColorAnimation {
                duration: Motion.duration(Motion.fadeMs, "popover")
              }
            }

            Rectangle {
              anchors.fill: parent
              color: "transparent"
              radius: 15
              border.width: 2
              border.color: Theme.primary
              visible: topButton.visualFocus
            }
          }

          contentItem: Row {
            spacing: 8
            leftPadding: 12

            Ui.Icon {
              anchors.verticalCenter: parent.verticalCenter
              width: 16
              height: 16
              name: modelData.icon
              tint: topButton.checked ? Theme.primary : Theme.foreground
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              color: topButton.checked ? Theme.primary : Theme.foreground
              font.family: "Inter"
              font.pixelSize: 13
              font.weight: topButton.checked ? Font.DemiBold : Font.Normal
              text: modelData.label

              Behavior on color {
                enabled: Motion.speed("popover") !== 0
                ColorAnimation {
                  duration: Motion.duration(Motion.fadeMs, "popover")
                }
              }
            }
          }
        }
      }
    }

    Column {
      id: bottomColumn

      anchors.bottom: parent.bottom
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottomMargin: 8
      anchors.leftMargin: 8
      anchors.rightMargin: 8
      spacing: 2

      Repeater {
        id: bottomRepeater

        model: host.bottomPages

        Controls.AbstractButton {
          id: bottomButton

          readonly property int globalIndex: host.topPages.length + index

          width: 180
          height: 30
          checkable: true
          checked: modelData.id === host.currentId
          focusPolicy: Qt.StrongFocus
          Accessible.role: Accessible.PageTab
          Accessible.name: modelData.label
          Accessible.checked: checked

          onClicked: {
            host.currentId = modelData.id;
            checked = Qt.binding(() => modelData.id === host.currentId);
          }

          HoverHandler {
            cursorShape: Qt.PointingHandCursor
          }

          Keys.onPressed: event => {
            if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
              event.accepted = true;
              host.focusItem(SettingsLogic.nextIndex(globalIndex, event.key === Qt.Key_Down ? 1 : -1, host.ordered.length));
            } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
              event.accepted = true;
              host.currentId = modelData.id;
            }
          }

          background: Rectangle {
            radius: 15
            color: bottomButton.checked ? Qt.alpha(Theme.primary, 0.15) : (bottomButton.hovered ? Qt.alpha(Theme.foreground, 0.04) : "transparent")

            Behavior on color {
              enabled: Motion.speed("popover") !== 0
              ColorAnimation {
                duration: Motion.duration(Motion.fadeMs, "popover")
              }
            }

            Rectangle {
              anchors.fill: parent
              color: "transparent"
              radius: 15
              border.width: 2
              border.color: Theme.primary
              visible: bottomButton.visualFocus
            }
          }

          contentItem: Row {
            spacing: 8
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

              Behavior on color {
                enabled: Motion.speed("popover") !== 0
                ColorAnimation {
                  duration: Motion.duration(Motion.fadeMs, "popover")
                }
              }
            }
          }
        }
      }
    }
  }

  Item {
    id: pageArea

    x: 208
    width: host.width - 208
    implicitHeight: pageLoader.active && pageLoader.item ? pageLoader.item.implicitHeight : stateCard.implicitHeight
    height: implicitHeight

    Loader {
      id: pageLoader

      width: pageArea.width
      height: active && item ? item.implicitHeight : 0
      active: host.currentEntry() !== null
      sourceComponent: active ? host.currentEntry().component : null
      opacity: 1
    }

    NumberAnimation {
      id: pageFade

      target: pageLoader
      property: "opacity"
      from: 0
      to: 1
      duration: Motion.speed("popover") !== 0 ? Motion.duration(Motion.fadeMs, "popover") : 0
    }

    Ui.PanelStateCard {
      id: stateCard

      width: pageArea.width
      visible: !pageLoader.active
      iconName: "settings"
      message: "No settings pages yet"
    }
  }
}
