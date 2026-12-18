import QtQuick
import QtQuick.Controls as Controls
import "lib/barlayout.js" as BarLayout
import "lib/frame.js" as FrameLogic
import "ui" as Ui

// Bar items card on the Settings Bar page: lets the user reorder items within
// each group, move items across groups or bars (in four-bar mode), and reset
// to the default layout.
Item {
  id: root

  property string selectedEdge: "top"

  readonly property string layoutMode: FrameLogic.effectiveLayout(Config.frameStyle, Config.barLayout)
  readonly property bool fourBar: layoutMode === "four"
  readonly property var activeGroups: {
    if (fourBar) {
      return PluginHost.barItemsFour[selectedEdge] || { leading: [], center: [], trailing: [] };
    }
    return PluginHost.barItemsSingle || { leading: [], center: [], trailing: [] };
  }

  width: parent.width
  implicitHeight: card.implicitHeight

  function itemLabel(itemId: string): string {
    const entry = PluginHost.entryFor(itemId);
    return entry ? entry.name : BarLayout.itemLabel(itemId);
  }

  function saveSingle(nextSingle: var): void {
    Config.setKeys(BarLayout.configEntriesForSingle(nextSingle));
  }

  function saveFour(nextFour: var): void {
    Config.setKeys(BarLayout.configEntriesForFour(nextFour));
  }

  function stepItem(itemId: string, delta: int): void {
    if (fourBar) {
      saveFour(BarLayout.stepItemFour(PluginHost.barItemsFour, selectedEdge, itemId, delta));
    } else {
      saveSingle(BarLayout.stepItemSingle(PluginHost.barItemsSingle, itemId, delta));
    }
  }

  function moveToGroup(itemId: string, targetGroup: string): void {
    if (fourBar) {
      const targetLen = ((PluginHost.barItemsFour[selectedEdge] || {})[targetGroup] || []).length;
      saveFour(BarLayout.moveItemFour(PluginHost.barItemsFour, itemId, selectedEdge, targetGroup, targetLen));
    } else {
      const targetLen = (PluginHost.barItemsSingle[targetGroup] || []).length;
      saveSingle(BarLayout.moveItemSingle(PluginHost.barItemsSingle, itemId, targetGroup, targetLen));
    }
  }

  function moveToEdge(itemId: string, currentGroup: string, targetEdge: string): void {
    if (!fourBar || targetEdge === selectedEdge) {
      return;
    }
    const targetLen = ((PluginHost.barItemsFour[targetEdge] || {})[currentGroup] || []).length;
    saveFour(BarLayout.moveItemFour(PluginHost.barItemsFour, itemId, targetEdge, currentGroup, targetLen));
  }

  function isHidden(itemId: string): bool {
    return (Config.barHiddenItems || []).indexOf(itemId) !== -1;
  }

  function toggleHidden(itemId: string): void {
    Config.setKey(["bar", "hidden_items"], BarLayout.toggleHiddenItem(Config.barHiddenItems, itemId));
  }

  function resetLayout(): void {
    const entries = fourBar
      ? BarLayout.configEntriesForFour(BarLayout.defaultFourLayout())
      : BarLayout.configEntriesForSingle(BarLayout.defaultSingleLayout());
    entries.push({ path: ["bar", "hidden_items"], value: [] });
    Config.setKeys(entries);
  }

  component MiniPill: Controls.AbstractButton {
    id: pill

    required property string labelText
    required property string accessibleLabel
    property bool selected: false
    property bool controlEnabled: true
    property int minWidth: 26

    implicitWidth: Math.max(minWidth, pillLabel.implicitWidth + 12)
    implicitHeight: 24
    enabled: controlEnabled
    opacity: controlEnabled ? 1 : 0.35
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.Button
    Accessible.name: accessibleLabel
    Accessible.checked: selected

    HoverHandler {
      cursorShape: pill.controlEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    Keys.onPressed: event => {
      if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
        pill.clicked();
        event.accepted = true;
      }
    }

    background: Rectangle {
      radius: Ui.Tokens.radiusPill
      color: pill.selected
        ? Qt.alpha(Theme.primary, 0.16)
        : (pill.hovered ? Theme.elevated : Theme.surface)
      border.width: pill.visualFocus ? 2 : 1
      border.color: pill.visualFocus ? Theme.primary : (pill.selected ? Theme.primary : Theme.border)
    }

    contentItem: Text {
      id: pillLabel

      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      color: pill.selected ? Theme.primary : Theme.foreground
      font.family: "Inter"
      font.pixelSize: 11
      font.weight: pill.selected ? Font.DemiBold : Font.Normal
      text: pill.labelText
    }
  }

  component StepIconButton: Controls.AbstractButton {
    id: stepBtn

    required property string iconName
    required property string accessibleLabel
    property bool controlEnabled: true
    property bool active: false

    implicitWidth: 24
    implicitHeight: 24
    enabled: controlEnabled
    opacity: controlEnabled ? 1 : 0.3
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.Button
    Accessible.name: accessibleLabel
    Accessible.checked: active

    HoverHandler {
      cursorShape: stepBtn.controlEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    Keys.onPressed: event => {
      if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
        stepBtn.clicked();
        event.accepted = true;
      }
    }

    background: Rectangle {
      radius: 6
      color: stepBtn.active
        ? Qt.alpha(Theme.primary, 0.16)
        : (stepBtn.hovered && stepBtn.controlEnabled ? Theme.elevated : "transparent")
      border.width: stepBtn.visualFocus ? 2 : 1
      border.color: (stepBtn.visualFocus || stepBtn.active) ? Theme.primary : Theme.border
    }

    contentItem: Item {
      Ui.Icon {
        anchors.centerIn: parent
        width: 14
        height: 14
        name: stepBtn.iconName
        tint: stepBtn.active ? Theme.primary : Theme.foreground
      }
    }
  }

  SettingsCard {
    id: card

    width: parent.width
    title: qsTr("Items")

    Item {
      width: parent.width
      height: Math.max(30, descText.implicitHeight)

      Text {
        id: descText

        anchors.left: parent.left
        anchors.right: resetBtn.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        wrapMode: Text.WordWrap
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 12
        text: qsTr("Reorder items or hold Super and drag directly on a bar")
      }

      Controls.AbstractButton {
        id: resetBtn

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: resetRow.implicitWidth + 16
        implicitHeight: 26
        focusPolicy: Qt.StrongFocus
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Reset bar items")
        onClicked: root.resetLayout()

        HoverHandler {
          cursorShape: Qt.PointingHandCursor
        }

        Keys.onPressed: event => {
          if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            resetBtn.clicked();
            event.accepted = true;
          }
        }

        background: Rectangle {
          radius: Ui.Tokens.radiusPill
          color: resetBtn.hovered ? Theme.elevated : Theme.surface
          border.width: resetBtn.visualFocus ? 2 : 1
          border.color: resetBtn.visualFocus ? Theme.primary : Theme.border
        }

        contentItem: Row {
          id: resetRow

          anchors.centerIn: parent
          spacing: 6

          Ui.Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: 12
            height: 12
            name: "rotate-cw"
            tint: Theme.foreground
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.foreground
            font.family: "Inter"
            font.pixelSize: 12
            text: qsTr("Reset")
          }
        }
      }
    }

    Row {
      visible: root.fourBar
      spacing: 6

      Repeater {
        model: [
          { value: "top", label: qsTr("Top") },
          { value: "bottom", label: qsTr("Bottom") },
          { value: "left", label: qsTr("Left") },
          { value: "right", label: qsTr("Right") }
        ]

        MiniPill {
          required property var modelData

          minWidth: 52
          labelText: modelData.label
          accessibleLabel: qsTr("Edit %1 bar").arg(modelData.label)
          selected: root.selectedEdge === modelData.value
          onClicked: root.selectedEdge = modelData.value
        }
      }
    }

    Repeater {
      model: [
        { key: "leading", label: qsTr("Leading") },
        { key: "center", label: qsTr("Center") },
        { key: "trailing", label: qsTr("Trailing") }
      ]

      Column {
        id: groupSection

        required property var modelData
        readonly property var itemsList: (root.activeGroups[modelData.key] || []).filter(id => !id.startsWith("local.") || !!PluginHost.entryFor(id))

        width: parent.width
        spacing: 4

        Text {
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 11
          font.weight: Font.DemiBold
          text: groupSection.modelData.label
        }

        Text {
          visible: groupSection.itemsList.length === 0
          color: Theme.mutedForeground
          font.family: "Inter"
          font.pixelSize: 12
          text: qsTr("No items")
          leftPadding: 8
        }

        Repeater {
          model: groupSection.itemsList

          Rectangle {
            id: itemRow

            required property string modelData
            required property int index
            readonly property bool itemHidden: root.isHidden(modelData)

            width: parent.width
            height: 36
            radius: 6
            color: Theme.surface
            border.width: 1
            border.color: Theme.border

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 10
              anchors.right: controlsRow.left
              anchors.rightMargin: 8
              anchors.verticalCenter: parent.verticalCenter
              elide: Text.ElideRight
              opacity: itemRow.itemHidden ? 0.45 : 1
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 13
              textFormat: Text.PlainText
              text: root.itemLabel(itemRow.modelData)
            }

            Row {
              id: controlsRow

              anchors.right: parent.right
              anchors.rightMargin: 8
              anchors.verticalCenter: parent.verticalCenter
              spacing: 4

              Row {
                visible: root.fourBar
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Repeater {
                  model: [
                    { edge: "top", short: "T", name: qsTr("Top") },
                    { edge: "bottom", short: "B", name: qsTr("Bottom") },
                    { edge: "left", short: "L", name: qsTr("Left") },
                    { edge: "right", short: "R", name: qsTr("Right") }
                  ]

                  MiniPill {
                    required property var modelData

                    minWidth: 22
                    labelText: modelData.short
                    accessibleLabel: qsTr("Move %1 to %2 bar").arg(root.itemLabel(itemRow.modelData)).arg(modelData.name)
                    selected: root.selectedEdge === modelData.edge
                    onClicked: root.moveToEdge(itemRow.modelData, groupSection.modelData.key, modelData.edge)
                  }
                }
              }

              Rectangle {
                visible: root.fourBar
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 16
                color: Theme.border
              }

              Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Repeater {
                  model: [
                    { key: "leading", short: "L", name: qsTr("Leading") },
                    { key: "center", short: "C", name: qsTr("Center") },
                    { key: "trailing", short: "T", name: qsTr("Trailing") }
                  ]

                  MiniPill {
                    required property var modelData

                    minWidth: 22
                    labelText: modelData.short
                    accessibleLabel: qsTr("Move %1 to %2 group").arg(root.itemLabel(itemRow.modelData)).arg(modelData.name)
                    selected: groupSection.modelData.key === modelData.key
                    onClicked: {
                      if (groupSection.modelData.key !== modelData.key) {
                        root.moveToGroup(itemRow.modelData, modelData.key);
                      }
                    }
                  }
                }
              }

              StepIconButton {
                anchors.verticalCenter: parent.verticalCenter
                iconName: "chevron-up"
                controlEnabled: itemRow.index > 0
                accessibleLabel: qsTr("Move %1 earlier").arg(root.itemLabel(itemRow.modelData))
                onClicked: root.stepItem(itemRow.modelData, -1)
              }

              StepIconButton {
                anchors.verticalCenter: parent.verticalCenter
                iconName: "chevron-down"
                controlEnabled: itemRow.index < groupSection.itemsList.length - 1
                accessibleLabel: qsTr("Move %1 later").arg(root.itemLabel(itemRow.modelData))
                onClicked: root.stepItem(itemRow.modelData, 1)
              }

              StepIconButton {
                anchors.verticalCenter: parent.verticalCenter
                iconName: "eye-off"
                active: itemRow.itemHidden
                accessibleLabel: itemRow.itemHidden
                  ? qsTr("Show %1").arg(root.itemLabel(itemRow.modelData))
                  : qsTr("Hide %1").arg(root.itemLabel(itemRow.modelData))
                onClicked: root.toggleHidden(itemRow.modelData)
              }
            }
          }
        }
      }
    }
  }
}
