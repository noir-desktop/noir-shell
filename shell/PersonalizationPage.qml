import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "lib/profile.js" as ProfileLogic
import "lib/wallpaper.js" as WallpaperLogic
import "ui" as Ui

// Personalization settings page: the wallpaper card (thumbnail, picker
// shortcut and fit chips) and the profile card (avatar and display name).
// Writes go through Config.setKey; a failed write shows
// "Could not save the setting" on the row.
Item {
  id: root

  property bool saveError: false
  property string avatarError: ""
  property bool chooserMissing: false
  property bool probeDone: false

  width: parent.width
  implicitHeight: pageColumn.implicitHeight

  function commitName(): void {
    const trimmed = nameInput.text.trim();
    if (trimmed === Config.profileName) {
      nameInput.text = Config.profileName;
      return;
    }
    root.saveError = false;
    Config.setKey(["profile", "name"], trimmed);
  }

  function requestAvatar(): void {
    if (!root.probeDone || browseProcess.running) {
      return;
    }
    if (root.chooserMissing) {
      root.avatarError = qsTr("File chooser not found");
      return;
    }
    root.avatarError = "";
    browseProcess.command = [
      "zenity",
      "--file-selection",
      "--title=Choose profile image",
      "--file-filter=Images | *.png *.jpg *.jpeg *.webp"
    ];
    browseProcess.running = true;
  }

  Component.onCompleted: {
    probeProcess.command = ["zenity", "--version"];
    probeProcess.running = true;
  }

  Connections {
    target: Config

    function onProfileNameChanged(): void {
      if (!nameInput.activeFocus) {
        nameInput.text = Config.profileName;
      }
    }

    function onSaveFailed(): void {
      root.saveError = true;
    }
  }

  // Fixed arguments, no shell: detects whether the avatar file chooser
  // (zenity) is installed. Only the program base name is logged.
  Process {
    id: probeProcess

    running: false
    stdout: StdioCollector {}
    stderr: StdioCollector {}

    onExited: exitCode => {
      root.probeDone = true;
      if (exitCode !== 0) {
        root.chooserMissing = true;
        console.warn("noir-shell: zenity not found, avatar chooser disabled");
      }
    }
  }

  // Fixed arguments, no shell: picks an avatar image. A cancel or an error
  // changes nothing; an invalid file shows a row error instead of writing.
  Process {
    id: browseProcess

    running: false

    stdout: StdioCollector {
      id: browseOut
    }
    stderr: StdioCollector {}

    onExited: exitCode => {
      if (exitCode !== 0) {
        if (root.chooserMissing) {
          root.avatarError = qsTr("File chooser not found");
        }
        return;
      }
      const chosen = browseOut.text.trim();
      if (chosen === "") {
        return;
      }
      if (!ProfileLogic.isAvatarImage(chosen) || WallpaperLogic.hasUnsafeSegment(chosen)) {
        root.avatarError = qsTr("Choose a png, jpg or webp image");
        return;
      }
      root.avatarError = "";
      root.saveError = false;
      Config.setKey(["profile", "avatar"], chosen);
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
          width: 80
          height: 46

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

        Item {
          Layout.alignment: Qt.AlignVCenter
          width: 40
          height: 40

          Canvas {
            id: avatarPreview

            property string faceUrl: {
              const expanded = ProfileLogic.avatarPath(Config.profileAvatar, Quickshell.env("HOME") || "");
              return expanded !== "" ? "file://" + expanded : "";
            }
            property bool faceReady: false

            anchors.fill: parent
            visible: faceReady
            renderTarget: Canvas.FramebufferObject

            onFaceUrlChanged: {
              faceReady = false;
              if (faceUrl !== "") {
                loadImage(faceUrl);
              }
            }
            Component.onCompleted: {
              if (faceUrl !== "") {
                loadImage(faceUrl);
              }
            }

            onImageLoaded: {
              faceReady = true;
              requestPaint();
            }

            onPaint: {
              const ctx = getContext("2d");
              ctx.clearRect(0, 0, width, height);
              ctx.save();
              ctx.beginPath();
              ctx.arc(width / 2, height / 2, width / 2, 0, Math.PI * 2);
              ctx.clip();
              ctx.drawImage(faceUrl, 0, 0, width, height);
              ctx.restore();
            }
          }

          Rectangle {
            anchors.fill: parent
            radius: 20
            color: Theme.border
            visible: !avatarPreview.faceReady

            Text {
              anchors.centerIn: parent
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 16
              font.weight: Font.DemiBold
              text: ProfileLogic.initial(ProfileLogic.displayName(Config.profileName, Quickshell.env("USER") || "user"))
            }
          }

          Rectangle {
            anchors.fill: parent
            radius: 20
            color: "transparent"
            border.width: 1
            border.color: Theme.border
            visible: avatarPreview.faceReady
          }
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
          onClicked: root.requestAvatar()
        }
      }

      Text {
        visible: root.avatarError !== ""
        width: parent.width
        color: Theme.destructive
        font.family: "Inter"
        font.pixelSize: 12
        text: root.avatarError
        wrapMode: Text.WordWrap
      }

      SettingsRow {
        width: parent.width
        label: qsTr("Display name")
        description: qsTr("Shown on the profile card; empty uses the login name")
        errorText: root.saveError ? qsTr("Could not save the setting") : ""

        Controls.TextField {
          id: nameInput

          implicitWidth: 200
          implicitHeight: 34
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 14
          text: Config.profileName
          placeholderText: Quickshell.env("USER") || "user"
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
