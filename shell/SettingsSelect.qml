pragma ComponentBehavior: Bound

import QtQuick
import "ui" as Ui

// Local select with an inline list. The closed pill is 28 px high; the open
// list pushes the rows below it down instead of overlaying them. noir-ui has
// no select, and a Popup is a second window on a layer-shell surface.
Item {
  id: root

  property var model: []
  property string currentValue: ""
  property string accessibleName: ""
  signal activated(string value)

  property bool open: false
  property int highlight: -1

  implicitWidth: 200
  width: implicitWidth
  height: pill.height + list.height

  function currentIndex(): int {
    for (let i = 0; i < root.model.length; i++) {
      if (root.model[i] && root.model[i].name === root.currentValue) {
        return i;
      }
    }
    return -1;
  }

  function toggle(): void {
    if (root.open) {
      root.open = false;
      return;
    }
    root.highlight = root.currentIndex();
    root.open = true;
  }

  function moveHighlight(delta: int): void {
    const count = root.model.length;
    if (count === 0) {
      return;
    }
    let next = root.highlight;
    if (next < 0 || next >= count) {
      next = delta > 0 ? 0 : count - 1;
    } else {
      next = (((next + delta) % count) + count) % count;
    }
    root.highlight = next;
  }

  function pick(index: int): void {
    root.open = false;
    if (index < 0 || index >= root.model.length) {
      return;
    }
    const name = root.model[index].name;
    pill.forceActiveFocus();
    root.activated(name);
  }

  Item {
    id: pill

    width: root.width
    height: 28
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.ComboBox
    Accessible.name: root.accessibleName
    Accessible.description: root.currentValue

    Rectangle {
      anchors.fill: parent
      radius: 999
      color: Theme.elevated
      border.width: 1
      border.color: Theme.border
    }

    Rectangle {
      anchors.fill: parent
      radius: 999
      color: "transparent"
      border.width: 2
      border.color: Theme.primary
      visible: pill.activeFocus
    }

    Text {
      anchors.left: parent.left
      anchors.leftMargin: 14
      anchors.right: chevron.left
      anchors.rightMargin: 8
      anchors.verticalCenter: parent.verticalCenter
      color: Theme.foreground
      font.family: "Inter"
      font.pixelSize: 13
      text: root.currentValue
      elide: Text.ElideRight
    }

    Ui.Icon {
      id: chevron

      anchors.right: parent.right
      anchors.rightMargin: 14
      anchors.verticalCenter: parent.verticalCenter
      width: 14
      height: 14
      name: "chevron-down"
      tint: Theme.foreground
    }

    TapHandler {
      onTapped: root.toggle()
    }

    HoverHandler {
      cursorShape: Qt.PointingHandCursor
    }

    Keys.onPressed: event => {
      if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return || event.key === Qt.Key_Space) {
        event.accepted = true;
        if (root.open) {
          root.pick(root.highlight);
        } else {
          root.toggle();
        }
      } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
        if (root.open) {
          event.accepted = true;
          root.moveHighlight(event.key === Qt.Key_Down ? 1 : -1);
        }
      } else if (event.key === Qt.Key_Escape) {
        if (root.open) {
          event.accepted = true;
          root.open = false;
        }
      }
    }
  }

  Column {
    id: list

    y: pill.height
    width: root.width
    height: root.open ? root.model.length * 32 : 0
    visible: height > 0
    clip: true
    spacing: 2

    Behavior on height {
      enabled: Motion.speed("popover") !== 0
      NumberAnimation {
        duration: Motion.duration(Motion.fadeMs, "popover")
      }
    }

    Repeater {
      model: root.model

      Item {
        id: entry

        required property var modelData
        required property int index

        readonly property bool isCurrent: modelData && modelData.name === root.currentValue
        readonly property bool isHighlighted: index === root.highlight

        width: list.width
        height: 30

        Rectangle {
          anchors.fill: parent
          radius: 8
          color: entry.isCurrent ? Qt.alpha(Theme.primary, 0.15) : Theme.elevated
          border.width: entry.isHighlighted ? 1 : 0
          border.color: Theme.border
        }

        Text {
          anchors.left: parent.left
          anchors.leftMargin: 12
          anchors.right: marker.left
          anchors.rightMargin: 4
          anchors.verticalCenter: parent.verticalCenter
          color: entry.isCurrent ? Theme.primary : Theme.foreground
          font.family: "Inter"
          font.pixelSize: 13
          font.weight: entry.isCurrent ? Font.DemiBold : Font.Normal
          text: entry.modelData ? entry.modelData.name : ""
          elide: Text.ElideRight
        }

        Text {
          id: marker

          anchors.right: parent.right
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          visible: entry.modelData && entry.modelData.source === "user"
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 11
          text: "user"
        }

        TapHandler {
          onTapped: root.pick(entry.index)
        }

        HoverHandler {
          cursorShape: Qt.PointingHandCursor
          onHoveredChanged: {
            if (hovered) {
              root.highlight = entry.index;
            }
          }
        }
      }
    }
  }
}
