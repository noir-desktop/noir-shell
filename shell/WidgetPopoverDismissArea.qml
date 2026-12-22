import QtQuick

// Catch clicks outside the popover, including empty desktop space.
MouseArea {
  id: root

  property Item excludedItem: null
  signal dismissed()

  acceptedButtons: Qt.AllButtons
  onClicked: root.dismissed()

  containmentMask: QtObject {
    function contains(point: point): bool {
      const popup = root.excludedItem;
      if (!popup || !popup.visible) {
        return true;
      }
      return !popup.contains(popup.mapFromItem(root, point));
    }
  }
}
