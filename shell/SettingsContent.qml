import QtQuick
import QtQuick.Controls as Controls
import "lib/settings.js" as SettingsLogic
import "ui" as Ui

// Shared Settings content: the grouped nav card plus the page area,
// hosted both by the bar-attached panel and by the centered window.
// Pages size themselves with their parent width, so one component fits
// both presentations; only the window shows the header close row.
Item {
  id: content

  property string currentId: ""
  property int maxHeight: 0
  property bool showClose: false

  signal closeRequested

  readonly property var ordered: SettingsLogic.orderedPages(SettingsPages.pages)
  // Full page content height, so the panel grows to the page like the
  // old host did instead of collapsing to the viewport.
  readonly property real pageNaturalHeight: (content.showClose ? 32 + pageColumn.spacing : 0)
    + (pageLoader.active && pageLoader.item ? pageLoader.item.implicitHeight : stateCard.implicitHeight)
  readonly property real naturalHeight: Math.max(nav.implicitHeight, content.pageNaturalHeight)

  implicitWidth: 896
  implicitHeight: maxHeight > 0 ? Math.min(maxHeight, naturalHeight) : naturalHeight

  function currentEntry(): var {
    for (let i = 0; i < ordered.length; i++) {
      if (ordered[i] && ordered[i].id === content.currentId) {
        return ordered[i];
      }
    }
    return null;
  }

  function pageTitle(): string {
    const entry = content.currentEntry();
    return entry ? entry.label : "";
  }

  function selectInitial(): void {
    content.currentId = SettingsLogic.startPageId(SettingsPages.pages, SettingsPages.requestedId);
    SettingsPages.requestedId = "";
    SettingsPages.activeId = content.currentId;
  }

  Component.onCompleted: selectInitial()

  Connections {
    target: SettingsPages

    function onPagesChanged(): void {
      let kept = false;
      for (let i = 0; i < SettingsPages.pages.length; i++) {
        if (SettingsPages.pages[i] && SettingsPages.pages[i].id === content.currentId) {
          kept = true;
        }
      }
      if (!kept) {
        content.selectInitial();
      }
    }

    function onRequestedIdChanged(): void {
      if (SettingsPages.requestedId !== "") {
        content.currentId = SettingsPages.requestedId;
        SettingsPages.requestedId = "";
      }
    }
  }

  onCurrentIdChanged: {
    SettingsPages.activeId = content.currentId;
    FrameProbe.begin("settings-page");
    pageFlickable.contentY = 0;
    pageEnter.restart();
  }

  SettingsNav {
    id: nav

    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.left: parent.left
    width: 248
    currentId: content.currentId
    onSelectRequested: id => content.currentId = id
  }

  Column {
    id: pageColumn

    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.left: nav.right
    anchors.right: parent.right
    anchors.leftMargin: 12
    spacing: 8

    Row {
      id: headerRow

      visible: content.showClose
      width: parent.width
      height: content.showClose ? 32 : 0
      spacing: 8

      Text {
        width: parent.width - closeButton.width - parent.spacing
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 20
        font.weight: Font.DemiBold
        text: content.pageTitle()
        elide: Text.ElideRight
        Accessible.role: Accessible.Heading
        Accessible.name: text
      }

      Controls.AbstractButton {
        id: closeButton

        width: 28
        height: 28
        anchors.verticalCenter: parent.verticalCenter
        focusPolicy: Qt.StrongFocus
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Close settings")
        onClicked: content.closeRequested()

        HoverHandler {
          cursorShape: Qt.PointingHandCursor
        }

        background: Rectangle {
          radius: 14
          color: closeButton.hovered ? Qt.tint(Theme.border, Qt.alpha(Theme.foreground, 0.08)) : Theme.border
        }

        contentItem: Item {
          Ui.Icon {
            anchors.centerIn: parent
            width: 14
            height: 14
            name: "x"
            tint: Theme.mutedForeground
          }
        }
      }
    }

    Flickable {
      id: pageFlickable

      width: parent.width
      height: parent.height - (content.showClose ? headerRow.height + pageColumn.spacing : 0)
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
        active: content.currentEntry() !== null
        sourceComponent: active ? content.currentEntry().component : null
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
