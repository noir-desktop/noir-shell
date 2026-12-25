# noir-shell

Wayland desktop shell in Quickshell for Umbriel, Niri and Hyprland: bars, panels, widgets and notifications.

> Early development. Umbriel is the daily target; Niri and Hyprland support is new. Pull requests are not open yet. Follow progress in the [issues](https://github.com/noir-desktop/noir-shell/issues).

![noir-shell on an empty workspace: an edge bar on every side, a music card and a clock card over the wallpaper, and the widget sidebar open on the right](assets/screenshots/sidebar.jpg)

## Why

Checking the network, audio, brightness or updates should not mean leaving the workspace you are in. The maintainer moved off Noctalia when its interface changed and wanted a smaller set of controls that stay out of the way. Most shells tie you to one compositor, so a switch means a new bar. noir-shell reaches the compositor only through [noir-compat](https://github.com/noir-desktop/noir-compat), so the same bars, panels and widgets run on Umbriel, Niri and Hyprland.

## Features

- Edge bars on one to four screen edges, per monitor, with auto-hide that springs in and out.
- Panels for the clock, media, weather, Wi-Fi, VPN, Bluetooth, audio, brightness, battery, system metrics, notifications and Arch updates.
- Notification daemon with toasts, a grouped list and Do not disturb.
- Desktop widget cards and a slide-in widget sidebar, edited in place.
- Plugins that add bar items, launcher results or widget cards, each enabled on its own.
- Region and fullscreen screenshots with an annotation editor.

## Screenshots

| | |
|---|---|
| ![The desktop with the clock and music cards](assets/screenshots/desktop.jpg) | ![Settings, Bar page: style, height, per-edge visibility and monitors](assets/screenshots/settings-bar.jpg) |
| Desktop cards over the wallpaper | Settings, Bar page |
| ![Widget edit mode: dashed outlines, grips, gear and close buttons on every card](assets/screenshots/widgets-edit.jpg) | ![The wallpaper carousel with the highlighted wallpaper and key hints](assets/screenshots/wallpaper-picker.jpg) |
| Widget edit mode | Wallpaper carousel |

## Install

There is no package yet. Run it from a checkout. You need:

- [Quickshell](https://quickshell.org) 0.3.2 or later
- The Qt 6 modules the QML uses: declarative, Wayland, SVG, image formats and Qt5Compat. On Arch: `qt6-declarative qt6-wayland qt6-svg qt6-imageformats qt6-5compat`. Without `qt6-5compat` the shell fails to load with `module "Qt5Compat.GraphicalEffects" is not installed`.
- A Wayland compositor with the layer-shell protocol: Umbriel, Niri or Hyprland
- [noir-compat](https://github.com/noir-desktop/noir-compat) for workspaces, outputs, keybinds and session quit. Without it the shell logs `noir-compat not found` and those features stay empty.
- The Inter font
- Optional: `pacman-contrib` (`checkupdates`), `paru` or `yay`, `flatpak`, `cava` 1.0.0 or later, `ddcutil`, `wlsunset`

```bash
git clone --recurse-submodules git@github.com:noir-desktop/noir-shell.git
cd noir-shell
qs -p shell
```

A bar appears on every output. Saving a file in `shell/` reloads the running shell, and `Ctrl+C` stops it. Only one process can own `org.freedesktop.Notifications`, so stop mako, dunst, swaync or Noctalia first.

## Usage

- Click the clock, media, weather or gear item to open its panel. Right-click or middle-click the bar to open Settings.
- Right-click the wallpaper for the desktop menu: rearrange displays, change the wallpaper, open Settings.
- Drive the shell from a key binding or a script with its IPC targets:

```bash
qs -c noir-shell ipc call settings toggle
qs -c noir-shell ipc call sidebar toggle
qs -c noir-shell ipc call screenshot region
qs -c noir-shell ipc show
```

The shell reads `~/.config/noir-shell/config.json` and reloads it when it changes. Every key is optional.

## Documentation

| Topic | File |
|---|---|
| Every `config.json` key, idle hibernation, blur | [docs/configuration.md](docs/configuration.md) |
| Wi-Fi, VPN, brightness, notifications, tray, Arch updates | [docs/bar-items.md](docs/bar-items.md) |
| Plugin manifest, surfaces, adapters, launcher requests | [docs/plugins.md](docs/plugins.md) |
| Visualizer, desktop widgets, edit mode, widget sidebar | [docs/widgets.md](docs/widgets.md) |
| Settings, display arrangement, screenshots | [docs/settings.md](docs/settings.md) |
| Compositor key fragments and media keys | [docs/keybindings.md](docs/keybindings.md) |
| Compositor bridge, wallpaper daemon and carousel | [docs/compositors.md](docs/compositors.md) |
| Autostart, systemd unit, logs, leaving Noctalia | [docs/startup.md](docs/startup.md) |
| Memory use and render-loop options | [docs/performance.md](docs/performance.md) |
| Tests and the noir-ui submodule | [docs/development.md](docs/development.md) |
| Motion tokens and presets | [docs/motion.md](docs/motion.md) |
| What each feature reads, runs and sends | [docs/security.md](docs/security.md) |

## Security

The shell opens no network listeners. It talks to the Wayland compositor through layer-shell windows, to PipeWire for audio, to BlueZ for Bluetooth, to NetworkManager for Wi-Fi and VPN, and to the D-Bus session bus for notifications, MPRIS players and tray icons. Compositor control goes through the local `noir-compat` socket.

Remote hosts, only when the matching feature is on:

- `api.open-meteo.com` over HTTPS for the forecast, with the configured coordinates and your IP address. The shell never detects the location.
- `archlinux.org` over HTTPS for the news feed, and the package managers' own repositories for update checks.

Every command the shell runs uses fixed arguments and no shell. Plugins are trusted code: an adapter is a user-owned executable that runs with your permissions after you enable it. The full list of what each feature reads and runs is in [docs/security.md](docs/security.md).

## Contributing

This is a personal project and pull requests are not open yet. Questions and ideas are welcome in the [issues](https://github.com/noir-desktop/noir-shell/issues).

## Acknowledgements

Inspired by [Noctalia](https://github.com/noctalia-dev/noctalia). Architecture notes compare [Dux Shell](https://github.com/duxlabs-dev/dux-shell) and [Mandara](https://github.com/theHamdiz/mandara). These projects are independent and not affiliated with noir-shell. Weather data by Open-Meteo.com (CC BY 4.0, free for non-commercial use).

## License

MIT. See [LICENSE](LICENSE).
