# Motion and frame probe

`noir-shell` reads its curves, durations, overshoot and spring tokens from `Ui.Motion` (`vendor/noir-ui`) and applies per-surface speed multipliers and `motion.animators` from `Config`.

## Frame probe (`NOIR_SHELL_FRAME_LOG=1`)

Set `NOIR_SHELL_FRAME_LOG=1` when starting `qs -p shell` to log a 500 ms frame-time summary per transition:

```sh
NOIR_SHELL_FRAME_LOG=1 qs -p shell 2>&1 | tee log
```

When unset, `FrameProbe.begin()` returns immediately with no running `FrameAnimation`.

Each transition logs:

```text
noir-shell: frames <label> n=<frames> max=<ms> over16=<count> over33=<count>
```

On the first panel open, the probe also logs the graphics backend and `QSG_RENDER_LOOP`:

```text
noir-shell: frames graphics api=<name>(<code>) renderLoop=<value>
```

Confirmed render loop on this system (`QSG_INFO=1 qs -p shell`): `threaded render loop` (so `Animator` elements run on the scene graph render thread).

## Baseline procedure

1. Start `NOIR_SHELL_FRAME_LOG=1 qs -p shell 2>&1 | tee log`.
2. Open and close Wi-Fi, Bluetooth, Audio, System and Clock 10 times each by clicking their bar items.
3. Summarize `over16` and `max` per panel and compare the first open against opens 2 to 10.

## Measurements

_Pending interactive Wayland baseline run (open/close Wi-Fi, Bluetooth, Audio, System, Clock 10 times each)._

### First open check

Warm-up (`PanelWarmup.qml`) is only added if the first open `max` exceeds the median `max` of opens 2 to 10 by more than 30 ms on 3 or more panels. No warm-up code added before interactive probe data fires the rule.
