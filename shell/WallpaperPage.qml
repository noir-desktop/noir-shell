import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "lib/wallpaper.js" as WallpaperLogic
import "ui" as Ui

// Wallpaper settings page: directory input, auto-change toggle, interval
// minutes input, and an instant-apply thumbnail grid (no Cancel/Apply).
Item {
  id: root

  width: parent.width
  implicitHeight: content.implicitHeight

  Column {
    id: content

    width: parent.width
    spacing: 12

    SettingsCard {
      width: parent.width
      title: qsTr("Wallpaper")

      RowLayout {
        width: parent.width
        spacing: 8

        Ui.Icon {
          Layout.alignment: Qt.AlignVCenter
          width: 16
          height: 16
          name: "folder"
          tint: Theme.mutedForeground
        }

        Controls.TextField {
          id: dirInput

          Layout.fillWidth: true
          implicitHeight: 34
          color: Theme.foreground
          font.family: "JetBrains Mono"
          font.pixelSize: 12
          text: Config.wallpaperDirectory
          placeholderText: "~/Pictures/wallpapers"
          placeholderTextColor: Theme.mutedForeground
          selectByMouse: true
          leftPadding: 10
          rightPadding: 10
          background: Rectangle {
            radius: 8
            color: Theme.neutral
            border.width: dirInput.activeFocus ? 1 : 1
            border.color: dirInput.activeFocus ? Theme.primary : Theme.border
          }
          onEditingFinished: Wallpaper.setDirectory(text)
          onAccepted: Wallpaper.setDirectory(text)
        }

        Ui.PanelPill {
          implicitWidth: 34
          implicitHeight: 34
          iconName: "folder"
          iconTint: Theme.mutedForeground
          Accessible.name: qsTr("Browse folder")
          onClicked: Wallpaper.browseDirectory()
        }

        Ui.PanelPill {
          implicitWidth: 34
          implicitHeight: 34
          iconName: "refresh-cw"
          iconTint: Theme.mutedForeground
          Accessible.name: qsTr("Refresh wallpapers")
          onClicked: {
            Wallpaper.setDirectory(dirInput.text);
            Wallpaper.refresh();
          }
        }
      }

      Item {
        width: parent.width
        height: 38

        Text {
          anchors.left: parent.left
          anchors.right: autoToggle.left
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 14
          text: qsTr("Auto-change wallpaper")
          elide: Text.ElideRight
        }

        Ui.Toggle {
          id: autoToggle

          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          checked: Config.wallpaperAutoChange
          Accessible.name: qsTr("Auto-change wallpaper")
          onToggled: Wallpaper.setAutoChange(checked)
        }
      }

      Item {
        width: parent.width
        height: 38
        opacity: Config.wallpaperAutoChange ? 1 : 0.55

        Text {
          anchors.left: parent.left
          anchors.right: intervalInput.left
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 14
          text: qsTr("Interval (minutes)")
          elide: Text.ElideRight
        }

        Controls.TextField {
          id: intervalInput

          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          width: 76
          implicitHeight: 30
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
          leftPadding: 8
          rightPadding: 8
          background: Rectangle {
            radius: 6
            color: Theme.neutral
            border.width: 1
            border.color: intervalInput.activeFocus ? Theme.primary : Theme.border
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
      }

      Text {
        visible: Wallpaper.errorText !== ""
        width: parent.width
        color: Theme.warning
        font.family: "Inter"
        font.pixelSize: 12
        text: Wallpaper.errorText
        wrapMode: Text.WordWrap
      }

      Text {
        visible: Wallpaper.errorText === "" && Wallpaper.files.length === 0 && !Wallpaper.loading
        width: parent.width
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("No images found in this directory.")
        wrapMode: Text.WordWrap
      }

      GridView {
        id: thumbGrid

        readonly property int cols: 4
        readonly property int cellGap: 8
        readonly property int itemW: Math.floor((width - 8) / cols) - cellGap
        readonly property int itemH: Math.round(itemW * 9 / 16) + 28
        readonly property int maxVisibleRows: 3

        visible: Wallpaper.files.length > 0
        width: parent.width
        height: Math.min(contentHeight, maxVisibleRows * (itemH + cellGap))
        cellWidth: itemW + cellGap
        cellHeight: itemH + cellGap
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Wallpaper.files

        Controls.ScrollBar.vertical: Controls.ScrollBar {
          policy: thumbGrid.contentHeight > thumbGrid.height ? Controls.ScrollBar.AlwaysOn : Controls.ScrollBar.AsNeeded
          contentItem: Rectangle {
            implicitWidth: 5
            radius: 3
            color: Theme.border
          }
          background: Item {}
        }

        delegate: Item {
          id: cellWrap

          required property string modelData

          width: thumbGrid.itemW
          height: thumbGrid.itemH

          Controls.AbstractButton {
            id: card

            readonly property bool selected: cellWrap.modelData === Wallpaper.currentFile
            readonly property string fullPath: WallpaperLogic.resolvePath(
              Config.wallpaperDirectory, cellWrap.modelData, Wallpaper.home)

            anchors.fill: parent
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            Accessible.role: Accessible.Button
            Accessible.name: cellWrap.modelData
            onClicked: Wallpaper.select(cellWrap.modelData)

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
              radius: 10
              color: Theme.neutral
              border.width: card.selected || card.visualFocus ? 2 : 1
              border.color: card.selected || card.visualFocus
                ? Theme.primary
                : (card.hovered ? Theme.mutedForeground : Theme.border)

              Behavior on border.color {
                enabled: Motion.speed("panel") !== 0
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
                anchors.margins: 4
                height: parent.height - 30
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 320
                sourceSize.height: 180
                source: card.fullPath !== "" ? "file://" + card.fullPath : ""
              }

              RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                anchors.bottomMargin: 6
                spacing: 4

                Text {
                  Layout.fillWidth: true
                  color: card.selected ? Theme.foreground : Theme.mutedForeground
                  font.family: "Inter"
                  font.pixelSize: 11
                  font.weight: card.selected ? Font.Medium : Font.Normal
                  text: cellWrap.modelData
                  elide: Text.ElideRight
                  textFormat: Text.PlainText
                }

                Ui.Icon {
                  visible: card.selected
                  width: 14
                  height: 14
                  name: "check"
                  tint: Theme.primary
                }
              }
            }
          }
        }
      }

      Text {
        visible: Wallpaper.files.length > 0
        width: parent.width
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: Wallpaper.files.length === 1
          ? qsTr("1 image found")
          : qsTr("%1 images found").arg(Wallpaper.files.length)
      }
    }
  }
}
