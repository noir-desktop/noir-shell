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
  property int maxHeight: 0
  readonly property var ordered: SettingsLogic.orderedPages(SettingsPages.pages)
  readonly property var topPages: ordered.filter(page => page.placement === "top")
  readonly property var bottomPages: ordered.filter(page => page.placement === "bottom")
  // Personalization has no nav entry: the profile card opens it.
  readonly property var navTop: host.topPages.filter(page => page && page.id !== "personalization")
  readonly property var navBottom: host.bottomPages.filter(page => page && page.id !== "personalization")
  readonly property var navPages: navTop.concat(navBottom)
  readonly property int naturalHeight: Math.max(navCard.implicitHeight, pageArea.implicitHeight)

  implicitWidth: 696
  implicitHeight: maxHeight > 0 ? Math.min(maxHeight, naturalHeight) : naturalHeight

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
    SettingsPages.activeId = host.currentId;
  }

  function focusItem(index: int): void {
    if (index < 0 || index >= navPages.length) {
      return;
    }
    const target = index < navTop.length ? topRepeater.itemAt(index) : bottomRepeater.itemAt(index - navTop.length);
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

  onCurrentIdChanged: {
    SettingsPages.activeId = host.currentId;
    FrameProbe.begin("settings-page");
    pageFlickable.contentY = 0;
    pageEnter.restart();
  }

  Rectangle {
    id: navCard

    width: 196
    height: host.height
    color: Theme.elevated
    radius: Ui.Tokens.radiusCard
    Accessible.role: Accessible.PageTabList
    Accessible.name: qsTr("Settings pages")

    implicitHeight: Math.max(topColumn.implicitHeight + bottomColumn.implicitHeight + 16 + 48, 360)

    ProfileCard {
      compact: true
      x: 8
      y: 8
      width: navCard.width - 16
      height: 40
      onActivated: SettingsPages.select("personalization")
    }

    Rectangle {
      id: activePill

      readonly property Item activeButton: {
        for (let i = 0; i < topRepeater.count; i++) {
          const item = topRepeater.itemAt(i);
          if (item && item.checked) {
            return item;
          }
        }
        for (let j = 0; j < bottomRepeater.count; j++) {
          const item = bottomRepeater.itemAt(j);
          if (item && item.checked) {
            return item;
          }
        }
        return null;
      }

      visible: activeButton !== null
      x: 8
      y: activeButton ? activeButton.mapToItem(navCard, 0, 0).y : 56
      width: 180
      height: 30
      radius: 15
      color: Qt.alpha(Theme.primary, 0.15)

      Behavior on y {
        enabled: Motion.speed("popover") > 0
        SpringAnimation {
          spring: Motion.springStiffness
          damping: Motion.springDamping
          mass: Motion.springMass
        }
      }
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

        model: host.navTop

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
              host.focusItem(SettingsLogic.nextIndex(index, event.key === Qt.Key_Down ? 1 : -1, host.navPages.length));
            } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
              event.accepted = true;
              host.currentId = modelData.id;
            }
          }

          background: Rectangle {
            radius: 15
            color: !topButton.checked && topButton.hovered ? Qt.alpha(Theme.foreground, 0.04) : "transparent"

            Behavior on color {
              Ui.EaseColor {
                kind: "hover"
                surface: "popover"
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
                Ui.EaseColor {
                  kind: "hover"
                  surface: "popover"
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

        model: host.navBottom

        Controls.AbstractButton {
          id: bottomButton

          readonly property int globalIndex: host.navTop.length + index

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
              host.focusItem(SettingsLogic.nextIndex(globalIndex, event.key === Qt.Key_Down ? 1 : -1, host.navPages.length));
            } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
              event.accepted = true;
              host.currentId = modelData.id;
            }
          }

          background: Rectangle {
            radius: 15
            color: !bottomButton.checked && bottomButton.hovered ? Qt.alpha(Theme.foreground, 0.04) : "transparent"

            Behavior on color {
              Ui.EaseColor {
                kind: "hover"
                surface: "popover"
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
                Ui.EaseColor {
                  kind: "hover"
                  surface: "popover"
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
    implicitHeight: pageFlickable.contentHeight
    height: host.height

    Flickable {
      id: pageFlickable

      anchors.fill: parent
      contentWidth: width
      contentHeight: pageLoader.active && pageLoader.item ? pageLoader.item.implicitHeight : stateCard.implicitHeight
      clip: true
      interactive: contentHeight > height
      boundsBehavior: Flickable.StopAtBounds

      Controls.ScrollBar.vertical: Controls.ScrollBar {
        policy: pageFlickable.contentHeight > pageFlickable.height ? Controls.ScrollBar.AsNeeded : Controls.ScrollBar.AlwaysOff
        width: 8
        padding: 2
        background: Item {}
        contentItem: Rectangle {
          implicitWidth: 3
          radius: 1.5
          color: Qt.alpha(Theme.mutedForeground, 0.45)
        }
      }

      Loader {
        id: pageLoader

        width: pageFlickable.width - (pageFlickable.contentHeight > pageFlickable.height ? 10 : 0)
        height: active && item ? item.implicitHeight : 0
        active: host.currentEntry() !== null
        sourceComponent: active ? host.currentEntry().component : null
        opacity: 1
      }

      Ui.PanelStateCard {
        id: stateCard

        width: pageFlickable.width
        visible: !pageLoader.active
        iconName: "settings"
        message: "No settings pages yet"
      }
    }

    Ui.EaseNumber {
      id: pageEnter

      target: pageLoader
      property: "opacity"
      from: 0
      to: 1
      kind: "enter"
      surface: "popover"
    }
  }
}
