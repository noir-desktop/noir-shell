# Motion and frame probe

`noir-shell` reads its curves (`curveOut`, `curveIn`, `curveInOut`), durations (`enterMs`, `exitMs`, `hoverMs`, `fadeMs`, `blendMs`, `popoverEnterMs`, `tabSlideMs`, `cascadeStepMs`, `pulseMs`), overshoot (`overshoot`) and spring tokens (`springStiffness`, `springDamping`, `springMass`) from `Ui.Motion` (`vendor/noir-ui` `v0.7.0`), and applies per-surface speed multipliers and `motion.animators` from `Config`.

## Configuration keys

- `motion.reduce` (`false`): boolean; makes every transition instant.
- `motion.speed` (`1`): number from `0` to `3`; `0` is instant.
- `motion.surfaces.<name>` (`1`): number from `0` to `3` per surface (`bar`, `panel`, `popover`, `notification`, `osd`).
- `motion.animators` (`true`): boolean; runs panel opacity and position on the render thread via `OpacityAnimator`, `XAnimator` and `YAnimator`. Interrupted transitions fall back to the GUI path so they start from the live property value without jumping.

## Presets and surface map

Shared motion components live in `shell/ui/` (`Ui.Reveal`, `Ui.EaseNumber`, `Ui.EaseColor`).

| Surface | Elements |
|---|---|
| `panel` | `Panel.qml` frame and rows of the 9 other panels, `NotificationGroup`, `UsageCard`, `ui/Slider` |
| `bar` | `BarItem`, `AiBarItem`, `UpdatesBarItem`, `TrayIcon`, `WorkspaceDot`, `Ui.Tooltip` on bar items, title and item fades in `Bar.qml` |
| `notification` | `NotificationToasts`, `NotificationCard` |
| `popover` | `TrayMenu`, `SettingsHost`, `SettingsSelect`, Settings pages, `ClockPanel`, `MediaPanel`, `WeatherPanel`, `SettingsPanel` frames |
| `osd` | unused |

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

## Audit rules (`tests/motion_audit.sh`)

Run `sh tests/motion_audit.sh` (and `sh tests/motion_audit.sh --self-test`) to verify all QML files under `shell/` and `shell/ui/`:

- Every `NumberAnimation`, `ColorAnimation` or `PropertyAnimation` block must set an explicit `easing` (or use `Ui.EaseNumber` / `Ui.EaseColor` / `Ui.Reveal`).
- Exempt: `loops: Animation.Infinite` pulses and `RotationAnimator` spinners.
- `SpringAnimation` is allowed only in `Panel.qml` (`Panel.qml:spring`, GUI fallback for panel entry).
- `Behavior on width|height|implicitWidth|implicitHeight` is allowed only in the named allow list:
  - `AiBarItem.qml:width`: 4 px usage fill, no text, layout of siblings does not depend on it
  - `WorkspaceDot.qml:implicitWidth`: slot width moves neighbors on horizontal bar
  - `WorkspaceDot.qml:implicitHeight`: slot height moves neighbors on vertical bar
  - `WorkspaceDot.qml:width`: 8 px mark morphs to 24x8 pill, no text inside
  - `WorkspaceDot.qml:height`: 8 px mark morphs to 8x24 pill on vertical bar, no text inside
  - `UsageCard.qml:width`: two progress fills, no text inside
  - `SystemPanel.qml:width`: progress fill, no text inside
  - `Slider.qml:width`: `ui/Slider` fill, vendored and not edited here
  - `NotificationGroup.qml:height`: one-shot clipped container; content is not re-laid out
  - `SettingsSelect.qml:height`: one-shot clipped list; content is not re-laid out

## Baseline procedure and measurements

1. Start `NOIR_SHELL_FRAME_LOG=1 qs -p shell 2>&1 | tee log`.
2. Open and close Wi-Fi, Bluetooth, Audio, System and Clock 10 times each by clicking their bar items.
3. Summarize `over16` and `max` per panel and compare the first open against opens 2 to 10.

### First open check

Warm-up (`PanelWarmup.qml`) is only added if the first open `max` exceeds the median `max` of opens 2 to 10 by more than 30 ms on 3 or more panels. No warm-up code added before interactive probe data fires the rule.

_Pending interactive Wayland before/after numbers._
