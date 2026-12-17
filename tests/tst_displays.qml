import QtQuick
import QtTest
import "../shell/lib/displays.js" as Displays

// Unit tests for the floating display-arrangement editor helpers.
// No compositor needed: parseOutputs consumes one `umbriel subscribe
// outputs` JSON line, the draft functions shape the editor canvas.
TestCase {
  name: "DisplaysLogic"

  readonly property string sampleLine: JSON.stringify({
    event: "outputs",
    data: [
      { name: "DP-1", config_name: "Microstep MSI G272 0x00000216",
        logical_size: { width: 1920, height: 1080 }, position: { x: 0, y: 0 } },
      { name: "HDMI-A-1", config_name: "LG Electronics LG HDR WFHD 0x0004641A",
        logical_size: { width: 2560, height: 1080 }, position: { x: 1920, y: 0 } }
    ]
  })

  function test_parse_outputs_reads_entries() {
    const entries = Displays.parseOutputs(sampleLine);
    compare(entries.length, 2);
    compare(entries[0].name, "DP-1");
    compare(entries[0].configName, "Microstep MSI G272 0x00000216");
    compare(entries[0].width, 1920);
    compare(entries[0].height, 1080);
    compare(entries[0].x, 0);
    compare(entries[0].y, 0);
    compare(entries[1].name, "HDMI-A-1");
    compare(entries[1].x, 1920);
    compare(entries[1].y, 0);
  }

  function test_parse_outputs_rejects_malformed_input() {
    compare(Displays.parseOutputs(""), []);
    compare(Displays.parseOutputs("not json"), []);
    compare(Displays.parseOutputs(JSON.stringify({ event: "workspaces", data: [] })), []);
    compare(Displays.parseOutputs(JSON.stringify({ event: "outputs" })), []);
    compare(Displays.parseOutputs(JSON.stringify({ event: "outputs", data: {} })), []);
    compare(Displays.parseOutputs(JSON.stringify({ event: "outputs", data: [
      { name: "", config_name: "X", logical_size: { width: 1, height: 1 }, position: { x: 0, y: 0 } },
      { name: "DP-1", logical_size: { width: 1, height: 1 }, position: { x: 0, y: 0 } },
      { name: "DP-2", config_name: "Y", logical_size: { width: 0, height: 1 }, position: { x: 0, y: 0 } }
    ] })), []);
  }

  function test_build_draft_copies_entries() {
    const entries = Displays.parseOutputs(sampleLine);
    const draft = Displays.buildDraft(entries);
    compare(draft.length, 2);
    draft[0].x = 999;
    compare(entries[0].x, 0);
  }

  function test_layout_bounds_covers_all_entries() {
    const bounds = Displays.layoutBounds(Displays.parseOutputs(sampleLine));
    compare(bounds.x, 0);
    compare(bounds.y, 0);
    compare(bounds.width, 4480);
    compare(bounds.height, 1080);
  }

  function test_layout_bounds_rejects_empty_input() {
    compare(Displays.layoutBounds([]), null);
    compare(Displays.layoutBounds(null), null);
  }

  function test_fit_scale_preserves_aspect() {
    compare(Displays.fitScale({ x: 0, y: 0, width: 4480, height: 1080 }, 896, 540), 0.2);
    compare(Displays.fitScale({ x: 0, y: 0, width: 1920, height: 1080 }, 960, 270), 0.25);
    compare(Displays.fitScale(null, 800, 600), 0);
    compare(Displays.fitScale({ x: 0, y: 0, width: 0, height: 1080 }, 800, 600), 0);
    compare(Displays.fitScale({ x: 0, y: 0, width: 1920, height: 1080 }, 0, 600), 0);
  }

  function test_move_entry_shifts_named_output_without_snapping() {
    const draft = [
      { name: "A", configName: "a", x: 0, y: 0, width: 1920, height: 1080 },
      { name: "B", configName: "b", x: 1930, y: 0, width: 1920, height: 1080 }
    ];
    const moved = Displays.moveEntry(draft, "B", -5, 4);
    compare(moved[1].x, 1925);
    compare(moved[1].y, 4);
    compare(moved[0].x, 0);
    compare(draft[1].x, 1930);
  }

  function test_move_entry_clamps_to_umbriel_limits() {
    const draft = Displays.buildDraft(Displays.parseOutputs(sampleLine));
    const moved = Displays.moveEntry(draft, "DP-1", -200000, 300000);
    compare(moved[0].x, -100000);
    compare(moved[0].y, 100000);
    const kept = Displays.moveEntry(draft, "unknown", 10, 10);
    compare(kept.length, 2);
    compare(kept[0].x, 0);
  }

  function test_set_entry_pos_moves_output() {
    const draft = Displays.buildDraft(Displays.parseOutputs(sampleLine));
    const moved = Displays.setEntryPos(draft, "DP-1", 2560, 1080);
    compare(moved[0].x, 2560);
    compare(moved[0].y, 1080);
    compare(draft[0].x, 0);
  }

  function test_overlap_detects_shared_area_only() {
    const overlapping = [
      { name: "A", configName: "a", x: 0, y: 0, width: 100, height: 100 },
      { name: "B", configName: "b", x: 50, y: 50, width: 100, height: 100 }
    ];
    verify(Displays.hasOverlap(overlapping));
    const touching = [
      { name: "A", configName: "a", x: 0, y: 0, width: 100, height: 100 },
      { name: "B", configName: "b", x: 100, y: 0, width: 100, height: 100 }
    ];
    verify(!Displays.hasOverlap(touching));
    const single = [{ name: "A", configName: "a", x: 0, y: 0, width: 100, height: 100 }];
    verify(!Displays.hasOverlap(single));
    verify(!Displays.hasOverlap([]));
  }

  function test_connected_requires_shared_edges() {
    const sideBySide = [
      { name: "A", configName: "a", x: 0, y: 0, width: 1920, height: 1080 },
      { name: "B", configName: "b", x: 1920, y: 0, width: 2560, height: 1080 }
    ];
    verify(Displays.isConnected(sideBySide));
    const stacked = [
      { name: "A", configName: "a", x: 0, y: 0, width: 100, height: 100 },
      { name: "B", configName: "b", x: 0, y: 100, width: 100, height: 100 }
    ];
    verify(Displays.isConnected(stacked));
    const detached = [
      { name: "A", configName: "a", x: 0, y: 0, width: 100, height: 100 },
      { name: "B", configName: "b", x: 200, y: 0, width: 100, height: 100 }
    ];
    verify(!Displays.isConnected(detached));
    const cornerOnly = [
      { name: "A", configName: "a", x: 0, y: 0, width: 100, height: 100 },
      { name: "B", configName: "b", x: 100, y: 100, width: 100, height: 100 }
    ];
    verify(!Displays.isConnected(cornerOnly));
    const single = [{ name: "A", configName: "a", x: 0, y: 0, width: 100, height: 100 }];
    verify(Displays.isConnected(single));
    verify(Displays.isConnected([]));
  }

  function test_validate_names_the_blocker() {
    const good = [
      { name: "A", configName: "a", x: 0, y: 0, width: 100, height: 100 },
      { name: "B", configName: "b", x: 100, y: 0, width: 100, height: 100 }
    ];
    const okResult = Displays.validate(good);
    verify(okResult.ok);
    compare(okResult.reason, "");
    const badOverlap = [
      { name: "A", configName: "a", x: 0, y: 0, width: 100, height: 100 },
      { name: "B", configName: "b", x: 50, y: 50, width: 100, height: 100 }
    ];
    const overlapResult = Displays.validate(badOverlap);
    verify(!overlapResult.ok);
    compare(overlapResult.reason, "overlap");
    const gapped = [
      { name: "A", configName: "a", x: 0, y: 0, width: 100, height: 100 },
      { name: "B", configName: "b", x: 500, y: 0, width: 100, height: 100 }
    ];
    const gapResult = Displays.validate(gapped);
    verify(!gapResult.ok);
    compare(gapResult.reason, "gap");
  }

  function test_wlr_randr_args_builds_transaction() {
    const changed = [
      { name: "HDMI-A-1", configName: "LG", x: 1920, y: 0, width: 2560, height: 1080 },
      { name: "DP-1", configName: "MSI", x: 0, y: 0, width: 1920, height: 1080 }
    ];
    const dry = Displays.wlrRandrArgs(changed, true);
    compare(dry, ["wlr-randr", "--dryrun", "--output", "DP-1", "--pos", "0,0", "--output", "HDMI-A-1", "--pos", "1920,0"]);
    const live = Displays.wlrRandrArgs(changed, false);
    compare(live, ["wlr-randr", "--output", "DP-1", "--pos", "0,0", "--output", "HDMI-A-1", "--pos", "1920,0"]);
    compare(Displays.wlrRandrArgs([], true), []);
    compare(Displays.wlrRandrArgs([{ name: "bad name!", x: 0, y: 0 }], false), []);
  }

  function test_snapshots_equivalent_ignores_focus_and_detects_topology() {
    const a = Displays.parseOutputs(JSON.stringify({
      event: "outputs",
      data: [
        { name: "DP-1", config_name: "MSI", serial: "1", scale: 1, transform: "normal", powered: true, enabled: true, focused: true,
          logical_size: { width: 1920, height: 1080 }, position: { x: 0, y: 0 } }
      ]
    }));
    const b = Displays.parseOutputs(JSON.stringify({
      event: "outputs",
      data: [
        { name: "DP-1", config_name: "MSI", serial: "1", scale: 1, transform: "normal", powered: true, enabled: true, focused: false,
          logical_size: { width: 1920, height: 1080 }, position: { x: 0, y: 0 } }
      ]
    }));
    const c = Displays.parseOutputs(JSON.stringify({
      event: "outputs",
      data: [
        { name: "DP-1", config_name: "MSI", serial: "1", scale: 1, transform: "normal", powered: true, enabled: true, focused: false,
          logical_size: { width: 1920, height: 1080 }, position: { x: 100, y: 0 } }
      ]
    }));
    verify(Displays.snapshotsEquivalent(a, b));
    verify(!Displays.snapshotsEquivalent(a, c));
  }

  function test_drop_entry_pos_snaps_within_12_canvas_pixels() {
    const draft = [
      { name: "DP-1", configName: "a", x: 0, y: 0, width: 1920, height: 1080 },
      { name: "eDP-1", configName: "b", x: 5000, y: 5000, width: 1920, height: 1080 }
    ];
    // At scale 0.2, 12 canvas px = 60 layout units.
    const snapped = Displays.dropEntryPos(draft, "eDP-1", 1920 + 50, 10, 0.2);
    compare(snapped[1].x, 1920);
    compare(snapped[1].y, 0);
    // Beyond 12 canvas px (e.g. 80 layout units at 0.2 = 16 canvas px) does not snap.
    const unsnapped = Displays.dropEntryPos(draft, "eDP-1", 1920 + 80, 10, 0.2);
    compare(unsnapped[1].x, 2000);
    compare(unsnapped[1].y, 10);
  }

  function test_compute_rollback_skips_unplugged_or_externally_moved() {
    const preview = [
      { name: "DP-1", configName: "MSI", serial: "1", width: 1920, height: 1080, scale: 1, transform: "normal", powered: true, enabled: true, x: 0, y: 0 },
      { name: "eDP-1", configName: "AUO", serial: "", width: 1920, height: 1080, scale: 1, transform: "normal", powered: true, enabled: true, x: 1920, y: 0 }
    ];
    const prior = { "DP-1": { x: 0, y: 0 }, "eDP-1": { x: 0, y: 1080 } };
    const currentOk = [
      { name: "DP-1", configName: "MSI", serial: "1", width: 1920, height: 1080, scale: 1, transform: "normal", powered: true, enabled: true, x: 0, y: 0 },
      { name: "eDP-1", configName: "AUO", serial: "", width: 1920, height: 1080, scale: 1, transform: "normal", powered: true, enabled: true, x: 1920, y: 0 }
    ];
    const resOk = Displays.computeRollback(preview, currentOk, prior, {});
    verify(resOk.ok);
    compare(resOk.entriesToRevert.length, 1);
    compare(resOk.entriesToRevert[0].name, "eDP-1");
    compare(resOk.entriesToRevert[0].y, 1080);

    // External move on eDP-1 should skip restoring eDP-1
    const currentMoved = [
      currentOk[0],
      { name: "eDP-1", configName: "AUO", serial: "", width: 1920, height: 1080, scale: 1, transform: "normal", powered: true, enabled: true, x: 2500, y: 0 }
    ];
    const resMoved = Displays.computeRollback(preview, currentMoved, prior, {});
    compare(resMoved.entriesToRevert.length, 0);
    compare(resMoved.skippedNames, ["eDP-1"]);
  }

  function test_snapshot_restores_previous_positions() {
    const draft = Displays.buildDraft(Displays.parseOutputs(sampleLine));
    const snapshot = Displays.snapshotPositions(draft);
    const moved = Displays.setEntryPos(draft, "DP-1", 100, 200);
    compare(moved[0].x, 100);
    const restored = Displays.restorePositions(moved, snapshot);
    compare(restored[0].x, 0);
    compare(restored[0].y, 0);
    compare(restored[1].x, 1920);
    compare(moved[0].x, 100);
    const partial = Displays.restorePositions(moved, { "DP-1": { x: 5, y: 6 } });
    compare(partial[0].x, 5);
    compare(partial[1].x, 1920);
  }

  function test_confirm_window_lasts_fifteen_seconds() {
    compare(Displays.CONFIRM_SECONDS, 15);
  }

  function test_entry_rect_maps_to_canvas() {
    const rect = Displays.entryRect(
      { name: "HDMI-A-1", x: 1920, y: 0, width: 2560, height: 1080 },
      { x: 0, y: 0, width: 4480, height: 1080 }, 0.2, 10, 20);
    compare(rect.x, 394);
    compare(rect.y, 20);
    compare(rect.width, 512);
    compare(rect.height, 216);
  }
}
