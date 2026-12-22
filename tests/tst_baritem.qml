import QtQuick
import QtQuick.Window
import QtTest
import "../shell" as Shell

TestCase {
  id: root

  name: "BarItem"
  width: 100
  height: 100
  when: windowShown

  Window {
    id: testWin

    width: 100
    height: 100
    visible: true

    Shell.BarItem {
      id: iconOnlyItem

      width: 28
      height: 28
      iconName: "bell"
      text: ""
    }

    Shell.BarItem {
      id: labeledItem

      y: 36
      height: 28
      iconName: "bell"
      text: "14:08"
    }
  }

  function findIconWrapper(item) {
    // Walk contentItem children to find the 16x16 icon container.
    const queue = [item.contentItem];
    while (queue.length > 0) {
      const node = queue.shift();
      if (!node) continue;
      if (node !== item.contentItem && node.width === 16 && node.height === 16 && node.visible) {
        return node;
      }
      for (let i = 0; i < node.children.length; i++) {
        queue.push(node.children[i]);
      }
    }
    return null;
  }

  function test_hover_and_active_share_background() {
    mouseMove(testWin.contentItem, 90, 90);
    tryCompare(iconOnlyItem, "hovered", false);
    tryCompare(iconOnlyItem.background, "color", Qt.rgba(0, 0, 0, 0));
    mouseMove(iconOnlyItem, 14, 14);
    tryCompare(iconOnlyItem, "hovered", true);
    tryVerify(() => iconOnlyItem.background.color.a > 0);
    const hoverColor = iconOnlyItem.background.color;
    iconOnlyItem.active = true;
    mouseMove(testWin.contentItem, 90, 90);
    tryCompare(iconOnlyItem, "hovered", false);
    tryCompare(iconOnlyItem.background, "color", hoverColor);
    iconOnlyItem.active = false;
    tryCompare(iconOnlyItem.background, "color", Qt.rgba(0, 0, 0, 0));
  }

  SignalSpy {
    id: rightClickSpy
    target: iconOnlyItem
    signalName: "rightClicked"
  }

  function test_right_click_emits_signal() {
    rightClickSpy.clear();
    mouseClick(iconOnlyItem, 14, 14, Qt.RightButton);
    compare(rightClickSpy.count, 1);
  }

  function test_icon_only_item_centers_icon_in_square_cell() {
    waitForRendering(iconOnlyItem);
    const glyph = findIconWrapper(iconOnlyItem);
    verify(glyph !== null);

    const pos = glyph.mapToItem(iconOnlyItem, 0, 0);
    compare(pos.x, (iconOnlyItem.width - glyph.width) / 2);
    compare(pos.y, (iconOnlyItem.height - glyph.height) / 2);
  }

  function test_labeled_item_keeps_horizontal_padding() {
    waitForRendering(labeledItem);
    const glyph = findIconWrapper(labeledItem);
    verify(glyph !== null);

    const pos = glyph.mapToItem(labeledItem, 0, 0);
    compare(pos.x, labeledItem.leftPadding);
    compare(pos.y, (labeledItem.height - glyph.height) / 2);
  }
}
