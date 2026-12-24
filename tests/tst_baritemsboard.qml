import QtQuick
import QtTest
import "../shell" as Shell
import "../shell/lib/barlayout.js" as BarLayout

TestCase {
  name: "BarItemsBoard"

  width: 900
  height: 900
  when: windowShown

  Shell.BarItemsBoard {
    id: board

    width: 860
    boardLayout: BarLayout.normalizeBarItems(undefined, { layout: "single", singleEdge: "bottom" })
    hiddenIds: ["wifi"]
    edgeModes: ({ top: "hidden", bottom: "visible", left: "hidden", right: "hidden" })
  }

  SignalSpy {
    id: entriesSpy
    target: board
    signalName: "writeEntries"
  }

  SignalSpy {
    id: hiddenSpy
    target: board
    signalName: "writeHidden"
  }

  function chip(name) {
    return findChild(board, name);
  }

  function test_zone_chips_per_edge_and_group() {
    verify(chip("chip-bottom-leading-launcher"));
    verify(chip("chip-bottom-leading-workspaces"));
    verify(chip("chip-bottom-center-clock"));
    verify(!chip("chip-top-leading-launcher"));
    verify(!chip("chip-left-leading-media"));
    verify(chip("chip-bottom-trailing-tray"));
  }

  function test_tray_shows_exactly_hidden_ids() {
    verify(chip("chip-tray-wifi"));
    verify(!chip("chip-bottom-trailing-wifi"));
    verify(!chip("chip-tray-clock"));
  }

  function focusedButton(itemId) {
    const button = findChild(board, "chipbtn-" + itemId);
    verify(button, "button for " + itemId);
    button.focus = true;
    verify(button.activeFocus, "focus for " + itemId);
    return button;
  }

  function test_keyboard_step_emits_step_item_entries() {
    entriesSpy.clear();
    focusedButton("clock");
    keyClick(Qt.Key_Right, Qt.AltModifier);
    compare(entriesSpy.count, 1);
    const entries = entriesSpy.signalArguments[0][0];
    const trailing = entries.filter(entry => entry.path[2] === "bottom" && entry.path[3] === "trailing")[0];
    verify(trailing.value.indexOf("clock") !== -1);
    const center = entries.filter(entry => entry.path[2] === "bottom" && entry.path[3] === "center")[0];
    verify(center.value.indexOf("clock") === -1);
  }

  function test_delete_emits_hidden_list_with_id() {
    hiddenSpy.clear();
    focusedButton("tray");
    keyClick(Qt.Key_Delete);
    compare(hiddenSpy.count, 1);
    const hidden = hiddenSpy.signalArguments[0][0];
    verify(hidden.indexOf("tray") !== -1);
    verify(hidden.indexOf("wifi") !== -1);
  }

  function test_enter_on_hidden_chip_restores_it() {
    hiddenSpy.clear();
    focusedButton("wifi");
    keyClick(Qt.Key_Return);
    compare(hiddenSpy.count, 1);
    compare(hiddenSpy.signalArguments[0][0], []);
  }

  function test_zone_index_at_for_drop_position() {
    const rects = [{ x: 0, y: 0, width: 28, height: 28 }, { x: 33, y: 0, width: 28, height: 28 }];
    compare(BarLayout.zoneIndexAt(rects, 20, 14, false), 1);
    compare(BarLayout.zoneIndexAt(rects, 100, 14, false), 2);
  }
}
