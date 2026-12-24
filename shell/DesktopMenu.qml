import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Wayland
import "lib/blur.js" as BlurLogic
import "lib/desktop.js" as DesktopLogic
import "ui" as Ui

// Desktop context menu for one output. Lives in the output scope so the
// Settings row opens the Settings panel on the same output that was
// right-clicked. WallpaperLayer forwards right clicks through Desktop.
PanelWindow {
  id: root

  required property var screenObj
  property var outputCoordinator: null

  readonly property string outputName: screenObj ? screenObj.name : ""
  property real cursorX: 0
  property real cursorY: 0
  property int currentRow: 0

  readonly property var rows: {
    const out = [
      { id: "displays", label: qsTr("Rearrange displays"), icon: "monitor" },
      { id: "wallpaper", label: qsTr("Wallpaper"), icon: "image" }
    ];
    if (Config.widgetsEnabled) {
      out.push({ id: "widgets", label: qsTr("Edit widgets"), icon: "layout-grid" });
    }
    if (root.outputCoordinator) {
      out.push({ id: "settings", label: qsTr("Settings"), icon: "settings" });
    }
    return out;
  }

  function openAt(x: real, y: real): void {
    cursorX = x;
    cursorY = y;
    currentRow = 0;
    visible = true;
    card.forceActiveFocus();
  }

  function close(): void {
    visible = false;
    Desktop.close();
  }

  function activate(row: string): void {
    if (row === "settings" && root.outputCoordinator) {
      root.outputCoordinator.openSettingsOnOutput("", null);
    } else if (row === "wallpaper") {
      Wallpaper.openPicker();
    } else if (row === "widgets") {
      WidgetEditor.edit();
    } else if (row === "displays") {
      Displays.openEditor(root.outputName);
    }
    root.close();
  }

  // The menu is created by the request itself, so it opens from the stored
  // request; later requests while it is loaded arrive through the signal.
  Component.onCompleted: {
    if (Desktop.open && DesktopLogic.isMenuOutput(Desktop.pendingOutput, root.outputName)) {
      root.openAt(Desktop.pendingX, Desktop.pendingY);
    }
  }

  Connections {
    target: Desktop

    function onMenuRequested(outputName: string, x: real, y: real): void {
      if (DesktopLogic.isMenuOutput(outputName, root.outputName)) {
        root.openAt(x, y);
      }
    }
  }

  screen: screenObj
  visible: false

  onVisibleChanged: {
    if (visible) {
      enterAnim.restart();
    } else {
      card.opacity = 0;
    }
  }

  anchors {
    left: true
    right: true
    top: true
    bottom: true
  }

  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: BlurLogic.namespaceFor("noir-shell-desktop-menu", Config.barBlur, Config.barBlurBackend)
  WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  BackgroundEffect.blurRegion: BlurLogic.usesRegion(Config.barBlur, Config.barBlurBackend)
    ? menuBlurRegion
    : null

  BlurRegion {
    id: menuBlurRegion

    plate: card
    cornerRadius: card.radius
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    cursorShape: Qt.ArrowCursor
    onClicked: root.close()
  }

  Rectangle {
    id: card

    readonly property var position: DesktopLogic.clampMenuPosition(
      root.cursorX, root.cursorY, card.width, card.height,
      root.screenObj ? root.screenObj.width : 0, root.screenObj ? root.screenObj.height : 0)

    width: 240
    height: layout.implicitHeight + 24
    x: position.x
    y: position.y
    radius: 16
    color: Qt.alpha(Theme.background, Config.barOpacity < 1 ? Config.barOpacity : (Config.barBlur ? 0.72 : 1))
    border.width: 1
    border.color: Theme.border
    opacity: 0

    Accessible.role: Accessible.PopupMenu
    Accessible.name: qsTr("Desktop menu")

    Keys.onPressed: event => {
      if (event.key === Qt.Key_Escape) {
        root.close();
        event.accepted = true;
      } else if (event.key === Qt.Key_Up) {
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

    ParallelAnimation {
      id: enterAnim

      NumberAnimation {
        target: card
        property: "opacity"
        to: 1
        duration: Motion.duration(Motion.blendMs, "panel")
        easing.type: Easing.OutCubic
      }
    }

    Column {
      id: layout

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.topMargin: 12
      anchors.leftMargin: 16
      anchors.rightMargin: 16
      spacing: 6

      Repeater {
        model: root.rows

        Controls.AbstractButton {
          id: rowButton

          required property var modelData
          required property int index

          readonly property bool selected: root.currentRow === index

          width: parent.width
          implicitHeight: 48
          leftPadding: 16
          rightPadding: 16
          hoverEnabled: true
          focusPolicy: Qt.NoFocus
          Accessible.role: Accessible.MenuItem
          Accessible.name: modelData.label

          onClicked: root.activate(modelData.id)

          HoverHandler {
            cursorShape: Qt.PointingHandCursor
            onHoveredChanged: {
              if (hovered) {
                root.currentRow = rowButton.index;
              }
            }
          }

          background: Rectangle {
            radius: 8
            color: rowButton.selected ? Qt.alpha(Theme.primary, 0.16) : (rowButton.hovered ? Theme.elevated : "transparent")
          }

          contentItem: Item {
            Row {
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              spacing: 12

              Ui.Icon {
                name: rowButton.modelData.icon
                tint: rowButton.selected ? Theme.primary : Theme.foreground
                width: 18
                height: 18
                anchors.verticalCenter: parent.verticalCenter
              }

              Text {
                text: rowButton.modelData.label
                color: rowButton.selected ? Theme.primary : Theme.foreground
                font.family: "Inter"
                font.pixelSize: 14
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
              }
            }
          }
        }
      }
    }
  }
}
