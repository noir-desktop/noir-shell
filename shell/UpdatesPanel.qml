import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "lib/updates.js" as UpdatesLogic
import "ui" as Ui

// Arch updates panel: the headline, the Pacman and AUR groups with up to 8
// rows each, the download size, the news and Flatpak lines, the check
// history and the Dismiss and Update footer.
Panel {
  id: root

  property bool pacmanExpanded: false
  property bool aurExpanded: false
  property bool historyExpanded: false

  panelId: "updates"
  contentWidth: 464
  title: qsTr("Arch Updates")
  titlePixelSize: 20

  readonly property var pacmanRows: Updates.packages.filter(row => row.source === "pacman")
  readonly property var aurRows: Updates.packages.filter(row => row.source === "aur")
  readonly property var flatpakRows: Updates.packages.filter(row => row.source === "flatpak")
  readonly property int total: Updates.packages.length
  readonly property bool hasCache: Updates.checkedMs > 0
  readonly property bool isBusy: Updates.status === "checking"
  readonly property bool showChecking: !root.hasCache && (Updates.status === "checking" || Updates.status === "idle")
  readonly property bool showError: Updates.status === "error"
  readonly property bool showOffline: Updates.status === "offline"
  readonly property bool showUpToDate: Updates.status === "ok" && root.total === 0
  readonly property bool showGroups: root.total > 0
  readonly property bool newsKnown: Updates.newsSeenMs > 0
  readonly property string helperLabel: "AUR (" + Config.updatesAurHelper + ")"
  readonly property var historySlots: {
    const take = Updates.history.slice(Math.max(0, Updates.history.length - 15));
    const slots = [];
    for (let i = 0; i < 15 - take.length; i++) {
      slots.push(null);
    }
    return slots.concat(take);
  }
  readonly property var historyNewestFirst: Updates.history.slice().reverse()

  trailing: Row {
    spacing: 4

    Ui.PanelPill {
      implicitWidth: 28
      implicitHeight: 28
      iconName: "refresh-cw"
      iconTint: Theme.mutedForeground
      enabled: !root.isBusy
      opacity: root.isBusy ? 0.5 : 1
      Accessible.name: qsTr("Check now")
      onClicked: Updates.check()
    }

    Ui.PanelPill {
      implicitWidth: 28
      implicitHeight: 28
      iconName: "history"
      iconTint: Theme.mutedForeground
      Accessible.name: qsTr("Update history")
      onClicked: root.historyExpanded = !root.historyExpanded
    }

    Ui.PanelPill {
      implicitWidth: 28
      implicitHeight: 28
      iconName: "x"
      iconTint: Theme.mutedForeground
      Accessible.name: qsTr("Close")
      onClicked: root.open = false
    }
  }

  Column {
    width: parent.width
    spacing: 12

    Text {
      visible: root.total > 0
      width: parent.width
      topPadding: 4
      bottomPadding: 4
      color: Theme.primary
      font.family: "Inter"
      font.pixelSize: 16
      font.weight: Font.DemiBold
      text: UpdatesLogic.headline(root.total)
    }

  Rectangle {
    id: checkingCard

    visible: root.showChecking
    width: parent.width
    implicitHeight: 48
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    Row {
      anchors.left: parent.left
      anchors.leftMargin: 12
      anchors.right: parent.right
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      spacing: 8

      Ui.Icon {
        id: checkingGlyph

        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        name: "loader-circle"
        tint: Theme.mutedForeground
      }

      // The glyph only spins while the panel is open, this card is visible
      // and a check runs: a closed panel must submit no animation frames.
      // checkingCard carries the glyph's effective visibility, since the
      // glyph's own visible flag stays true inside a hidden card.
      RotationAnimator {
        target: checkingGlyph
        from: 0
        to: 360
        loops: Animation.Infinite
        duration: Motion.duration(1000, "panel")
        running: UpdatesLogic.spinnerRunning(root.open, checkingCard.visible, root.isBusy, Motion.speed("panel"))
        onRunningChanged: {
          if (!running) {
            checkingGlyph.rotation = 0;
          }
        }
      }

      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 26
        spacing: 2

        Text {
          width: parent.width
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 14
          font.weight: Font.Medium
          text: qsTr("Checking for updates...")
        }
      }
    }
  }

  Rectangle {
    visible: root.showError
    width: parent.width
    implicitHeight: errorColumn.implicitHeight + 24
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    Column {
      id: errorColumn

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: 12
      spacing: 8

      Row {
        width: parent.width
        spacing: 8

        Ui.Icon {
          anchors.verticalCenter: parent.verticalCenter
          width: 18
          height: 18
          name: "circle-alert"
          tint: Theme.destructive
        }

        Column {
          width: parent.width - 26
          spacing: 2

          Text {
            width: parent.width
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.Medium
            text: qsTr("Could not check updates")
          }

          Text {
            width: parent.width
            wrapMode: Text.WordWrap
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            text: qsTr("checkupdates failed. Install pacman-contrib or sync the database, then retry.")
          }
        }
      }

      Ui.PanelPill {
        iconName: "refresh-cw"
        label: qsTr("Retry check")
        iconTint: Theme.foreground
        Accessible.name: qsTr("Retry check")
        onClicked: Updates.check()
      }
    }
  }

  Rectangle {
    visible: root.showUpToDate
    width: parent.width
    implicitHeight: upToDateColumn.implicitHeight + 24
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    Column {
      id: upToDateColumn

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: 12
      spacing: 8

      Row {
        width: parent.width
        spacing: 8

        Ui.Icon {
          anchors.verticalCenter: parent.verticalCenter
          width: 18
          height: 18
          name: "check"
          tint: Theme.success
        }

        Column {
          width: parent.width - 26
          spacing: 2

          Text {
            width: parent.width
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.Medium
            text: qsTr("Everything is up to date")
          }

          Text {
            width: parent.width
            wrapMode: Text.WordWrap
            color: Theme.mutedForeground
            font.family: "Inter"
            font.pixelSize: 12
            text: qsTr("Pacman, AUR (%1) and Flatpak. Checked %2.").arg(Config.updatesAurHelper).arg(UpdatesLogic.clockText(Updates.checkedMs))
          }
        }
      }

      Ui.PanelPill {
        iconName: "refresh-cw"
        label: qsTr("Check now")
        iconTint: Theme.foreground
        Accessible.name: qsTr("Check now")
        onClicked: Updates.check()
      }
    }
  }

  Rectangle {
    visible: root.showOffline
    width: parent.width
    implicitHeight: 48
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    Row {
      anchors.left: parent.left
      anchors.leftMargin: 12
      anchors.right: parent.right
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      spacing: 8

      Ui.Icon {
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        name: "wifi-off"
        tint: Theme.mutedForeground
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 26
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 14
        font.weight: Font.Medium
        text: qsTr("Offline. Showing data from %1.").arg(UpdatesLogic.ageText(Date.now(), Updates.checkedMs))
      }
    }
  }

  Rectangle {
    visible: Updates.aurMissing && root.showGroups
    width: parent.width
    implicitHeight: 48
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    Row {
      anchors.left: parent.left
      anchors.leftMargin: 12
      anchors.right: parent.right
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      spacing: 8

      Ui.Icon {
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        name: "triangle-alert"
        tint: Theme.warning
      }

      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 26
        spacing: 2

        Text {
          width: parent.width
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 14
          font.weight: Font.Medium
          text: qsTr("%1 is not installed").arg(Config.updatesAurHelper)
        }

        Text {
          width: parent.width
          wrapMode: Text.WordWrap
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: qsTr("Install %1 to list AUR updates. Pacman updates still show.").arg(Config.updatesAurHelper)
        }
      }
    }
  }

    Rectangle {
      visible: root.showGroups
      width: parent.width
      implicitHeight: groupsColumn.implicitHeight
      clip: true
      radius: 12
      color: Theme.elevated
      border.width: 1
      border.color: Theme.border
      opacity: root.showError ? 0.5 : 1

      Column {
        id: groupsColumn

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 0

        Controls.AbstractButton {
          visible: root.pacmanRows.length > 0
          width: parent.width
          implicitHeight: 44
          leftPadding: 12
          rightPadding: 12
          hoverEnabled: true
          focusPolicy: Qt.StrongFocus
          Accessible.role: Accessible.Button
          Accessible.name: qsTr("Pacman updates")

          contentItem: RowLayout {
            spacing: 8

            Ui.Icon {
              Layout.alignment: Qt.AlignVCenter
              width: 16
              height: 16
              name: root.pacmanExpanded ? "chevron-down" : "chevron-right"
              tint: Theme.mutedForeground
            }

            Ui.Icon {
              Layout.alignment: Qt.AlignVCenter
              width: 16
              height: 16
              name: "package"
              tint: Theme.foreground
            }

            Text {
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 14
              font.weight: Font.DemiBold
              text: qsTr("Pacman")
            }

            Text {
              Layout.alignment: Qt.AlignVCenter
              color: Theme.primary
              font.family: "JetBrains Mono"
              font.pixelSize: 14
              font.weight: Font.DemiBold
              text: String(root.pacmanRows.length)
            }
          }

          background: Rectangle {
            color: parent.hovered ? Qt.tint(Theme.elevated, Qt.alpha(Theme.foreground, 0.06)) : "transparent"
            border.width: parent.visualFocus ? 1 : 0
            border.color: Theme.primary
          }

          onClicked: root.pacmanExpanded = !root.pacmanExpanded

          HoverHandler {
            cursorShape: Qt.PointingHandCursor
          }
        }

      Column {
        visible: root.pacmanExpanded && root.pacmanRows.length > 0
        width: parent.width
        spacing: 0

        Repeater {
          model: root.pacmanRows.slice(0, 8)

          Item {
            required property var modelData

            width: parent.width
            height: 28

            Row {
              anchors.left: parent.left
              anchors.leftMargin: 40
              anchors.right: parent.right
              anchors.rightMargin: 12
              anchors.verticalCenter: parent.verticalCenter
              spacing: 8

              Text {
                width: Math.min(implicitWidth, 180)
                color: Theme.foreground
                font.family: "JetBrains Mono"
                font.pixelSize: 12
                font.weight: Font.Medium
                text: modelData.name
                elide: Text.ElideRight
                textFormat: Text.PlainText
              }

              Text {
                color: Theme.mutedForeground
                font.family: "JetBrains Mono"
                font.pixelSize: 12
                text: modelData.old
                elide: Text.ElideRight
                textFormat: Text.PlainText
              }

              Ui.Icon {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                name: "arrow-right"
                tint: Theme.faintForeground
              }

              Text {
                color: Theme.primary
                font.family: "JetBrains Mono"
                font.pixelSize: 12
                text: modelData.new
                elide: Text.ElideRight
                textFormat: Text.PlainText
              }
            }
          }
        }

        Text {
          visible: root.pacmanRows.length > 8
          anchors.left: parent.left
          anchors.leftMargin: 40
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: qsTr("%1 more").arg(root.pacmanRows.length - 8)
        }
      }

      Rectangle {
        visible: root.pacmanRows.length > 0 && root.aurRows.length > 0
        width: parent.width
        height: 1
        color: Theme.border
      }

      Controls.AbstractButton {
        visible: root.aurRows.length > 0
        width: parent.width
        implicitHeight: 44
        leftPadding: 12
        rightPadding: 12
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        Accessible.role: Accessible.Button
        Accessible.name: root.helperLabel + qsTr(" updates")

        contentItem: RowLayout {
          spacing: 8

          Ui.Icon {
            Layout.alignment: Qt.AlignVCenter
            width: 16
            height: 16
            name: root.aurExpanded ? "chevron-down" : "chevron-right"
            tint: Theme.mutedForeground
          }

          Ui.Icon {
            Layout.alignment: Qt.AlignVCenter
            width: 16
            height: 16
            name: "cloud"
            tint: Theme.foreground
          }

          Text {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.DemiBold
            text: root.helperLabel
          }

          Text {
            Layout.alignment: Qt.AlignVCenter
            color: Theme.primary
            font.family: "JetBrains Mono"
            font.pixelSize: 14
            font.weight: Font.DemiBold
            text: String(root.aurRows.length)
          }
        }

        background: Rectangle {
          color: parent.hovered ? Qt.tint(Theme.elevated, Qt.alpha(Theme.foreground, 0.06)) : "transparent"
          border.width: parent.visualFocus ? 1 : 0
          border.color: Theme.primary
        }

        onClicked: root.aurExpanded = !root.aurExpanded

        HoverHandler {
          cursorShape: Qt.PointingHandCursor
        }
      }

      Column {
        visible: root.aurExpanded && root.aurRows.length > 0
        width: parent.width
        spacing: 0

        Repeater {
          model: root.aurRows.slice(0, 8)

          Item {
            required property var modelData

            width: parent.width
            height: 28

            Row {
              anchors.left: parent.left
              anchors.leftMargin: 40
              anchors.right: parent.right
              anchors.rightMargin: 12
              anchors.verticalCenter: parent.verticalCenter
              spacing: 8

              Text {
                width: Math.min(implicitWidth, 180)
                color: Theme.foreground
                font.family: "JetBrains Mono"
                font.pixelSize: 12
                font.weight: Font.Medium
                text: modelData.name
                elide: Text.ElideRight
                textFormat: Text.PlainText
              }

              Text {
                color: Theme.mutedForeground
                font.family: "JetBrains Mono"
                font.pixelSize: 12
                text: modelData.old
                elide: Text.ElideRight
                textFormat: Text.PlainText
              }

              Ui.Icon {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                name: "arrow-right"
                tint: Theme.faintForeground
              }

              Text {
                color: Theme.primary
                font.family: "JetBrains Mono"
                font.pixelSize: 12
                text: modelData.new
                elide: Text.ElideRight
                textFormat: Text.PlainText
              }
            }
          }
        }

        Text {
          visible: root.aurRows.length > 8
          anchors.left: parent.left
          anchors.leftMargin: 40
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: qsTr("%1 more").arg(root.aurRows.length - 8)
        }
      }
    }
  }

  Column {
    width: parent.width
    spacing: 10

    Row {
      visible: root.total > 0 && Updates.sizeBytes !== null
      width: parent.width
      spacing: 8

      Ui.Icon {
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        name: "download"
        tint: Theme.mutedForeground
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 24
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 14
        text: qsTr("approx %1 to download").arg(UpdatesLogic.formatSize(Updates.sizeBytes))
      }
    }

    Row {
      visible: Updates.news === null && root.newsKnown && Config.updatesNews
      width: parent.width
      spacing: 8

      Ui.Icon {
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        name: "newspaper"
        tint: Theme.mutedForeground
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 24
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 14
        text: qsTr("Arch news: no unread posts")
      }
    }

    Row {
      visible: Updates.flatpakFailed
      width: parent.width
      spacing: 8

      Ui.Icon {
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        name: "triangle-alert"
        tint: Theme.warning
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 24
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("Could not check Flatpak")
      }
    }

    Row {
      visible: Updates.newsFailed && Config.updatesNews
      width: parent.width
      spacing: 8

      Ui.Icon {
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        name: "triangle-alert"
        tint: Theme.warning
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 24
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("Could not load Arch news")
      }
    }

    Row {
      visible: Config.updatesFlatpak && Updates.flatpakAvailable
      width: parent.width
      spacing: 8

      Ui.Icon {
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        name: "check"
        tint: Theme.success
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 24
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 14
        text: root.flatpakRows.length > 0
          ? qsTr("%1 Flatpak apps to update").arg(root.flatpakRows.length)
          : qsTr("Up to date: Flatpak")
      }
    }
  }

  Column {
    width: parent.width
    spacing: 8

    Row {
      width: parent.width

      Text {
        id: historyLabel

        anchors.verticalCenter: parent.verticalCenter
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        font.weight: Font.Medium
        text: qsTr("Update history")
      }

      Item {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - historyLabel.implicitWidth - checkedLabel.implicitWidth - 8
        height: 1
      }

      Text {
        id: checkedLabel

        anchors.verticalCenter: parent.verticalCenter
        visible: root.hasCache
        color: Theme.mutedForeground
        font.family: "JetBrains Mono"
        font.pixelSize: 12
        text: qsTr("checked %1").arg(UpdatesLogic.clockText(Updates.checkedMs))
      }
    }

    RowLayout {
      width: parent.width
      spacing: 4

      Repeater {
        model: 15

        Rectangle {
          required property int index

          readonly property var entry: root.historySlots[index]

          Layout.fillWidth: true
          implicitHeight: 8
          radius: 4
          color: entry ? (entry.pending > 0 ? Theme.primary : Theme.border) : "transparent"
          border.width: entry ? 0 : 1
          border.color: Theme.faintForeground
        }
      }
    }

    Column {
      visible: root.historyExpanded
      width: parent.width
      spacing: 2

      Repeater {
        model: root.historyNewestFirst

        Text {
          required property var modelData

          width: parent.width
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: UpdatesLogic.clockText(modelData.ms) + " · " + modelData.pending
            + (modelData.pending === 1 ? qsTr(" update") : qsTr(" updates"))
        }
      }
    }
  }

  Rectangle {
    visible: Updates.news !== null
    width: parent.width
    implicitHeight: 48
    radius: 12
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border

    Row {
      anchors.left: parent.left
      anchors.leftMargin: 12
      anchors.right: parent.right
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      spacing: 8

      Ui.Icon {
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        name: "triangle-alert"
        tint: Theme.warning
      }

      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 26 - newsButton.width - 8
        spacing: 2

        Text {
          width: parent.width
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 14
          font.weight: Font.Medium
          text: qsTr("Read the Arch news before you update")
        }

        Text {
          width: parent.width
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: qsTr("1 unread post: \"%1\"").arg(Updates.news ? Updates.news.title : "")
          elide: Text.ElideRight
          textFormat: Text.PlainText
        }
      }

      Controls.AbstractButton {
        id: newsButton

        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: 28
        leftPadding: 10
        rightPadding: 10
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Open news")

        contentItem: Text {
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          color: Theme.foreground
          font.family: "Inter"
          font.pixelSize: 12
          font.weight: Font.Medium
          text: qsTr("Open news")
        }

        background: Rectangle {
          radius: 6
          color: newsButton.down ? Theme.border : newsButton.hovered ? Theme.elevated : "transparent"
          border.width: 1
          border.color: Theme.border
        }

        onClicked: Updates.openNews()
      }
    }
  }

  Row {
    width: parent.width
    spacing: 8

    Column {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - dismissButton.width - updateButton.width - 16
      spacing: 2

      Text {
        width: parent.width
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("Runs in your terminal.")
      }

      Text {
        width: parent.width
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("Noir never runs sudo.")
      }
    }

    Controls.AbstractButton {
      id: dismissButton

      anchors.verticalCenter: parent.verticalCenter
      implicitHeight: 36
      leftPadding: 14
      rightPadding: 14
      hoverEnabled: true
      focusPolicy: Qt.StrongFocus
      enabled: !Updates.dismissed
      Accessible.role: Accessible.Button
      Accessible.name: qsTr("Dismiss")

      contentItem: Text {
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 14
        font.weight: Font.Medium
        text: Updates.dismissed ? qsTr("Dismissed") : qsTr("Dismiss")
      }

      background: Rectangle {
        radius: 8
        color: dismissButton.down ? Theme.border : dismissButton.hovered ? Theme.elevated : "transparent"
      }

      HoverHandler {
        cursorShape: dismissButton.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      }

      onClicked: Updates.dismiss()
    }

    Controls.AbstractButton {
      id: updateButton

      anchors.verticalCenter: parent.verticalCenter
      implicitHeight: 36
      leftPadding: 16
      rightPadding: 16
      hoverEnabled: true
      focusPolicy: Qt.StrongFocus
      enabled: Updates.updateCommand.length > 0
      Accessible.role: Accessible.Button
      Accessible.name: qsTr("Update")

      contentItem: Row {
        spacing: 8

        Ui.Icon {
          anchors.verticalCenter: parent.verticalCenter
          width: 16
          height: 16
          name: "terminal"
          tint: Theme.background
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          color: Theme.background
          font.family: "Inter"
          font.pixelSize: 14
          font.weight: Font.DemiBold
          text: qsTr("Update")
        }
      }

      background: Rectangle {
        radius: 8
        color: updateButton.enabled ? Theme.primary : Theme.border
      }

      HoverHandler {
        cursorShape: updateButton.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      }

      onClicked: Updates.runUpdate()
    }
  }

    Text {
      visible: Updates.updateCommand.length === 0
      width: parent.width
      wrapMode: Text.WordWrap
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      text: Updates.activeHelper === "" ? qsTr("Install %1 or set updates.update_command.").arg(Config.updatesAurHelper)
        : qsTr("No terminal found. Set updates.update_command.")
    }
  }
}
