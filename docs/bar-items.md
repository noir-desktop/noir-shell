# Bar items and panels

How the Wi-Fi, VPN, brightness, notification, tray and update items and panels behave.

## Panels

Click a bar item to open its panel, attached to the bar.

| | |
|---|---|
| ![Clock panel with the time, week and day of the year, and a month calendar](../assets/screenshots/panel-clock.jpg) | ![Audio panel with output and input pickers, volume sliders and the audio settings button](../assets/screenshots/panel-audio.jpg) |
| Clock | Audio |
| ![Bluetooth panel listing connected and paired devices](../assets/screenshots/panel-bluetooth.jpg) | ![Notifications panel with the Do not disturb switch and an empty list](../assets/screenshots/panel-notifications.jpg) |
| Bluetooth | Notifications |
| ![System panel with CPU, memory and disk cards and the top processes](../assets/screenshots/panel-system.jpg) | ![Arch Updates panel with package counts per source, update history and the Update button](../assets/screenshots/panel-updates.jpg) |
| System | Arch updates |
| ![AI Usage panel with provider tabs and quota windows](../assets/screenshots/panel-ai-usage.jpg) | ![Pomodoro panel with a circular countdown and the phase tabs](../assets/screenshots/panel-pomodoro.jpg) |
| AI Usage (plugin) | Pomodoro (plugin) |
| ![Tasks panel with the inbox list](../assets/screenshots/panel-tasks.jpg) | |
| Tasks (plugin) | |

## Wi-Fi

Open the Wi-Fi item to switch the radio on or off and connect to or disconnect from networks. The panel groups connected, saved and available networks. It keeps the available network list current while open. The scan indicator ends after ten seconds. Use **Wi-Fi settings** to enter a password for a new secured network.

## VPN

Open the **VPN** button in the Wi-Fi panel footer to list the NetworkManager VPN profiles. Connect to or disconnect from a profile from its row; the list reloads when the panel opens, every five seconds while it stays open, and after each connect or disconnect. A **Tailscale** row appears when the Tailscale daemon answers, with **Connect** running `tailscale up` and **Disconnect** running `tailscale down`. Those two commands need root or a one-time operator grant: run `sudo tailscale up --operator=$USER` once, then the panel switches Tailscale without sudo. The header toggle turns the VPN off (disconnecting every active profile, Tailscale included) and back on. Use **VPN settings** to create, edit or import profiles. It opens `vpn.settings_command` (`nm-connection-editor` from the `network-manager-applet` package by default); when that program is missing the panel reopens with the error state instead of failing silently.

## Brightness

The bar shows a brightness item at the left of the right group. Open it to change each display with its own slider and to switch the night light on or off. The internal display writes through logind, external displays use DDC/CI, and unsupported displays stay disabled with a reason. `ddcutil` and `wlsunset` are optional runtime dependencies.

## AI usage

AI Usage is available as the `local.ai-usage` plugin in [noir-plugins](https://github.com/noir-desktop/noir-plugins). Enable it in Settings → Plugins. Existing bar layouts retain the AI Usage position.

## Notifications

The shell acts as the desktop notification daemon by owning `org.freedesktop.Notifications` on the D-Bus session bus. Only one program can own `org.freedesktop.Notifications` at a time, so mako, dunst, swaync, noctalia or another shell must be stopped before starting `noir-shell`. Check which process owns the name with:

```bash
busctl --user list | grep org.freedesktop.Notifications
```

Incoming notifications appear in up to three toasts on the bar's output. The bell opens the grouped list and hides the toasts while the list is open. A toast uses the default timeout when the notification specifies no timeout or sets it to `0`. Critical notifications without a timeout stay until dismissed or opened. Hovering a toast pauses its timer. The entry stays in the list when the toast times out.

A new toast plays one short chime through `pw-play` from the bundled `shell/sounds/notification.wav`. The chime stays silent in Do not disturb and when the sender sets the boolean `suppress-sound` hint to `true`. Replacements, restored entries and repeated syncs never replay it. If playback fails, the toast still appears and one line warns in the log.

Middle-click the bell to toggle Do not disturb. It suppresses non-critical toasts and still records their entries. For keyboard control, run `qs ipc call notifications dismissLatest` or `qs ipc call notifications openLatest`.

## System tray

The bar shows the pinned StatusNotifierItem apps next to a chevron. The other apps hide behind the chevron; open it to see them in a grid. Left-click activates an app, middle-click runs its secondary action, and right-click opens its menu when it has one. An app that only has a menu opens it on left-click instead. On the keyboard, Tab reaches each icon, Enter and Space activate it, and the Menu key (or Shift+F10) opens its menu. Inside the popover the arrows move between icons, Home and End jump to the ends, Enter activates, and Escape closes it.

## Arch updates

The bar shows a package icon with the number of pending Arch updates (pacman, AUR and Flatpak) and a dot when unread Arch news exists. Open the item to see the per-source groups with the download size, the unread news post, the check history and the Flatpak state.

The Update button opens a terminal and runs the configured AUR helper with `-Syu` to update repository and AUR packages. If Flatpak is enabled and installed, the terminal then runs `flatpak update` after the helper succeeds. If the helper is missing, the button can still run `flatpak update`. Use `updates.update_command` to replace that sequence with your own command.

The next scheduled check or the refresh button picks up the result. Dismiss hides the count until a check finds a different package set.
