# Settings, displays and screenshots

The Settings window, the display arrangement editor, the desktop menu and screenshots.

## Settings

![Settings, Home page: quick switches, jump links and the presentation choice](../assets/screenshots/settings-home.jpg)

Settings open in one window (1180x760) or attached to the bar as a panel (920x700), picked by `settings.presentation` (`panel` by default, `window` for the centered window; the Home page switches it for the next open). Both show the same grouped navigation (Home; Look and feel: Personalization, Theme and Colors, Wallpaper; Desktop: Bar, Widgets, Widget sidebar, Media, Screenshot; System: Power and idle, Time and Date, Weather; Extensions: Plugins, with About pinned at the bottom), a search field (`/` focuses it) and the pages. The Home page tiles toggle Widgets, Game mode, Blur and do-not-disturb, and jump to the Widget sidebar and Plugins pages. Click the gear item, right-click or middle-click the bar to open Settings; Escape, the close button or an outside click closes the window and returns focus.

The gear button on a Widgets or Plugins row opens the config window (880x560) for that card: plugin manifest fields, the widget card style (Background, Opacity, Scale, Size) and an About tab. Changes apply instantly; Reset to defaults asks for a second click.

The shell exposes the `settings` IPC target: `qs -c noir-shell ipc call settings open [page]` opens a page (or Home), `openWindow [page]` and `openPanel [page]` force one presentation for that call, `close` and `toggle` close it or flip it. Bind a key in the compositor to toggle it, for example `"super+s" = { action = "spawn qs -c noir-shell ipc call settings toggle", allow_when_locked = true, repeat = false }`.

## Screenshots

Take screenshots without leaving the shell. Region capture freezes every output, lets you drag a selection, and opens the annotation editor; fullscreen and window captures copy straight to the clipboard.

```bash
qs -c noir-shell ipc call screenshot region
qs -c noir-shell ipc call screenshot fullscreen
qs -c noir-shell ipc call screenshot window
```

The editor offers Rectangle, Arrow and Text tools in four colors, plus Undo (`Ctrl+Z`), Save (`Ctrl+S`, always writes to disk), Copy (`Enter` or `Ctrl+C`) and Cancel (`Esc`). Captures save to `screenshot.directory` and copy to the clipboard by default (`screenshot.save_to_disk: true`); the Screenshot page in Settings lets you pick the directory, switch the file format (`png`, `jpg`, `webp`), or enable clipboard-only mode.

To measure transition frame times, set `NOIR_SHELL_FRAME_LOG=1` when starting the shell; see [docs/motion.md](motion.md) for the probe format, presets and motion tuning keys.

## About page and desktop menu

The About page in Settings shows the Noir Shell version, the Quickshell version, the compositor and the config file path, with two actions: Open config folder reveals the configuration folder in the file manager, and Copy diagnostics copies an eight-line summary (versions, compositor, session, config state, theme, bar height and motion reduction) to the clipboard.

Right-click the wallpaper on any output to open the desktop menu with **Rearrange displays…**, **Wallpaper**, and **Settings** (when a bar coordinator is active on that output). It opens at the cursor on that output; Escape, an outside click, arrows and Enter work as expected.

## Display arrangement

Open **Rearrange displays…** from the desktop menu or run `qs -c noir-shell ipc call displays open` to open the floating display-arrangement editor. Drag display rectangles (nearby edges snap within 12 canvas pixels) or select with `Tab` and move with the arrow keys (`10` logical units per press, `1` unit with `Shift`).

Applied positions go through the `noir-compat` daemon in one `output-position` request with a 15-second **Keep changes** / **Revert** confirmation window (pressing `Escape` or letting the timer expire restores the prior layout). Live positions last for the current session until the session ends or an output tool or compositor policy replaces them.
