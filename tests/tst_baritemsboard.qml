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

  // Chips show only the icon, like the real bar; the name stays on the
  // accessible name and the hover tooltip.
  function test_chips_are_icon_only_with_a_name() {
    const ids = ["chip-bottom-leading-launcher", "chip-bottom-center-clock", "chip-tray-wifi"];
    for (let i = 0; i < ids.length; i++) {
      const c = chip(ids[i]);
      verify(c, ids[i]);
      verify(c.iconOnly, ids[i] + " is icon only");
      verify(c.label !== "", ids[i] + " keeps its label");
    }
    const button = findChild(board, "chipbtn-launcher");
    compare(button.label, "");
    verify(button.Accessible.name !== "");
  }

  // The drag moves the real button; when it ends (dropped on a zone, on the
  // tray or on nothing) the button returns to its slot, so a chip can only
  // live in a zone of a bar (leading, center or trailing) or in the tray.
  function test_chip_returns_to_its_slot_when_the_drag_ends() {
    const item = chip("chip-bottom-leading-launcher");
    const button = findChild(board, "chipbtn-launcher");
    verify(item && button);
    button.x = 40;
    button.y = -120;
    item.dragEnded();
    tryCompare(button, "x", 0);
    tryCompare(button, "y", 0);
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

  Shell.BarItemsBoard {
    id: crowded

    width: 860
    boardLayout: ({
      top: { leading: ["launcher", "workspaces", "media", "clock", "tray"], center: ["wifi"], trailing: ["audio", "bluetooth", "settings", "session"] },
      bottom: { leading: [], center: [], trailing: [] },
      left: { leading: [], center: [], trailing: [] },
      right: { leading: [], center: [], trailing: [] }
    })
    hiddenIds: []
    edgeModes: ({ top: "visible", bottom: "hidden", left: "hidden", right: "hidden" })
  }

  // Side strips stay 72 px wide and the Hidden tray takes the rest; a
  // crowded Top strip wraps its chips instead of running past its zone.
  function test_strips_keep_their_width_and_chips_stay_in_their_zone() {
    const left = findChild(crowded, "strip-left");
    const right = findChild(crowded, "strip-right");
    const tray = findChild(crowded, "tray");
    verify(left && right && tray);
    compare(left.width, Math.max(36, crowded.thickness("left")));
    compare(right.width, Math.max(36, crowded.thickness("right")));
    verify(tray.width > 300, "tray width " + tray.width);
    const ids = ["launcher", "workspaces", "media", "clock", "tray"];
    const zone = findChild(crowded, "zone-top-leading");
    verify(zone);
    for (let i = 0; i < ids.length; i++) {
      const chip = findChild(crowded, "chip-top-leading-" + ids[i]);
      verify(chip, ids[i]);
      const end = chip.mapToItem(zone, chip.width, 0).x;
      verify(end <= zone.width, ids[i] + " ends at " + end + " in a zone " + zone.width + " wide");
    }
    // A strip is as thick as the configured bar while its chips fit in one row.
    compare(Math.round(zone.height), Math.round(crowded.thickness("top")));
    // Like the real bar: leading at the start, center centered, trailing at the end.
    const first = findChild(crowded, "chip-top-leading-launcher");
    verify(first.mapToItem(zone, 0, 0).x <= 8, "leading starts at the zone start");
    const centerZone = findChild(crowded, "zone-top-center");
    const only = findChild(crowded, "chip-top-center-wifi");
    const mid = only.mapToItem(centerZone, only.width / 2, 0).x;
    verify(Math.abs(mid - centerZone.width / 2) <= 2, "center chip at " + mid + " of " + centerZone.width);
    const trailZone = findChild(crowded, "zone-top-trailing");
    const last = findChild(crowded, "chip-top-trailing-session");
    const lastEnd = last.mapToItem(trailZone, last.width, 0).x;
    verify(trailZone.width - lastEnd <= 8, "trailing ends at the zone end, " + lastEnd + " of " + trailZone.width);
    const a = findChild(crowded, "zone-top-leading");
    const b = findChild(crowded, "zone-top-center");
    verify(Math.abs(a.width - b.width) <= 1, "zones are " + a.width + " and " + b.width + " wide");
  }
}
