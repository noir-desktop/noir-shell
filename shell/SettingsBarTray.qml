import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Services.SystemTray
import "lib/tray.js" as TrayLogic
import "ui" as Ui

// Tray card on the Settings Bar page: the two tray toggles, the caption
// and one 40 px row per known tray item with a pin button.
Item {
  id: root

  width: parent.width
  implicitHeight: card.implicitHeight

  readonly property string home: Quickshell.env("HOME") || ""
  readonly property var liveItems: SystemTray.items ? SystemTray.items.values : []
  readonly property var knownItems: {
    const seen = {};
    const rows = [];
    for (let i = 0; i < root.liveItems.length; i++) {
      const item = root.liveItems[i];
      const id = TrayLogic.sanitizeId(item.id);
      if (id === "" || seen[id]) {
        continue;
      }
      seen[id] = true;
      rows.push({
        id: id,
        label: TrayLogic.tooltipText({ id: item.id, title: item.title, tooltipTitle: item.tooltipTitle }),
        icon: TrayLogic.iconSource(item.icon, root.home)
      });
    }
    return rows;
  }
  readonly property var pinned: Config.barTrayPinned || []

  function isPinned(id: string): bool {
    return root.pinned.indexOf(id) !== -1;
  }

  function togglePin(id: string): void {
    const clean = TrayLogic.sanitizeId(id);
    if (clean === "") {
      return;
    }
    const next = (root.pinned || []).slice();
    const at = next.indexOf(clean);
    if (at >= 0) {
      next.splice(at, 1);
    } else {
      next.push(clean);
    }
    Config.setKey(["bar", "tray_pinned"], next);
  }

  SettingsCard {
    id: card

    width: parent.width
    title: qsTr("Tray")

    Item {
      width: parent.width
      height: 38

      Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 14
        text: qsTr("Show tray")
      }

      Ui.Toggle {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        checked: Config.barTray
        Accessible.name: qsTr("Show tray")
        onToggled: Config.setKey(["bar", "tray"], checked)
      }
    }

    Item {
      width: parent.width
      height: 38

      Text {
        anchors.left: parent.left
        anchors.right: hideToggle.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.foreground
        font.family: "Inter"
        font.pixelSize: 14
        text: qsTr("Hide the rest behind the chevron")
        elide: Text.ElideRight
      }

      Ui.Toggle {
        id: hideToggle

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        checked: Config.barTrayHideRest
        enabled: Config.barTray
        Accessible.name: qsTr("Hide the rest behind the chevron")
        onToggled: Config.setKey(["bar", "tray_hide_rest"], checked)
      }
    }

    Text {
      width: parent.width
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      font.weight: Font.Medium
      text: qsTr("Pinned icons")
    }

    Column {
      width: parent.width
      spacing: 4
      opacity: Config.barTray ? 1 : 0.5

      Text {
        visible: root.knownItems.length === 0
        width: parent.width
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("No tray apps running")
      }

      Repeater {
        model: root.knownItems

        Item {
          required property var modelData

          readonly property bool pinned: root.isPinned(modelData.id)

          width: parent.width
          height: 40

          Item {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 24
            height: 24

            Image {
              anchors.centerIn: parent
              width: 18
              height: 18
              fillMode: Image.PreserveAspectFit
              source: modelData.icon || ""
            }

            Ui.Icon {
              anchors.centerIn: parent
              width: 18
              height: 18
              visible: modelData.icon === ""
              name: "app-window"
              tint: Theme.foreground
            }
          }

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 32
            anchors.right: pinButton.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 14
            text: modelData.label
            elide: Text.ElideRight
            textFormat: Text.PlainText
          }

          Controls.AbstractButton {
            id: pinButton

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 28
            height: 28
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            enabled: Config.barTray
            Accessible.role: Accessible.Button
            Accessible.name: (pinned ? qsTr("Unpin ") : qsTr("Pin ")) + modelData.label

            Keys.onPressed: event => {
              if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                pinButton.clicked();
                event.accepted = true;
              }
            }

            Ui.Icon {
              anchors.centerIn: parent
              width: 18
              height: 18
              name: "pin"
              tint: pinned ? Theme.primary : Theme.mutedForeground
            }

            background: Rectangle {
              radius: 6
              color: pinButton.down
                ? Theme.border
                : pinButton.hovered ? Theme.elevated : "transparent"
              border.width: pinButton.visualFocus ? 2 : 0
              border.color: Theme.primary
            }

            HoverHandler {
              cursorShape: Qt.PointingHandCursor
            }

            onClicked: root.togglePin(modelData.id)
          }
        }
      }
    }
  }
}
