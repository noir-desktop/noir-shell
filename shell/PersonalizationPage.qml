import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import "lib/profile.js" as ProfileLogic
import "ui" as Ui

// Personalization settings page: the wallpaper card (thumbnail, picker
// shortcut and fit chips) and the profile card (avatar and display name).
// Writes go through Config.setKey; a failed write shows
// "Could not save the setting" on the row.
Item {
  id: root

  property bool saveError: false

  readonly property string shownName: ProfileLogic.displayName(Config.profileName, Identity.login)
  // The avatar outcome lives on the Wallpaper singleton, which survives the
  // Settings panel closing when the chooser takes focus.
  readonly property string avatarErrorText: {
    if (Wallpaper.avatarError === "missing") {
      return qsTr("File chooser not found");
    }
    if (Wallpaper.avatarError === "invalid") {
      return qsTr("Choose a png, jpg or webp image");
    }
    if (root.saveError) {
      return qsTr("Could not save the setting");
    }
    return "";
  }

  width: parent.width
  implicitHeight: pageColumn.implicitHeight

  function commitName(): void {
    const trimmed = nameInput.text.trim();
    const target = trimmed === Identity.login ? "" : trimmed;
    if (target === Config.profileName) {
      nameInput.text = root.shownName;
      return;
    }
    root.saveError = false;
    Config.setKey(["profile", "name"], target);
  }

  Connections {
    target: Config

    function onProfileNameChanged(): void {
      if (!nameInput.activeFocus) {
        nameInput.text = root.shownName;
      }
    }

    function onSaveFailed(): void {
      root.saveError = true;
    }
  }

  Column {
    id: pageColumn

    width: parent.width
    spacing: 8

    SettingsCard {
      width: parent.width
      title: qsTr("Personalization")

      RowLayout {
        width: parent.width
        spacing: 12

        Item {
          Layout.alignment: Qt.AlignVCenter
          Layout.preferredWidth: 80
          Layout.preferredHeight: 46
          implicitWidth: 80
          implicitHeight: 46

          Rectangle {
            anchors.fill: parent
            radius: 8
            color: Theme.neutral
            border.width: 1
            border.color: Theme.border
          }

          Image {
            visible: Wallpaper.currentPath !== ""
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            source: Wallpaper.currentPath !== "" ? "file://" + Wallpaper.currentPath : ""
          }
        }

        Column {
          Layout.fillWidth: true
          Layout.alignment: Qt.AlignVCenter
          spacing: 2

          Text {
            width: parent.width
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            text: qsTr("Wallpaper")
            elide: Text.ElideRight
          }

          Text {
            width: parent.width
            color: Theme.mutedForeground
            font.family: "JetBrains Mono"
            font.pixelSize: 12
            text: Wallpaper.currentFile !== "" ? Wallpaper.currentFile : qsTr("No wallpaper")
            elide: Text.ElideRight
          }
        }

        Ui.PanelPill {
          Layout.alignment: Qt.AlignVCenter
          iconName: "image"
          label: qsTr("Browse wallpapers")
          onClicked: Wallpaper.openPicker()
        }
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Fit")
        description: qsTr("How the wallpaper fills the output")
        errorText: root.saveError ? qsTr("Could not save the setting") : ""

        OptionSegmented {
          accessibleName: qsTr("Wallpaper fit")
          currentValue: Config.wallpaperFit
          options: [
            { value: "fill", label: qsTr("Fill") },
            { value: "fit", label: qsTr("Fit") },
            { value: "center", label: qsTr("Center") },
            { value: "tile", label: qsTr("Tile") }
          ]
          onPicked: value => {
            root.saveError = false;
            if (value !== Config.wallpaperFit) {
              Config.setKey(["wallpaper", "fit"], value);
            }
          }
        }
      }
    }

    SettingsCard {
      width: parent.width
      title: qsTr("Profile")

      RowLayout {
        width: parent.width
        spacing: 12

        AvatarCircle {
          Layout.alignment: Qt.AlignVCenter
          Layout.preferredWidth: 40
          Layout.preferredHeight: 40
          size: 40
          fallbackName: ProfileLogic.displayName(Config.profileName, Identity.fullName)
        }

        Text {
          Layout.fillWidth: true
          Layout.alignment: Qt.AlignVCenter
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 14
          text: qsTr("Avatar")
          elide: Text.ElideRight
        }

        Ui.PanelPill {
          Layout.alignment: Qt.AlignVCenter
          label: qsTr("Change")
          onClicked: Wallpaper.pickAvatar()
        }
      }

      Text {
        visible: root.avatarErrorText !== ""
        width: parent.width
        color: Theme.destructive
        font.family: "Inter"
        font.pixelSize: 12
        text: root.avatarErrorText
        wrapMode: Text.WordWrap
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Display name")
        description: qsTr("Shown on the profile card; empty uses the account name")
        errorText: root.saveError ? qsTr("Could not save the setting") : ""

        Controls.TextField {
          id: nameInput

          implicitWidth: 200
          implicitHeight: 34
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 14
          text: root.shownName
          placeholderText: qsTr("Display name")
          placeholderTextColor: Theme.mutedForeground
          selectByMouse: true
          maximumLength: 64
          leftPadding: 10
          rightPadding: 10
          Accessible.name: qsTr("Display name")
          background: Rectangle {
            radius: 8
            color: Theme.neutral
            border.width: 1
            border.color: nameInput.activeFocus ? Theme.primary : Theme.border
          }
          onEditingFinished: root.commitName()
          onAccepted: root.commitName()
        }
      }
    }
  }
}
