# quickshell-hello

Throwaway spike. It checks that Quickshell can place a bar on the bottom edge of every Umbriel output, reserve its height and anchor a popup to it. It is not product code.

## Run

```bash
qs -p spikes/quickshell-hello/shell.qml
```

Stop it with `Ctrl+C`. Saving `shell.qml` reloads the shell while it runs.

Requirements: `quickshell` 0.3.2 (CachyOS `extra-v3`). Noctalia keeps running; the spike bar sits at the bottom, Noctalia's bar at the top.

## What to look at

- A 26 px bar at the bottom of each output, with the output name on the left and a clock in the middle.
- Windows stop above the bar (reserved space).
- A click on the bar opens a popup above it. A click outside closes it.
- The terminal prints one `noir-hello: bar on <output> <width>x<height>` line per output.

## Result of the first run (2026-12-12)

| Check | Result |
|---|---|
| Quickshell starts under Umbriel and loads the config | Pass (`Configuration Loaded`) |
| One bar per output | Pass: `eDP-1` 1280x720, `HDMI-A-1` 2560x1080, `DP-1` 1920x1080 |
| Bar visible on the bottom edge of all three outputs | Pass (screenshot) |
| Windows stay above the bar | Consistent with a reserved zone in the screenshot. Not measured |
| Process alive for the whole 20 s run | Pass (killed by `timeout`, exit 124) |
| Popup anchored above the bar | Not tested. Needs a click |
| Virtual output hotplug | Not tested |
| Idle RAM and CPU | Not measured |

## Findings

1. **Qt mismatch warning.** Quickshell prints `built against Qt 6.12.0 but the system has updated to Qt 6.12.1 ... likely to cause crashes`. The CachyOS package `quickshell 0.3.2-1.1` was built before the Qt update. No crash in a 20 s run. Treat long sessions as unproven until the package is rebuilt.
2. **`qmllint` cannot resolve Quickshell types.** It reports `PanelWindow is not creatable` and unknown `anchor` properties. Those are warnings about missing type info, not syntax errors. Validate by running the shell.
