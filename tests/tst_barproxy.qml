import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtTest
import "../shell" as Shell

TestCase {
  id: root
  name: "BarProxy"
  width: 800
  height: 36
  when: windowShown

  Window {
    id: testWin
    width: 800
    height: 36
    visible: true

    Item {
      id: fakeBar
    width: 800
    height: 36
    property bool vertical: false
    property int iconButtonWidth: 32
    property bool mediaAvailable: false
    property var itemPool: pool
    Item { id: pool; visible: false }

    function itemForId(id) {
      if (id === "launcher") return launcherItem;
      if (id === "media") return mediaItem;
      if (id === "clock") return clockItem;
      if (id === "settings") return settingsItem;
      return null;
    }

    readonly property var itemVisibilityMap: ({
      launcher: true,
      media: fakeBar.mediaAvailable,
      clock: true,
      settings: true
    })

    function itemVisible(id) {
      return Boolean(itemVisibilityMap[id]);
    }

    GridLayout {
      id: leftGroup
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      height: parent.height
      columns: 32
      columnSpacing: 5
      Repeater {
        model: ["launcher", "media"]
        Shell.BarGroupProxy {
          itemId: modelData
          barWindow: fakeBar
        }
      }
    }

    GridLayout {
      id: centerGroup
      anchors.centerIn: parent
      height: parent.height
      columns: 32
      Repeater {
        model: ["clock"]
        Shell.BarGroupProxy {
          itemId: modelData
          barWindow: fakeBar
        }
      }
    }

    GridLayout {
      id: rightGroup
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      height: parent.height
      columns: 32
      Repeater {
        model: ["settings"]
        Shell.BarGroupProxy {
          itemId: modelData
          barWindow: fakeBar
        }
      }
    }

    Rectangle { id: launcherItem; implicitWidth: 28; implicitHeight: 28 }
    Rectangle { id: mediaItem; implicitWidth: 100; implicitHeight: 28 }
    Rectangle { id: clockItem; implicitWidth: 80; implicitHeight: 28 }
    Rectangle { id: settingsItem; implicitWidth: 28; implicitHeight: 28 }
  }
  }

  function test_clock_cell_has_no_extra_margins() {
    wait(50);
    // Clock proxy cell must be exactly the item width: no extra Layout
    // margins, so its gaps match the icon-only items around it.
    compare(centerGroup.implicitWidth, 80);
  }

  function test_groups_position_items_and_recover_visibility() {
    wait(50);
    const clockPos = clockItem.mapToItem(fakeBar, 0, 0);
    const settingsPos = settingsItem.mapToItem(fakeBar, 0, 0);
    verify(clockPos.x > 300 && clockPos.x < 450, "clock should be centered, got " + clockPos.x);
    verify(settingsPos.x > 700, "settings should be at right edge, got " + settingsPos.x);

    verify(!mediaItem.visible);
    fakeBar.mediaAvailable = true;
    wait(50);
    verify(mediaItem.visible, "mediaItem should become visible when mediaAvailable turns true");
    verify(mediaItem.width > 0, "mediaItem should have non-zero width when visible");
  }
}
