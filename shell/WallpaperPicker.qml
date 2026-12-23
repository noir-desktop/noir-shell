import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "lib/wallpaper.js" as WallpaperLogic
import "ui" as Ui

// Centered floating wallpaper picker: 4-column, 3-row scrollable grid with
// instant click-to-apply selection, directory pill, and auto-change controls.
PanelWindow {
  id: root

  anchors {
    left: true
    right: true
    top: true
    bottom: true
  }
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "noir-shell-wallpaper-picker"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  visible: Wallpaper.pickerOpen

  readonly property bool animate: Motion.speed("panel") !== 0

  onVisibleChanged: {
    if (visible) {
      keyScope.forceActiveFocus(Qt.PopupFocusReason);
      if (animate) {
        card.opacity = 0;
        card.scale = 0.97;
        enterAnim.restart();
      } else {
        card.opacity = 1;
        card.scale = 1;
      }
    }
  }

  ParallelAnimation {
    id: enterAnim

    NumberAnimation {
      target: card
      property: "opacity"
      to: 1
      duration: Motion.duration(Motion.fadeMs, "panel")
      easing.type: Easing.OutCubic
    }

    NumberAnimation {
      target: card
      property: "scale"
      to: 1
      duration: Motion.duration(Motion.fadeMs, "panel")
      easing.type: Easing.OutCubic
    }
  }

  Item {
    id: keyScope

    anchors.fill: parent
    focus: true

    function selectIndex(idx: int): void {
      const files = Wallpaper.files || [];
      if (files.length === 0) {
        return;
      }
      const clamped = Math.max(0, Math.min(files.length - 1, idx));
      Wallpaper.select(files[clamped]);
      grid.positionViewAtIndex(clamped, GridView.Contain);
    }

    function stepSelection(delta: int): void {
      const files = Wallpaper.files || [];
      if (files.length === 0) {
        return;
      }
      const cur = files.indexOf(Wallpaper.currentFile);
      const base = cur >= 0 ? cur : 0;
      selectIndex(base + delta);
    }

    Keys.onPressed: event => {
      if (event.key === Qt.Key_Escape) {
        Wallpaper.closePicker();
        event.accepted = true;
      } else if (event.key === Qt.Key_Left) {
        stepSelection(-1);
        event.accepted = true;
      } else if (event.key === Qt.Key_Right) {
        stepSelection(1);
        event.accepted = true;
      } else if (event.key === Qt.Key_Up) {
        stepSelection(-grid.cols);
        event.accepted = true;
      } else if (event.key === Qt.Key_Down) {
        stepSelection(grid.cols);
        event.accepted = true;
      } else if (event.key === Qt.Key_Home) {
        selectIndex(0);
        event.accepted = true;
      } else if (event.key === Qt.Key_End) {
        selectIndex((Wallpaper.files || []).length - 1);
        event.accepted = true;
      }
    }

    // Backdrop click closes the picker.
    MouseArea {
      anchors.fill: parent
      onClicked: Wallpaper.closePicker()
    }

    // The compositor blur rule matches the whole overlay surface and blurs every
    // pixel above its alpha threshold, which includes this shadow halo. With blur
    // on, the blur already separates the card from the wallpaper, so skip the shadow.
    MultiEffect {
      visible: !Config.barBlur
      anchors.fill: card
      source: card
      autoPaddingEnabled: true
      shadowEnabled: true
      shadowColor: "black"
      shadowOpacity: 0.45
      shadowBlur: 0.85
      shadowVerticalOffset: 12
    }

    Rectangle {
      id: card

      anchors.centerIn: parent
      width: Math.min(parent.width - 64, 920)
      implicitHeight: layout.implicitHeight + 40
      height: implicitHeight
      radius: Config.frameRadius
      color: Qt.alpha(Theme.neutral, Config.barOpacity < 1 ? Config.barOpacity : (Config.barBlur ? 0.72 : 1))
      border.width: 1
      border.color: Theme.border

      // Absorb clicks inside the card so they don't hit the backdrop.
      MouseArea {
        anchors.fill: parent
      }

      ColumnLayout {
        id: layout

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 20
        spacing: 16

        // Header
        RowLayout {
          Layout.fillWidth: true
          spacing: 12

          Text {
            Layout.fillWidth: true
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 20
            font.weight: Font.DemiBold
            text: qsTr("Choose a wallpaper")
            Accessible.role: Accessible.Heading
            Accessible.name: text
          }

          Controls.AbstractButton {
            id: dirPill

            implicitHeight: 32
            leftPadding: 12
            rightPadding: 12
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            Accessible.role: Accessible.Button
            Accessible.name: qsTr("Change wallpaper directory")
            onClicked: Wallpaper.browseDirectory()

            HoverHandler {
              cursorShape: Qt.PointingHandCursor
            }

            contentItem: Row {
              spacing: 8

              Ui.Icon {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                name: "folder"
                tint: Theme.mutedForeground
              }

              Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.foreground
                font.family: "JetBrains Mono"
                font.pixelSize: 12
                text: Config.wallpaperDirectory
                elide: Text.ElideMiddle
                maximumLineCount: 1
              }
            }

            background: Rectangle {
              radius: 16
              color: dirPill.hovered ? Qt.tint(Theme.elevated, Qt.alpha(Theme.foreground, 0.08)) : Theme.elevated
              border.width: 1
              border.color: dirPill.visualFocus ? Theme.primary : Theme.border
            }
          }

          Ui.PanelPill {
            implicitWidth: 30
            implicitHeight: 30
            iconName: "x"
            iconTint: Theme.mutedForeground
            Accessible.name: qsTr("Close")
            onClicked: Wallpaper.closePicker()
          }
        }

        // Empty / error state
        Item {
          visible: Wallpaper.files.length === 0
          Layout.fillWidth: true
          implicitHeight: 160

          Column {
            anchors.centerIn: parent
            spacing: 8

            Ui.Icon {
              anchors.horizontalCenter: parent.horizontalCenter
              width: 24
              height: 24
              name: "image"
              tint: Theme.mutedForeground
            }

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              color: Wallpaper.errorText !== "" ? Theme.warning : Theme.mutedForeground
              font.family: "Inter"
              font.pixelSize: 13
              text: Wallpaper.errorText !== "" ? Wallpaper.errorText : qsTr("No images found in this directory.")
            }
          }
        }

        // 4-column, 3-row scrollable grid
        GridView {
          id: grid

          readonly property int cols: 4
          readonly property int cellGap: 12
          readonly property int itemW: Math.floor((width - 10) / cols) - cellGap
          readonly property int itemH: Math.round(itemW * 9 / 16) + 32
          readonly property int maxVisibleRows: 3

          visible: Wallpaper.files.length > 0
          Layout.fillWidth: true
          Layout.preferredHeight: Math.min(contentHeight, maxVisibleRows * (itemH + cellGap))
          cellWidth: itemW + cellGap
          cellHeight: itemH + cellGap
          clip: true
          keyNavigationEnabled: false
          boundsBehavior: Flickable.StopAtBounds
          model: Wallpaper.files

          Controls.ScrollBar.vertical: Controls.ScrollBar {
            policy: grid.contentHeight > grid.height ? Controls.ScrollBar.AlwaysOn : Controls.ScrollBar.AsNeeded
            contentItem: Rectangle {
              implicitWidth: 6
              radius: 3
              color: Theme.border
            }
            background: Item {}
          }

          delegate: Item {
            id: cellWrap

            required property string modelData

            width: grid.itemW
            height: grid.itemH

            Controls.AbstractButton {
              id: tile

              readonly property bool selected: cellWrap.modelData === Wallpaper.currentFile
              readonly property string fullPath: WallpaperLogic.resolvePath(
                Config.wallpaperDirectory, cellWrap.modelData, Wallpaper.home)

              anchors.fill: parent
              hoverEnabled: true
              focusPolicy: Qt.StrongFocus
              Accessible.role: Accessible.Button
              Accessible.name: cellWrap.modelData
              onClicked: {
                Wallpaper.select(cellWrap.modelData);
                keyScope.forceActiveFocus(Qt.MouseFocusReason);
              }

              HoverHandler {
                cursorShape: Qt.PointingHandCursor
              }

              Keys.onPressed: event => {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                  clicked();
                  event.accepted = true;
                }
              }

              background: Rectangle {
                radius: 12
                color: Theme.elevated
                border.width: tile.selected || tile.visualFocus ? 2 : 1
                border.color: tile.selected || tile.visualFocus
                  ? Theme.primary
                  : (tile.hovered ? Theme.mutedForeground : Theme.border)

                Behavior on border.color {
                  enabled: root.animate
                  ColorAnimation {
                    duration: Motion.duration(Motion.blendMs, "panel")
                  }
                }
              }

              contentItem: Item {
                Image {
                  anchors.top: parent.top
                  anchors.left: parent.left
                  anchors.right: parent.right
                  anchors.margins: 6
                  height: parent.height - 34
                  fillMode: Image.PreserveAspectCrop
                  asynchronous: true
                  sourceSize.width: 420
                  sourceSize.height: 236
                  source: tile.fullPath !== "" ? "file://" + tile.fullPath : ""
                }

                RowLayout {
                  anchors.left: parent.left
                  anchors.right: parent.right
                  anchors.bottom: parent.bottom
                  anchors.leftMargin: 10
                  anchors.rightMargin: 10
                  anchors.bottomMargin: 8
                  spacing: 6

                  Text {
                    Layout.fillWidth: true
                    color: tile.selected ? Theme.foreground : Theme.mutedForeground
                    font.family: "JetBrains Mono"
                    font.pixelSize: 12
                    text: cellWrap.modelData
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                  }

                  Ui.Icon {
                    visible: tile.selected
                    Layout.preferredWidth: 14
                    Layout.preferredHeight: 14
                    name: "check"
                    tint: Theme.primary
                  }
                }
              }
            }
          }
        }

        // Footer: image count + instant auto-change & interval controls (no Cancel/Apply)
        RowLayout {
          Layout.fillWidth: true
          spacing: 12

          Text {
            Layout.fillWidth: true
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            text: Wallpaper.files.length === 1
              ? qsTr("1 image found")
              : qsTr("%1 images found").arg(Wallpaper.files.length)
          }

          Text {
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            text: qsTr("Auto-change")
          }

          Ui.Toggle {
            checked: Config.wallpaperAutoChange
            Accessible.name: qsTr("Auto-change wallpaper")
            onToggled: Wallpaper.setAutoChange(checked)
          }

          Row {
            spacing: 6
            opacity: Config.wallpaperAutoChange ? 1 : 0.55

            Controls.TextField {
              id: modalInterval

              anchors.verticalCenter: parent.verticalCenter
              width: 56
              implicitHeight: 28
              horizontalAlignment: Text.AlignRight
              color: Theme.foreground
              font.family: "JetBrains Mono"
              font.pixelSize: 12
              text: String(Config.wallpaperIntervalMinutes)
              validator: IntValidator {
                bottom: 1
                top: 1440
              }
              selectByMouse: true
              leftPadding: 6
              rightPadding: 6
              background: Rectangle {
                radius: 6
                color: Theme.elevated
                border.width: 1
                border.color: modalInterval.activeFocus ? Theme.primary : Theme.border
              }
              onEditingFinished: {
                const val = parseInt(text, 10);
                if (!isNaN(val)) {
                  Wallpaper.setIntervalMinutes(val);
                } else {
                  text = String(Config.wallpaperIntervalMinutes);
                }
              }
              onAccepted: editingFinished()
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              color: Theme.mutedForeground
              font.family: "Inter"
              font.pixelSize: 12
              text: qsTr("min")
            }
          }
        }
      }
    }
  }
}
