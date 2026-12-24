# Compositor bridge and wallpaper

How the shell talks to the compositor through noir-compat, how the wallpaper daemon works, and the wallpaper carousel.

## Compositor bridge

Workspaces, outputs, display positions, corner radius, blur, keybinds and session quit go through [noir-compat](https://github.com/noir-desktop/noir-compat), one CLI that speaks the Umbriel, Niri and Hyprland IPC and prints one normalized JSON. The shell starts its daemon (`noir-compat serve`) itself and reconnects when the daemon restarts.

Install it once, then restart the shell:

```bash
cargo install --git https://github.com/noir-desktop/noir-compat
```

The binary must be on the shell's `PATH`: `cargo install` lands it in `~/.cargo/bin`, and `./install.sh compat` in the noir-desktop checkout puts it in `~/.local/bin`. Without the binary the shell logs `noir-compat not found` and the workspace, output, keybind and session features stay empty.

## Wallpaper daemon

By default the wallpaper is painted by [noir-wallpaper](https://github.com/noir-desktop/noir-wallpaper), a small Rust process that writes the image into shared memory instead of keeping a Qt window and render context on every output. The shell starts it, sends the wallpaper, fit mode, background color and fade time over stdin, and restarts it if it exits (at most three times in 30 seconds, then the Qt windows take over for the session). Game mode hides the wallpaper through the same channel, and a right click on the wallpaper reaches the desktop menu as before.

Install it once, then restart the shell:

```bash
cargo install --git https://github.com/noir-desktop/noir-wallpaper
```

The binary lands in `~/.cargo/bin`, which the shell adds to `PATH` for this process. Without the binary the shell logs `noir-wallpaper not found in PATH, using Qt windows` and runs the Qt windows. Set `"wallpaper": { "engine": "qt" }` to choose the Qt windows on purpose.

- **SVG wallpapers** are not supported by the daemon. Selecting one shows an error in the Wallpaper page and keeps the previous wallpaper; use `"engine": "qt"` to use SVG files.
- **Optional protocols** (`wp_alpha_modifier_v1` for the fade, `wp_viewporter` and `wp_fractional_scale_v1` for fractional scale) are used when the compositor offers them. Without them the change is instant or the integer scale applies.

## Wallpaper carousel

Browse the wallpaper folder without leaving the keyboard. The carousel covers every output with the highlighted wallpaper and shows flat cards, a control bar and key hints on the focused output (the output that has the focus when it opens; the output named by `bar.monitor`, or the leftmost one, when the compositor does not answer). The carousel sits on the overlay layer, so it also covers an output that has a fullscreen window. Open it with `qs -c noir-shell ipc call wallpaper open`, flip it with `qs -c noir-shell ipc call wallpaper toggle`, or keep using the bar wallpaper item, the desktop menu entry, Personalization and Settings Home as before. `←` and `→` move the selection, `Home` and `End` jump to the ends, `Enter` keeps the highlighted one, `Esc` restores the previous wallpaper, `F` cycles the fit mode, and `/` or `Tab` focuses the filter field. The folder, the auto-change toggle and the interval live in Settings, Wallpaper. The window is opaque, so it needs no blur rule; if your Umbriel overlay still has a rule for `noir-shell-wallpaper-picker`, delete it.

Settings, Wallpaper has a Picker shortcut field (`wallpaper.keybind`) that does this for you. To bind it by hand instead, copy this fragment into your last-loaded Umbriel overlay, inside the `[keybinds]` table, replacing `super+shift+w` with a free key (`super+w` already toggles the sidebar). List the current bindings with `umbriel config get keybinds` first and pick one that is not taken:

```toml
"super+shift+w" = { action = "spawn qs -c noir-shell ipc call wallpaper toggle", allow_when_locked = false, repeat = false }
```
