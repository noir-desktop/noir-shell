import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "ui" as Ui

// Screenshot settings page: save directory with folder picker, output
// format (.png, .jpg, .webp), and clipboard-only toggle (unchecked by
// default so captures save to disk).
Item {
  id: root

  property bool saveError: false

  width: parent.width
  implicitHeight: content.implicitHeight

  Connections {
    target: Config

    function onSaveFailed(): void {
      root.saveError = true;
    }
  }

  Column {
    id: content

    width: parent.width
    spacing: 12

    SettingsCard {
      width: parent.width
      title: qsTr("Screenshots")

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
          text: Config.screenshotDirectory
          placeholderText: "~/Pictures/Screenshots"
          placeholderTextColor: Theme.mutedForeground
          selectByMouse: true
          leftPadding: 10
          rightPadding: 10
          background: Rectangle {
            radius: 8
            color: Theme.neutral
            border.width: 1
            border.color: dirInput.activeFocus ? Theme.primary : Theme.border
          }
          onEditingFinished: {
            root.saveError = false;
            Screenshot.setDirectory(text);
          }
          onAccepted: {
            root.saveError = false;
            Screenshot.setDirectory(text);
          }
        }

        Ui.PanelPill {
          implicitWidth: 34
          implicitHeight: 34
          iconName: "folder"
          iconTint: Theme.mutedForeground
          Accessible.name: qsTr("Browse folder")
          onClicked: Screenshot.browseDirectory()
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Image format")
        description: qsTr("png, jpg or webp")

        SettingsSelect {
          id: formatSelect

          width: 120
          model: [
            { name: "png" },
            { name: "jpg" },
            { name: "webp" }
          ]
          currentValue: Config.screenshotFormat
          accessibleName: qsTr("Image format")
          onActivated: value => {
            root.saveError = false;
            Screenshot.setFormat(value);
          }
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Copy to clipboard only")
        description: qsTr("Do not save screenshots to disk")
        errorText: root.saveError ? qsTr("Could not save the setting") : ""

        Ui.Toggle {
          checked: !Config.screenshotSaveToDisk
          Accessible.name: qsTr("Copy to clipboard only")
          onToggled: {
            root.saveError = false;
            Screenshot.setSaveToDisk(!checked);
          }
        }
      }
    }
  }
}
