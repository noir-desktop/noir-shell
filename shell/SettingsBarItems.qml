import QtQuick

// Placeholder for the item board (Task 6 rebuilds this card): the old
// single/four list is gone, the new board edits bar.items.<edge>.<group>.
Item {
  id: root

  implicitHeight: note.height

  Text {
    id: note

    width: parent.width
    wrapMode: Text.WordWrap
    color: Theme.foreground
    font.pixelSize: 12
    text: qsTr("The item board arrives with the next task.")
    Accessible.name: text
  }
}
