# noir-shell

noir-shell is a small Wayland desktop shell for Umbriel, built with Quickshell.

## Why

Umbriel users need to check network, audio and system state without leaving their workspace. The maintainer wanted a smaller set of controls after the Noctalia interface changed.

> Early development. The bar includes the Clock, Media, Weather and Settings panels, System, Wi-Fi, Bluetooth, Audio, session controls and independently enabled local plugins.

## Install

There is no package yet. Run it from a checkout. You need:

- [Quickshell](https://quickshell.org) 0.3.2 or later
- A Wayland compositor with the layer-shell protocol (the maintainer tests on Umbriel and Niri)
- The Inter font, which the bar uses for the clock
- `pacman-contrib` (`checkupdates`) for Arch update checks, an AUR helper (`paru` or `yay`, optional), `flatpak` (optional) and a terminal (optional) for the Arch updates item
- `cava` 1.0.0 or later with PipeWire support (optional, only for the media visualizer)
- `noir-compat` (workspaces, outputs, display positions, corner radius, blur, keybinds and session quit; without it the shell logs `noir-compat not found` and those features stay empty)

## Usage

```bash
git clone --recurse-submodules git@github.com:noir-desktop/noir-shell.git
cd noir-shell
qs -p shell
```

A 34 px bar appears on the bottom edge of every output and reserves its height. Click the clock to open the Clock panel, click the media item to open the Media panel, click the weather item to open the Weather panel, click the gear item to open Settings, and right-click or middle-click the bar for Settings. On bars at least 1000 px wide the launcher is followed by the media item with the current track. On bars at least 1400 px wide, the center shows CPU, memory, network and disk values; click that group to open the System panel. Cards hidden in the panel display settings disappear from the bar as well. Press `Ctrl+C` to stop. Saving a file in `shell/` reloads the running shell.

The About page in Settings shows the Noir Shell version, the Quickshell version, the compositor and the config file path, with two actions: Open config folder reveals the configuration folder in the file manager, and Copy diagnostics copies an eight-line summary (versions, compositor, session, config state, theme, bar height and motion reduction) to the clipboard.

Right-click the wallpaper on any output to open the desktop menu with **Rearrange displays…**, **Wallpaper**, and **Settings** (when a bar coordinator is active on that output). It opens at the cursor on that output; Escape, an outside click, arrows and Enter work as expected.

### Display arrangement

Open **Rearrange displays…** from the desktop menu or run `qs -c noir-shell ipc call displays open` to open the floating display-arrangement editor. Drag display rectangles (nearby edges snap within 12 canvas pixels) or select with `Tab` and move with the arrow keys (`10` logical units per press, `1` unit with `Shift`).

Applied positions go through the `noir-compat` daemon in one `output-position` request with a 15-second **Keep changes** / **Revert** confirmation window (pressing `Escape` or letting the timer expire restores the prior layout). Live positions last for the current session until the session ends or an output tool or compositor policy replaces them.

### Wi-Fi

Open the Wi-Fi item to switch the radio on or off and connect to or disconnect from networks. The panel groups connected, saved and available networks. It keeps the available network list current while open. The scan indicator ends after ten seconds. Use **Wi-Fi settings** to enter a password for a new secured network.

### VPN

Open the **VPN** button in the Wi-Fi panel footer to list the NetworkManager VPN profiles. Connect to or disconnect from a profile from its row; the list reloads when the panel opens, every five seconds while it stays open, and after each connect or disconnect. A **Tailscale** row appears when the Tailscale daemon answers, with **Connect** running `tailscale up` and **Disconnect** running `tailscale down`. Those two commands need root or a one-time operator grant: run `sudo tailscale up --operator=$USER` once, then the panel switches Tailscale without sudo. The header toggle turns the VPN off (disconnecting every active profile, Tailscale included) and back on. Use **VPN settings** to create, edit or import profiles. It opens `vpn.settings_command` (`nm-connection-editor` from the `network-manager-applet` package by default); when that program is missing the panel reopens with the error state instead of failing silently.

### Brightness

The bar shows a brightness item at the left of the right group. Open it to change each display with its own slider and to switch the night light on or off. The internal display writes through logind, external displays use DDC/CI, and unsupported displays stay disabled with a reason. `ddcutil` and `wlsunset` are optional runtime dependencies.

### AI usage

AI Usage is available as the `local.ai-usage` plugin in [noir-plugins](https://github.com/noir-desktop/noir-plugins). Enable it in Settings → Plugins. Existing bar layouts retain the AI Usage position.

### Notifications

The shell acts as the desktop notification daemon by owning `org.freedesktop.Notifications` on the D-Bus session bus. Only one program can own `org.freedesktop.Notifications` at a time, so mako, dunst, swaync, noctalia or another shell must be stopped before starting `noir-shell`. Check which process owns the name with:

```bash
busctl --user list | grep org.freedesktop.Notifications
```

Incoming notifications appear in up to three toasts on the bar's output. The bell opens the grouped list and hides the toasts while the list is open. A toast uses the default timeout when the notification specifies no timeout or sets it to `0`. Critical notifications without a timeout stay until dismissed or opened. Hovering a toast pauses its timer. The entry stays in the list when the toast times out.

A new toast plays one short chime through `pw-play` from the bundled `shell/sounds/notification.wav`. The chime stays silent in Do not disturb and when the sender sets the boolean `suppress-sound` hint to `true`. Replacements, restored entries and repeated syncs never replay it. If playback fails, the toast still appears and one line warns in the log.

Middle-click the bell to toggle Do not disturb. It suppresses non-critical toasts and still records their entries. For keyboard control, run `qs ipc call notifications dismissLatest` or `qs ipc call notifications openLatest`.

### System tray

The bar shows the pinned StatusNotifierItem apps next to a chevron. The other apps hide behind the chevron; open it to see them in a grid. Left-click activates an app, middle-click runs its secondary action, and right-click opens its menu when it has one. An app that only has a menu opens it on left-click instead. On the keyboard, Tab reaches each icon, Enter and Space activate it, and the Menu key (or Shift+F10) opens its menu. Inside the popover the arrows move between icons, Home and End jump to the ends, Enter activates, and Escape closes it.

### Arch updates

The bar shows a package icon with the number of pending Arch updates (pacman, AUR and Flatpak) and a dot when unread Arch news exists. Open the item to see the per-source groups with the download size, the unread news post, the check history and the Flatpak state.

The Update button opens a terminal and runs the configured AUR helper with `-Syu` to update repository and AUR packages. If Flatpak is enabled and installed, the terminal then runs `flatpak update` after the helper succeeds. If the helper is missing, the button can still run `flatpak update`. Use `updates.update_command` to replace that sequence with your own command.

The next scheduled check or the refresh button picks up the result. Dismiss hides the count until a check finds a different package set.

### Plugins

The Plugins page in Settings lists every installed plugin with its own toggle and a gear button that opens its settings in the config window. Toggles save under `plugins.enabled` and apply once the config reloads; a failed save keeps the previous state and reports the error. Weather and Updates keep their own settings (`bar.weather` and `updates.enabled`) and stay out of this list.

Plugins live in `$XDG_CONFIG_HOME/noir-shell/plugins` (`~/.config/noir-shell/plugins` by default), one folder per plugin. Each folder holds a `manifest.json` (`apiVersion: 1`, `id`, `name`, `version`, mandatory `icon`, optional `surfaces`, optional `refreshSeconds` from 30 to 3600, optional `background` boolean requiring `refreshSeconds`) and a user-owned executable file named `run` for JSON adapters. A native plugin declares `"kind": "qml"` and provides a user-owned `Plugin.qml` instead. The folder may be a symlink into another checkout, so you can develop the adapter elsewhere and link it in. The `icon` names a shipped icon and is mandatory: each enabled bar plugin shows its own independently positionable item in the bar, and launcher plugins use the icon in their results, so a missing or unknown icon leaves the plugin unavailable instead of rendering a blank slot. The folder name, the manifest `id` and the plugin ID `local.<id>` all match, using lowercase letters, digits and dashes. New plugins stay disabled until explicitly enabled: discovery never starts an executable on its own. Rescan in Settings picks up added, changed or removed folders. Each local plugin uses its full ID (for example, `local.counter`) in Bar Items settings. Existing layouts with a shared `plugins` slot place new plugins at that position. Move, hide, or reorder each plugin using the same controls as the built-in bar items.

The optional `surfaces` array contains one to three distinct values from `"bar"`, `"launcher"` and `"widgets"`. Omitting it selects `["bar"]`. An adapter may declare `bar`, `launcher` or both; a native QML plugin may declare `bar`, `widgets` and `launcher`, and it must ship an executable `run` next to `Plugin.qml` when it declares `launcher`. Launcher-only adapters still require a shipped icon and cannot declare `refreshSeconds` or `background`. A native plugin may define `activate()` to handle its bar click directly. A native plugin with the `widgets` surface exposes `widgetComponent` (plus `widgetWidth` and `widgetHeight`) from its service; the Widgets page in Settings adds it to the desktop, where it drags, drops and moves like the built-in cards under the `plugin-<slug>` card id. A widget plugin card can be resized and styled like a built-in card: `widgetWidth` and `widgetHeight` are only the default size, and the shell keeps the user's size and style under the plugin id. A widget plugin card is click-through outside edit mode unless the service sets `widgetInteractive` to `true` (the default is `false`); in edit mode the mask covers the card plus the edit controls either way. A card whose service sets `widgetKeyboard` to `true` takes on-demand keyboard focus when clicked, so its text fields receive typing; every other card keeps no keyboard focus. If the compositor grants no on-demand focus to a Bottom-layer card, the service sets `widgetTyping` to `true` while a text field has focus and the host raises that card window to the Top layer (back to Bottom otherwise). A widget plugin that sets `wantsSpectrum` to `true` and declares `property var spectrum` receives the shell's shared 24-band Cava frame on every frame while its card is visible and music plays; the shell starts Cava only while at least one eligible placement needs it, so the plugin never captures audio itself. Plugins with the `widgets` surface configure their settings in the config window opened from the gear button on the Widgets page row (via an optional `widgetSettingsComponent` on the service, or automatically from `manifest.json` `settings` fields).

Launcher adapters accept two additional requests on stdin, with the optional resolved `settings` object when configured:

```json
{"apiVersion":1,"action":"launcher.query","query":"cl","limit":8}
{"apiVersion":1,"action":"launcher.activate","itemId":"entry","actionId":"open","query":"cl"}
```

A query accepts up to 200 characters, including an empty query, and a limit of 1 to 50. The response contains up to 50 items:

```json
{"items":[{"id":"entry","title":"Example","subtitle":"Optional detail","icon":"calculator","actions":[{"id":"open","label":"Open","primary":true},{"id":"delete","label":"Delete","destructive":true}]}]}
```

Item IDs must be unique, printable strings of 1 to 128 characters. Titles have 1 to 120 characters, optional subtitles up to 160, and optional icons must name shipped icons. Each item has up to four actions with unique slug IDs and labels of 1 to 40 characters. The optional boolean flags `primary` and `destructive` may each identify at most one action. Enter uses the primary action or the first action by default. Delete uses the destructive action. Control characters are rejected and unknown response fields are discarded.

Activation responds with a boolean `ok`, optional boolean `close` (default true), and optional printable `message` of up to 120 characters. For example, `{"ok":true,"close":false}` keeps the launcher open and repeats the query. A false `ok` displays the message as an error. A plugin may construct a free-text creation item from the current query.

The host commands `launcher-query --dir D --query Q --limit N` and `launcher-activate --dir D --item-id I --action-id A --query Q` accept optional `--settings JSON` (up to 4 KiB). They enforce the launcher surface before starting the executable, return one cleaned JSON line on success, and print a short error to stderr on failure. Both use the existing five-second deadline and 32 KiB response cap. The shell exposes enabled launcher IDs through `qs -c noir-shell ipc call plugins launcherList`.

Plugins are trusted code and run with user permissions. Native QML plugins execute in the shell process after explicit enablement, share one service across outputs, and can provide a custom panel. Review each adapter before enabling it. The host starts `./run` directly with fixed arguments, in its own folder, with one JSON object on stdin (`{"apiVersion":1,"action":"refresh"}`) and reads one JSON response from stdout. The panel displays the response `title`, optional `detail`, and up to four `actions` with an `id` and `label`. An optional positive integer `deadlineMs` (Unix milliseconds) displays a live countdown in the panel and horizontal bar. The optional pair `durationMs` and `remainingMs` displays a circular progress indicator in the panel, including paused and ready countdowns. Both values are integer milliseconds, with a positive duration and remaining time between zero and the duration. Clicking an action sends its ID as the request action. A failed plugin shows a short error. Standard error is discarded. Each invocation has a five-second deadline and stdout is capped at 32 KiB; timeouts, oversized or invalid responses show a short error while the other plugins keep working. Work stops on disable. Closing the last Plugins panel stops foreground plugins. Enabled adapters with `background: true` refresh even with the panel closed and immediately at countdown expiry. The bundled `shell/scripts/plugin-host.py` helper (standard library only) performs discovery and invocation; its contract is covered by `tests/test_plugin_runner.py`, which ships a synthetic `counter` fixture.

An optional manifest `settings` array declares plugin-owned settings. Plugin settings live in `$XDG_CONFIG_HOME/noir-shell/<id>.json`, never in `config.json`. The field schema supports `boolean`, `integer`, `enum` and `string` values: `key` is a unique lowercase identifier; `label` is printable text; `description` is optional printable text; `default` is required and valid for the type; integers require `min` and `max`; enums require 2 to 12 `{value,label}` options; strings optionally set `maxLength` from 1 to 200 (default 120). A schema may contain at most 16 fields and 8 KiB. Invalid schemas leave the plugin running but mark its settings unavailable. The plugin IDs `config`, `plugins` and `themes` are reserved because their settings files would collide with shell-owned paths.

The host resolves every declared value, reads and validates `<config dir>/<id>.json`, and opens the config window for each plugin with a valid schema. Adapter invocations receive `{"apiVersion":1,"action":"refresh","settings":{"<key>":<value>}}` or add `"settings"` when invoking an action. Native plugins with a valid schema receive `settings` as an initial property and should declare `required property var settings`; file changes update that property. Native plugins may declare `signal settingsRequested()` and emit it from an open panel to return to their plugin Settings page. Plugin settings files contain no secrets and are parsed only as data; adapter settings are passed as one JSON argument and never interpolated into a shell.

### Visualizer

The Media page in Settings enables an opt-in live audio spectrum: six bars inside the media bar item and a 24-band strip along the bottom of the Media panel artwork card. Intensity scales both from 50% to 200% without restarting capture. The shell starts one `cava` process on demand and only while a visible placement exists during MPRIS playback; it captures the PipeWire default output mix, so other apps on the same output can contribute. Capture stops when playback pauses, when the feature or its last placement is turned off, or when motion is reduced for that surface. Without `cava` installed the music icon, artwork and playback controls stay in place, and Settings names what is missing.

### Desktop widgets

The desktop shows Clock, Weather, System metrics, Calendar and Music player cards above the wallpaper and below windows. The Clock card shows the time and the long date, the System card shows CPU, memory and disk rows with a bar and a percent each, the Weather card shows the temperature, the condition, the location and the high and low values, the Calendar card shows the current month with today filled, and the Music card shows the now playing art, title, artist, seek bar and transport buttons. Each card keeps its own output, position and size in `widgets.layout.<card>` (`monitor`, `x`, `y`, `width`, `height`): an empty `monitor` means the output named by `bar.monitor` when it is set and connected, otherwise the leftmost output. The cards never steal clicks: right-clicking between them still opens the desktop menu. Only the Music card takes input, and only over its seek bar and its three buttons. The Widgets page in Settings turns the whole layer off or toggles each card, and adds widget-surface plugin cards such as the Cava visualizer below the built-in ones; the gear button on a row opens that card's settings in the config window.

Edit mode moves the cards around: open it from the desktop menu ("Edit widgets"), the "Edit layout" button on the Widgets page, or `qs -c noir-shell ipc call widgets edit`. Cards show a dashed outline with a grip handle and follow the pointer; dropping a card over another output moves it there, the chips under each card jump it between outputs, and Tab, the arrow keys (Shift for 32 px) and M move the focused card from the keyboard. End with the Done pill, the Escape key, or `qs -c noir-shell ipc call widgets done`. The Widgets page lists every widget in one place: the built-in Clock, Weather, System, Calendar and Music player cards with their toggles, then each installed widget-surface plugin with Add, Remove and Configure. Removing a plugin widget keeps its saved position, so re-adding restores it.

Edit mode also resizes and styles each card. Drag the right edge, the bottom edge or the bottom-right corner in 8 px steps (Alt plus the arrow keys resizes the focused card by 8 px, 32 px with Shift), and the shell keeps the choice in `widgets.layout.<card>.width` and `.height` with per-card minimum sizes (Clock 240 x 96, Weather 240 x 88, System 280 x 112, Calendar 280 x 240, Music 300 x 208, plugin cards 200 x 120). Cards can grow to the usable space on their output. While dragging or resizing near another card or the output edge, the card snaps to the matching line within 6 px and a solid accent line marks the snap; hold Ctrl to bypass the guides. The gear button on each card opens its settings popover (G on the focused card, Escape closes it): the Background switch picks `solid`, `translucent` or `none` in `widgets.style.<card>.background`, the Opacity slider sets `opacity` from 0.2 to 0.95 for `translucent` cards, the Scale slider sets `scale` from 0.75 to 1.5 on the card content, and the Width and Height steppers (8 px per click) plus Reset card restore the size and style without moving the card. `solid` is the default; `translucent` and `none` are an explicit per-card opt-in.

### Widget sidebar

The sidebar parks widget cards off the desktop and slides them over the windows on demand. It opens on the bar output from the right screen edge (`widgets.sidebar.edge` set to `"left"` moves it to the left) as an overlay, so windows never reflow when it opens. Open it from the sidebar bar item or from the terminal:

```bash
qs -c noir-shell ipc call sidebar toggle
qs -c noir-shell ipc call sidebar open
qs -c noir-shell ipc call sidebar close
qs -c noir-shell ipc call sidebar status
```

`status` prints `open` or `closed`. The panel header shows the docked count plus an "Edit widgets" button that starts edit mode. Every card stays fully interactive inside, and the pin button on a hovered or keyboard-focused card undocks it back to its saved desktop spot. Escape, a click outside the panel, game mode turning on, or widgets turned off closes it; edit mode opens the sidebar automatically so desktop and docked cards can be arranged together. While closed the sidebar keeps no card content loaded and runs nothing, so opening and closing it leaves memory flat.

Dock a card by dragging it onto the open Sidebar in edit mode or by pressing D on the focused card. In edit mode each docked card has the same chrome and controls as a desktop card: a six-dot grip tab, a dashed outline, a settings gear button, a close button to remove it, and full-card dragging (drop inside to reorder, drop outside the panel to move it back to the desktop at that spot). Alt+Up and Alt+Down on a focused card reorder it without dragging. Cards stack in dock order with the newest at the bottom; undocking keeps the saved position, size and style, and Reset in the edit toolbar undocks everything. Existing saved bar layouts gain the sidebar item automatically after updating; remove it on the Bar page in Settings to hide it.

Bind a key by copying this fragment into your last-loaded Umbriel overlay, inside the `[keybinds]` table, replacing `super+w` with a free key. List the current bindings with `umbriel config get keybinds` first and pick one that is not taken:

```toml
"super+w" = { action = "spawn qs -c noir-shell ipc call sidebar toggle", allow_when_locked = true, repeat = false }
```

### Settings

Settings open in one window (1180x760) or attached to the bar as a panel (920x700), picked by `settings.presentation` (`panel` by default, `window` for the centered window; the Home page switches it for the next open). Both show the same grouped navigation (Home; Look and feel: Personalization, Theme and Colors, Wallpaper; Desktop: Bar, Widgets, Widget sidebar, Media, Screenshot; System: Power and idle, Time and Date, Weather; Extensions: Plugins, with About pinned at the bottom), a search field (`/` focuses it) and the pages. The Home page tiles toggle Widgets, Game mode, Blur and do-not-disturb, and jump to the Widget sidebar and Plugins pages. Click the gear item, right-click or middle-click the bar to open Settings; Escape, the close button or an outside click closes the window and returns focus.

The gear button on a Widgets or Plugins row opens the config window (880x560) for that card: plugin manifest fields, the widget card style (Background, Opacity, Scale, Size) and an About tab. Changes apply instantly; Reset to defaults asks for a second click.

The shell exposes the `settings` IPC target: `qs -c noir-shell ipc call settings open [page]` opens a page (or Home), `openWindow [page]` and `openPanel [page]` force one presentation for that call, `close` and `toggle` close it or flip it. Bind a key in the compositor to toggle it, for example `"super+s" = { action = "spawn qs -c noir-shell ipc call settings toggle", allow_when_locked = true, repeat = false }`.

### Screenshots

Take screenshots without leaving the shell. Region capture freezes every output, lets you drag a selection, and opens the annotation editor; fullscreen and window captures copy straight to the clipboard.

```bash
qs -c noir-shell ipc call screenshot region
qs -c noir-shell ipc call screenshot fullscreen
qs -c noir-shell ipc call screenshot window
```

The editor offers Rectangle, Arrow and Text tools in four colors, plus Undo (`Ctrl+Z`), Save (`Ctrl+S`, always writes to disk), Copy (`Enter` or `Ctrl+C`) and Cancel (`Esc`). Captures save to `screenshot.directory` and copy to the clipboard by default (`screenshot.save_to_disk: true`); the Screenshot page in Settings lets you pick the directory, switch the file format (`png`, `jpg`, `webp`), or enable clipboard-only mode.

To measure transition frame times, set `NOIR_SHELL_FRAME_LOG=1` when starting the shell; see [docs/motion.md](docs/motion.md) for the probe format, presets and motion tuning keys.

### Hardware media keys

The shell answers the keyboard media keys through its `media`, `audio` and `brightness` IPC targets, using the same MPRIS player, PipeWire output and brightness backends as the panels. The keys work with another application focused and with all panels closed. Volume, brightness and mute presses also show a card with the new level; it hides by itself after about a second and a half. The card sits above the bar by default and moves with `osd.position` (`"top"`, `"center"`, or `"bottom"`). Copy this fragment into your last-loaded Umbriel overlay, inside the `[keybinds]` table:

```toml
"XF86AudioPlay" = { action = "spawn qs -c noir-shell ipc call media playPause", allow_when_locked = true, repeat = false }
"XF86AudioPause" = { action = "spawn qs -c noir-shell ipc call media pause", allow_when_locked = true, repeat = false }
"XF86AudioStop" = { action = "spawn qs -c noir-shell ipc call media stop", allow_when_locked = true, repeat = false }
"XF86AudioNext" = { action = "spawn qs -c noir-shell ipc call media next", allow_when_locked = true, repeat = false }
"XF86AudioPrev" = { action = "spawn qs -c noir-shell ipc call media previous", allow_when_locked = true, repeat = false }
"XF86AudioRaiseVolume" = { action = "spawn qs -c noir-shell ipc call audio volumeUp", allow_when_locked = true }
"XF86AudioLowerVolume" = { action = "spawn qs -c noir-shell ipc call audio volumeDown", allow_when_locked = true }
"XF86AudioMute" = { action = "spawn qs -c noir-shell ipc call audio mute", allow_when_locked = true, repeat = false }
"XF86MonBrightnessUp" = { action = "spawn qs -c noir-shell ipc call brightness up", allow_when_locked = true }
"XF86MonBrightnessDown" = { action = "spawn qs -c noir-shell ipc call brightness down", allow_when_locked = true }
```

Volume and brightness steps repeat while held and stop at their bounds; playback and mute run once per press. `allow_when_locked = true` preserves the base bindings policy so the keys keep working on the lock screen. Leave the compositor shortcut inhibition policy at its default. Because the overlay loads last, each mapped key runs only its Noir command and replaces the base binding.

To try the fragment without touching the live config, put it in an override file and point a temporary profile at the live base plus the override:

```bash
mkdir -p /tmp/noir-keys-test
cat > /tmp/noir-keys-test/override.toml <<'EOF'
[keybinds]
# paste the fragment above here
EOF
cat > /tmp/noir-keys-test/config.toml <<'EOF'
[include.optional]
files = ["~/.config/umbriel/base.toml", "/tmp/noir-keys-test/override.toml"]
EOF
test_config="/tmp/noir-keys-test/config.toml"
umbriel config validate -c "$test_config"
umbriel -c "$test_config"
```

Replace `~/.config/umbriel/base.toml` with the test base. `validate` must exit 0 before starting the isolated session.

When a key does nothing, find out which layer drops it. `qs -c noir-shell ipc show` lists the running shell targets; call the method directly, for example `qs -c noir-shell ipc call media playPause`. If the direct call works, the binding is missing: inspect the effective binding with `umbriel config get keybinds.XF86AudioPlay`, which prints the action plus `allow_when_locked` and `repeat`. If the direct call does nothing, the hardware event never arrives or the backend has no eligible player, output or display.

### Configuration

The shell reads `$XDG_CONFIG_HOME/noir-shell/config.json` (`~/.config/noir-shell/config.json` by default) and reloads it when it changes. Every key is optional, and an invalid file falls back to the defaults.

| Key | Default | Meaning |
|---|---|---|
| `frame.style` | `"edge"` | Frame chrome style: `edge` (opaque ring around the screen with attached panels) or `floating` (legacy floating bar and panels) |
| `frame.radius` | `26` | Inner corner radius of the edge frame and attached panels in pixels, an integer from 0 to 40 (also set from Settings); the shell also applies it to Umbriel windows through `appearance.corner_radius` |
| `frame.border` | `8` | Border band thickness on edges without a bar in pixels, an integer from 0 to 24 (`0` removes the bands and keeps the corner radius; also set from Settings) |
| `bar.layout` | `"single"` | Bar arrangement in `edge` style: `single` (one bar per output) or `four` (one bar per screen edge; ignored in `floating` style) |
| `bar.height` | `36` / `44` (`34` in `floating`) | Explicit bar thickness override in pixels (16 to 120, also set from Settings). When unset, `edge` uses 36 px horizontally and 44 px vertically; `floating` uses 34 px |
| `bar.blur` | `true` | Blur the wallpaper behind translucent surfaces |
| `bar.blur_backend` | `"region"` | Blur mechanism: `region` (uses `ext-background-effect-v1` per plate, default) or `rule` (legacy compositor layer rules by namespace) |
| `bar.metrics` | `true` | Show the CPU, memory and network group in the center of wide bars |
| `bar.media` | `true` | Show the current track in the bar when a player exists and the bar is at least 1000 px wide |
| `media.visualizer.enabled` | `false` | Opt-in master switch for the live audio spectrum (`Settings → Media`) |
| `media.visualizer.bar` | `true` | Show six spectrum bars in the media bar item while the feature is on |
| `media.visualizer.panel` | `true` | Show the 24-band strip on the Media panel artwork card while the feature is on |
| `media.visualizer.widget` | `true` | Feed the 24-band frame to visible widget plugin cards while the feature is on |
| `media.visualizer.intensity` | `100` | Spectrum gain in percent, an integer from 50 to 200 in steps of 10; invalid values use 100 |
| `media.visualizer.color` | `"accent"` | Spectrum color in both placements: `"accent"`, `"secondary"` or `"foreground"`; invalid values use `"accent"` |
| `media.visualizer.shape` | `"bars"` | Spectrum shape in both placements: `"bars"` or `"line"`; invalid values use `"bars"` |
| `bar.weather` | `true` | Show the temperature and condition icon in the bar when a weather location is set |
| `bar.workspaces` | `true` | Show workspace dots for the bar output, grouped with the launcher |
| `bar.tray` | `true` | Show the system tray |
| `bar.tray_pinned` | `[]` | Ids of tray apps shown in the bar, an array of strings |
| `bar.tray_hide_rest` | `true` | Hide the other apps behind the chevron |
| `updates.enabled` | `true` | Check for Arch updates and show the bar item |
| `updates.interval_minutes` | `30` | Check interval in minutes, an integer from 5 to 1440 |
| `updates.aur_helper` | `"paru"` | AUR helper: `paru` or `yay` |
| `updates.flatpak` | `true` | Include Flatpak in checks and the default update command |
| `updates.show_zero` | `false` | Show the item when everything is up to date |
| `updates.update_command` | Unset | Update command run in the terminal, an array whose first element is a bare command name |
| `updates.news` | `true` | Fetch the Arch news feed and warn about unread posts |
| `plugins.enabled` | `{}` | Per-plugin toggles keyed by full plugin ID (`weather`, `updates`, `local.<id>`); an explicit boolean wins, otherwise built-ins default to on and personal plugins to off |
| `audio.settings_command` | `["pavucontrol"]` | Mixer command run from the Audio panel's "Audio settings" button |
| `wifi.settings_command` | `["nm-connection-editor"]` | Wi-Fi settings command, a non-empty array of non-empty strings |
| `vpn.settings_command` | `["nm-connection-editor"]` | VPN settings command run from the VPN panel's "VPN settings" button, a non-empty array of non-empty strings |
| `bluetooth.settings_command` | `["blueman-manager"]` | Bluetooth manager command run from the Bluetooth panel's "Bluetooth settings" button |
| `brightness.night_light.temperature` | `4000` | Night light color temperature in kelvin, an integer from 1000 to 6500 |
| `brightness.night_light.sunrise` | `"06:30"` | Night light sunrise in `HH:MM` 24 h |
| `brightness.night_light.sunset` | `"18:30"` | Night light sunset in `HH:MM` 24 h |
| `weather.latitude` | Unset | Latitude from -90 to 90, a number; the location counts as set only with longitude |
| `weather.longitude` | Unset | Longitude from -180 to 180, a number |
| `weather.location_name` | `""` | Place label, 1 to 64 characters; look it up in a map app, the shell never detects it |
| `weather.units` | `"metric"` | `"metric"` (°C, km/h) or `"imperial"` (°F, mph) |
| `weather.refresh_minutes` | `30` | Forecast refresh in minutes at shell start and while `bar.weather` is true and a location is set, and while the Weather panel is open, an integer from 10 to 180 |
| `launcher.command` | `["noir-launcher-toggle"]` | Launcher command, a non-empty array of strings, run when the launcher button is activated |
| `session.commands.lock` | `["noir-lock"]` | Lock command, run when the Lock row is activated (each value is a non-empty array of strings) |
| `session.commands.sleep` | `["systemctl", "suspend"]` | Sleep command, run when the Sleep row is activated |
| `session.commands.restart` | `["systemctl", "reboot"]` | Restart command, run when the Restart row is activated |
| `session.commands.shutdown` | `["systemctl", "poweroff"]` | Shutdown command, run when the Shutdown row is activated |
| `session.commands.logout` | `["umbriel", "msg", "session-quit", "skip-confirmation"]` | Logout command, run when the Logout row is activated |
| `notifications.default_timeout` | `5` | Default toast timeout in seconds (1 to 120) when a notification sets no timeout or `0`; critical notifications without a timeout stay until dismissed |
| `osd.position` | `"bottom"` | OSD card placement on the focused output: `"top"`, `"center"`, or `"bottom"` |
| `settings.presentation` | `"panel"` | Settings presentation: `"panel"` (attached to the bar) or `"window"` (centered); read on every open, switchable from the Home page |
| `screenshot.save_to_disk` | `true` | Also write every capture to `screenshot.directory` (Save in the editor always writes) |
| `screenshot.directory` | `"~/Pictures/Screenshots"` | Directory for saved screenshots, created on demand |
| `screenshot.format` | `"png"` | File format when saving to disk: `"png"`, `"jpg"`, or `"webp"` |
| `wallpaper.fit` | `"fill"` | How the wallpaper fills the output: `"fill"`, `"fit"`, `"center"`, or `"tile"` (`Settings → Personalization`) |
| `wallpaper.engine` | `"daemon"` | Who paints the wallpaper: `"daemon"` runs the separate `noir-wallpaper` process, `"qt"` uses one Qt window per output. Falls back to `"qt"` for the session when the binary is missing or crashes three times in 30 seconds |
| `wallpaper.keybind` | `""` | Shortcut that toggles the wallpaper carousel (`Settings → Wallpaper`, Picker shortcut). The shell writes it to its Umbriel `keybinds.toml` include, like the sidebar and launcher keys |
| `profile.name` | `""` | Display name shown on the profile card, 1 to 64 characters; empty uses the system account name (first GECOS field, else the login, like the lock screen) (`Settings → Personalization`) |
| `profile.avatar` | `""` | Avatar image shown on the profile card, an absolute or `~/` path to a `png`, `jpg`, `jpeg` or `webp` file; empty uses `~/.face.icon` (`Settings → Personalization`) |
| `power.hibernate_on_idle` | `false` | Opt-in switch to request hibernation after idle (`Settings → Power`) |
| `power.hibernate_after_minutes` | `30` | Idle delay in minutes before requesting hibernation, an integer from 1 to 1440 |
| `battery.low_warning` | `15` | Battery percentage at or below which the bar item shows the low state, an integer from 5 to 50 (`Settings → Power`) |
| `battery.default_profile` | `"balanced"` | Power profile applied at shell startup: `"saver"`, `"balanced"`, or `"performance"` (`Settings → Power`) |
| `system.disk.mount` | `"/"` | Disk mount shown in the System panel, an absolute path picked from the scanned mounts |
| `system.disk.mode` | `"percent"` | Disk card unit: `"percent"`, `"used"` bytes or `"free"` bytes |
| `system.cards.cpu` | `true` | Show the CPU card in the System panel |
| `system.cards.memory` | `true` | Show the Memory card in the System panel |
| `system.cards.network` | `true` | Show the Network card in the System panel |
| `system.cards.disk` | `true` | Show the Disk card in the System panel |
| `widgets.enabled` | `true` | Show the desktop widget cards above the wallpaper (`Settings → Widgets`) |
| `widgets.clock` | `true` | Show the Clock card on the desktop |
| `widgets.weather` | `true` | Show the Weather card on the desktop |
| `widgets.system` | `true` | Show the System metrics card on the desktop |
| `widgets.calendar` | `false` | Show the Calendar card on the desktop |
| `widgets.music` | `false` | Show the Music player card on the desktop |
| `widgets.plugins` | `[]` | Widget-surface plugin ids placed as desktop cards (`Settings → Widgets`) |
| `widgets.layout.<card>.monitor` | `""` | Output name holding the card; empty means the `bar.monitor` output, else the leftmost |
| `widgets.layout.<card>.x` | card default | Integer from 0 to 20000: card position from the usable area origin |
| `widgets.layout.<card>.y` | card default | Integer from 0 to 20000: card position from the usable area origin |
| `widgets.layout.<card>.width` | card default | Integer card width in px, at least the card minimum (see Desktop widgets) |
| `widgets.layout.<card>.height` | card default | Integer card height in px, at least the card minimum (see Desktop widgets) |
| `widgets.style.<card>.background` | `"solid"` | Card background: `"solid"`, `"translucent"` or `"none"` |
| `widgets.style.<card>.opacity` | `0.6` | Fill opacity from 0.2 to 0.95, used only when the background is `"translucent"` |
| `widgets.style.<card>.scale` | `1` | Content scale multiplier from 0.75 to 1.5; the chrome never scales |
| `theme` | `"noir"` | Theme name, a file in `shell/themes/` or in `noir-shell/themes/` next to the config, also set from Settings |
| `motion.reduce` | `false` | Boolean: every transition is instant |
| `motion.speed` | `1` | Number from 0 to 3 (`0` is instant) |
| `motion.surfaces.<name>` | `1` | Number from 0 to 3 per surface (`bar`, `panel`, `popover`, `notification`, `osd`) |
| `motion.animators` | `true` | Boolean: panel motion on the render thread |

Two themes ship today: `noir` (dark) and `noir-light`. Settings rewrites `config.json` with two-space indent and keeps key order.

### Power

Idle hibernation is opt-in (`power.hibernate_on_idle: false` by default, `power.hibernate_after_minutes: 30`). When enabled, the shell arms a Wayland `IdleMonitor` with `respectInhibitors: true` and checks `logind` before requesting sleep:

- **Requirements:** compositor support for `ext_idle_notifier_v1`, `logind` `CanHibernate` returning `yes`, and an active `noir-lock` sleep delay inhibitor (`noir-lock.service`).
- **Failure behavior:** if `CanHibernate` is not `yes`, the `noir-lock` delay inhibitor is missing, or `Hibernate` is rejected (for example by a blocking `systemd-inhibit` lock), the shell logs the failure once and waits for the next idle interval before retrying.

### Blur

By default (`"bar": { "blur_backend": "region" }`), the shell blurs each translucent surface through the Wayland `ext-background-effect-v1` protocol (`BackgroundEffect.blurRegion`). Every bar, attached or floating panel, notification toast, sidebar plate, settings card and config card submits its own rounded plate region, so blur does not depend on compositor layer rules, does not blur shadow halos, and toggles without recreating the bar window.

For compositors without `ext-background-effect-v1`, set `"bar": { "blur_backend": "rule" }` (or pick **Compositor layer rule** in Settings → Bar). In rule mode, the shell sets the layer namespaces `noir-shell-bar`, `noir-shell-notifications`, `noir-shell-sidebar`, `noir-shell-settings-window` and `noir-shell-config-window` when blur is on (and `-noblur` when off). Add matching rules to the Umbriel config so the blur applies:

```toml
[[layer_rule]]
match.namespace = "^noir-shell-(bar|sidebar|settings-window|config-window)$"
blur = true
blur_ignore_alpha = 0.05
blur_popups = false
blur_optimized = false

[[layer_rule]]
match.namespace = "^noir-shell-notifications$"
blur = true
```

`blur` on `noir-shell-notifications` is optional because toast cards have a solid fill. `blur_ignore_alpha` must stay below `0.5`, or translucent plates are skipped. Adjust it by eye for the wallpaper. With `"bar": { "blur": false }` no region is attached, all surfaces use their `-noblur` namespace, and no rule is needed.

### Memory

The shell process holds about 860 MB of resident memory after it starts, and it does not grow with use. About 720 MB of that is anonymous memory, and on an integrated GPU the graphics buffers count as system RAM, so the GPU figure below is not extra on top of the RSS. Most of it is created by Qt Quick for each window and effect, not by the shell's JavaScript (the QML engine heap is about 33 MB).

`scripts/mem-profile.sh` prints one line for a running shell (`rss_mb`, `anon_pss_mb`, `gpu_resident_mb`, `threads`) from `/proc`, and `scripts/mem-compare.sh` restarts the user unit with each variant, waits for the memory to settle, and prints a table with a median per variant. It changes the user environment while it runs and restores it when it ends:

```bash
scripts/mem-compare.sh --runs 3 baseline basic:QSG_RENDER_LOOP=basic vulkan:QSG_RHI_BACKEND=vulkan
```

Measured on 2026-12-23 on an Intel Iris Xe iGPU with three monitors and the four-bar layout (the median of three runs for the first two rows, two runs plus earlier single readings for Vulkan, all MB):

| Variant | RSS | Anonymous | GPU resident | Threads |
|---|---|---|---|---|
| Default (OpenGL) | 861 | 722 | 612 | 135 |
| `QSG_RENDER_LOOP=basic` | 791 | 657 | 567 | 115 |
| `QSG_RHI_BACKEND=vulkan` | 660 to 790 | 530 to 650 | 1190 to 1590 | 53 to 72 |

- **`MALLOC_ARENA_MAX=2`:** no effect (RSS within 5 MB of the default).
- **Vulkan: not recommended.** It takes minutes to start, with the shell unresponsive meanwhile, and the readings vary between runs. The RSS drops but the GPU-resident memory doubles, and system-wide used memory stayed the same (about 24 MB apart), so the memory moved out of the shell's RSS instead of going away.
- **`QSG_RENDER_LOOP=basic`:** saves about 70 MB and 20 threads. It renders on the main thread, so heavy animations can stutter. Checked by eye on 2026-12-23 (shadows, animations, blur, transparency, bar, panels, sidebar, Settings window): no difference from the default. Look at your own heaviest animations before keeping it.
- **How to try one:** add `Environment=QSG_RENDER_LOOP=basic` to the `[Service]` section of the user unit and restart it. Remove the line to go back.

The memory is mostly the number of windows and effects. Wallpaper, sidebar, widgets and overlay windows each carry their own render context, which is what the sibling plans in the roadmap reduce.

### Compositor bridge

Workspaces, outputs, display positions, corner radius, blur, keybinds and session quit go through [noir-compat](https://github.com/noir-desktop/noir-compat), one CLI that speaks the Umbriel, Niri and Hyprland IPC and prints one normalized JSON. The shell starts its daemon (`noir-compat serve`) itself and reconnects when the daemon restarts.

Install it once, then restart the shell:

```bash
cargo install --git https://github.com/noir-desktop/noir-compat
```

The binary must be on the shell's `PATH`: `cargo install` lands it in `~/.cargo/bin`, and `./install.sh compat` in the noir-desktop checkout puts it in `~/.local/bin`. Without the binary the shell logs `noir-compat not found` and the workspace, output, keybind and session features stay empty.

### Wallpaper daemon

By default the wallpaper is painted by [noir-wallpaper](https://github.com/noir-desktop/noir-wallpaper), a small Rust process that writes the image into shared memory instead of keeping a Qt window and render context on every output. The shell starts it, sends the wallpaper, fit mode, background color and fade time over stdin, and restarts it if it exits (at most three times in 30 seconds, then the Qt windows take over for the session). Game mode hides the wallpaper through the same channel, and a right click on the wallpaper reaches the desktop menu as before.

Install it once, then restart the shell:

```bash
cargo install --git https://github.com/noir-desktop/noir-wallpaper
```

The binary lands in `~/.cargo/bin`, which the shell adds to `PATH` for this process. Without the binary the shell logs `noir-wallpaper not found in PATH, using Qt windows` and runs the Qt windows. Set `"wallpaper": { "engine": "qt" }` to choose the Qt windows on purpose.

- **SVG wallpapers** are not supported by the daemon. Selecting one shows an error in the Wallpaper page and keeps the previous wallpaper; use `"engine": "qt"` to use SVG files.
- **Optional protocols** (`wp_alpha_modifier_v1` for the fade, `wp_viewporter` and `wp_fractional_scale_v1` for fractional scale) are used when the compositor offers them. Without them the change is instant or the integer scale applies.

### Wallpaper carousel

Browse the wallpaper folder without leaving the keyboard. The carousel covers every output with the highlighted wallpaper and shows flat cards, a control bar and key hints on the focused output (the output that has the focus when it opens; the output named by `bar.monitor`, or the leftmost one, when the compositor does not answer). The carousel sits on the overlay layer, so it also covers an output that has a fullscreen window. Open it with `qs -c noir-shell ipc call wallpaper open`, flip it with `qs -c noir-shell ipc call wallpaper toggle`, or keep using the bar wallpaper item, the desktop menu entry, Personalization and Settings Home as before. `←` and `→` move the selection, `Home` and `End` jump to the ends, `Enter` keeps the highlighted one, `Esc` restores the previous wallpaper, `F` cycles the fit mode, and `/` or `Tab` focuses the filter field. The folder, the auto-change toggle and the interval live in Settings, Wallpaper. The window is opaque, so it needs no blur rule; if your Umbriel overlay still has a rule for `noir-shell-wallpaper-picker`, delete it.

Settings, Wallpaper has a Picker shortcut field (`wallpaper.keybind`) that does this for you. To bind it by hand instead, copy this fragment into your last-loaded Umbriel overlay, inside the `[keybinds]` table, replacing `super+shift+w` with a free key (`super+w` already toggles the sidebar). List the current bindings with `umbriel config get keybinds` first and pick one that is not taken:

```toml
"super+shift+w" = { action = "spawn qs -c noir-shell ipc call wallpaper toggle", allow_when_locked = false, repeat = false }
```

## Startup

Run the shell inside an Umbriel session. Pick the compositor autostart list or a systemd user unit. Both run the installed `qs` binary with a fixed config name.

### Autostart

Link the shell into the Quickshell config folder first:

```bash
mkdir -p ~/.config/quickshell && ln -s <path to the checkout>/shell ~/.config/quickshell/noir-shell
```

Add the start command to `general.autostart` in the private Umbriel overlay. Umbriel starts each entry once:

```toml
[general]
autostart = ["qs -n -c noir-shell"]
```

A plain array replaces the whole list, so repeat every entry you keep. Check the edit with:

```bash
umbriel config validate -c <file>
```

The `-n` flag makes a second start exit at once.

### systemd user unit

The unit restarts a crashed shell and writes to the user journal. Save it as `~/.config/systemd/user/noir-shell.service`:

```
[Unit]
Description=Noir Shell
PartOf=graphical-session.target
After=graphical-session.target
[Service]
Type=simple
ExecStart=/usr/bin/qs -n -c noir-shell
KillMode=process
Restart=on-failure
[Install]
WantedBy=graphical-session.target
```

Enable it with:

```bash
systemctl --user enable --now noir-shell.service
```

### Logs

Read the running instance with:

```bash
qs log -c noir-shell -t 50
qs log -c noir-shell -f
```

With two running instances, `-c noir-shell` selects the noir-shell one. A shell started by the unit also writes to the user journal:

```bash
journalctl --user -u noir-shell
```

Stop the shell with `qs kill -c noir-shell`.

### Restart

Autostart starts the shell once per compositor start. It does not restart a crashed shell. Use the systemd user unit for restart on failure.

### Switching from Noctalia

Run one shell at a time. Two bars stack on the same edge, and both shells draw a layer-shell bar. Only one process can own `org.freedesktop.Notifications` at a time, so the second shell fails to register its notification server. Both shells also claim the status notifier host, so tray icons split or duplicate.

Switch by editing the same overlay entries. Replace a list like:

```toml
autostart = ["noctalia", "polkit-agent", "clipboard-daemon", "launcher-daemon"]
```

with:

```toml
autostart = ["qs -n -c noir-shell", "polkit-agent", "clipboard-daemon", "launcher-daemon"]
```

Confirm Noctalia is stopped with:

```bash
pgrep -x noctalia; echo EXIT=$?
```

`EXIT=1` means it is not running.

## Development

```bash
qmltestrunner -input tests/tst_config.qml
```

Run any `tests/tst_*.qml` the same way. `qmltestrunner` comes with Qt 6 declarative tools. The theme file tests read files from disk, so run them with `QML_XHR_ALLOW_FILE_READ=1`.

To test output failure isolation, set `NOIR_SHELL_FAIL_OUTPUT` to a compositor output name before starting the shell:

```bash
NOIR_SHELL_FAIL_OUTPUT=eDP-1 qs -p shell
```

The shell logs `noir-shell: bar window <name> backed=<true|false>`, `noir-shell: bar failed <name> not visible`, `noir-shell: bar retry <name>` and `noir-shell: bar gave up <name>`. A failed output is retried after output-list changes and every five seconds up to three timer retries.

Motion numbers, the palette, the Lucide icon set and the shared QML core come from the [`noir-ui`](https://github.com/noir-desktop/noir-ui) submodule at `vendor/noir-ui` (pinned at `v0.7.0`, read through the `shell/ui` symlink). To bump it, check out the new tag inside `vendor/noir-ui` and commit the changed gitlink. A clone without `--recurse-submodules` leaves a dangling symlink and the shell fails at startup; run `git submodule update --init` in that case.

## Roadmap

Follow progress in the [issues](https://github.com/noir-desktop/noir-shell/issues). The surfaces that exist today are the only ones this README documents.

## Security

The shell opens no network listeners. It talks to the Wayland compositor through layer-shell windows. It uses the local PipeWire service for audio and BlueZ for Bluetooth discovery, pairing and connections. The vendored `noir-ui` submodule holds token and icon files only and runs no network code.

The shell reads its configuration, themes, the system clock and `~/.face`. It reads system metrics from `/proc/stat`, `/proc/meminfo`, `/proc/net/dev`, `/proc/uptime` and the CPU temperature sensor under `/sys/class/hwmon/`.

For disk use it runs `df -B1 --output=target,fstype,used,size` with fixed arguments and no shell. It maps only `/` and `/home`; any other mount is ignored and never shown in the picker. Pseudo filesystems (`tmpfs`, `devtmpfs`, `efivarfs`, `cgroup`, `cgroup2`, `squashfs`) are dropped before that filter. A mount that is unreadable (for example a stale `gvfs` path) makes `df` exit non-zero, but the rows that did arrive are still used; only an empty scan reports the disk as unavailable. The System panel shows the mount chosen in `system.disk.mount` (an absolute path, validated before use) as percent, used bytes or free bytes per `system.disk.mode`. For top processes it runs the bundled `shell/scripts/process-snapshot.bash` helper while at least one System panel is open, one subprocess per snapshot with fixed arguments and no shell. The helper prints the `/proc/uptime` stamp plus one tab-separated row per process (PID, start time, CPU ticks, resident pages, name). CPU percent is the tick delta between the last two snapshots divided by elapsed seconds and `CLK_TCK`, times 100, so it can exceed 100% on multi-core machines and 100% means one logical CPU. RSS is resident pages times `PAGESIZE`, including shared pages. New or reused PIDs show RSS at once and CPU after a second matching sample; exits, counter regressions and malformed rows drop only that CPU delta. Sampling starts immediately with the first open panel on the shared two-second cadence, shares one in-flight snapshot across outputs, and stops with the last closed panel.

The launcher and the Audio and Bluetooth settings buttons run their configured commands through `setsid`, with fixed arguments and no shell. Each session menu row runs its configured `session.commands.*` command only on activation.

The About page runs `xdg-open` on the configuration folder and `wl-copy` for diagnostics, both with fixed arguments and without a shell.

The Wi-Fi panel talks to the local NetworkManager service through the Quickshell Networking module. The shell does not log network names. The Wi-Fi settings button runs `wifi.settings_command` through `setsid` with fixed arguments and no shell.

The VPN panel lists NetworkManager VPN profiles with `nmcli -t -f NAME,UUID,TYPE connection show`, reads the active state with `nmcli -t -f UUID,TYPE,STATE connection show --active`, and connects or disconnects with `nmcli connection up uuid <uuid>` or `nmcli connection down uuid <uuid>`, all with fixed arguments and no shell. It reads the Tailscale state with `tailscale status --json` (a missing binary or a stopped daemon only hides the row) and switches it with `tailscale up` or `tailscale down`, also with fixed arguments and no shell. A profile enters an argument only as a validated UUID, never by name; the shell logs the program base name and the profile count, never a profile name, UUID or path. The VPN settings button runs `vpn.settings_command` through `setsid` with fixed arguments and no shell.

The shell talks to MPRIS players over the D-Bus session bus through the Quickshell module. It can play, pause, skip, seek and set the volume of any player. It shows player-supplied text as plain text. It loads a cover-art image from a `file:` or `https:` URL that the player reports, and rejects other schemes.

The opt-in media visualizer runs `cava -p <shell dir>/cava.conf` with fixed arguments and no shell while a visible placement exists during MPRIS playback. Cava reads the PipeWire default output mix; the shell parses its raw 24-band ASCII frames from standard output, drains standard error, and never logs the stream. Capture stops on pause, on disable, or when the last eligible surface disappears; the shell sends SIGTERM on stop and SIGKILL if the same process still runs one second later. Spectrum frames never touch the disk.

The Brightness panel runs `busctl` (logind `SetBrightness`), `ddcutil` and `wlsunset` through `setsid` with fixed arguments and no shell. It reads the backlight from `/sys/class/backlight/` and never writes the `brightness` sysfs file. The user types no value that reaches an argument list.

The update check keeps its own database copy: `checkupdates` (from `pacman-contrib`) downloads the pacman sync databases, the configured AUR helper (`paru` or `yay`) answers its own RPC, and `flatpak remote-ls` reads the Flatpak remote metadata. The only other remote host is `archlinux.org`, over HTTPS, for the single news feed request to `https://archlinux.org/feeds/news`. The shell never runs `sudo`, never executes a package name, and renders package names, versions and news titles as plain text (`Text.PlainText`).

The default Update command connects to the repositories and remotes configured in the package managers. When both update steps are enabled, the terminal runs a fixed shell command with the validated AUR helper passed as an argument.

Plugins are trusted code: each adapter is a user-owned executable that runs with the user's permissions after an explicit enable. Native QML plugins run in the Quickshell process after explicit enablement and share a service across bar instances. Settings shows the trust boundary before enablement. The host discovers plugins in `$XDG_CONFIG_HOME/noir-shell/plugins` without starting them. Symlinked folders are followed so adapters can live in another checkout, but the link target must hold `manifest.json` and a user-owned executable `run` or readable native `Plugin.qml` (a missing or unreadable `Plugin.qml` reports `invalid native entry`; a native plugin that declares `launcher` also needs an executable `run`, otherwise it reports `not executable`); oversized manifests, other invalid entries and dangling links stay unavailable, and the host never downloads, installs or configures anything. It runs `./run` directly with a fixed argument vector, its own folder as the working directory, one JSON object on stdin, a five-second deadline and stdout capped at 32 KiB; standard error is discarded. It stops the adapter process group (TERM, then KILL after 250 ms) on timeout, disable and last panel close for foreground adapters, and ignores late results without replaying interrupted actions. Adapter titles, details and action labels render as plain text.

The Weather panel shows the forecast and the bar item shows the temperature. The only remote host is `api.open-meteo.com`, over HTTPS.
Forecasts come from `https://api.open-meteo.com/v1/forecast` with the fields the panel draws. It receives the configured coordinates and the user IP address. The request starts at shell start and then every `weather.refresh_minutes` while `bar.weather` is true and a location is set. With `bar.weather: false` the request starts only when the Weather panel opens. The shell never detects the location, and the data never touches the disk.

Settings pages write `config.json`. They write only the keys `theme`, `bar.height`, `wallpaper.fit`, `profile.name`, `profile.avatar`, the `power` hibernation keys, the `battery` keys, the `media.visualizer` keys, the `widgets` keys and the `plugins.enabled` toggles, and they never overwrite a file that holds invalid JSON. The System panel display settings write only the `system.disk` and `system.cards` keys, under the same rule. They run `ls` with fixed arguments and no shell to list theme files in `shell/themes/` and the user `themes/` directory. The Personalization page runs `zenity --file-selection` with fixed arguments and no shell to pick the avatar image; the picked path is validated before use and never reaches an argument list.

The notification service owns `org.freedesktop.Notifications` on the session bus and receives text from any local program. It renders app names, titles, bodies and action labels as plain text. It invokes the action supplied by the sending program without running an external command. The notification log records ids, app names and close reasons.

The shell reads application-provided tray data (icons, titles, tooltips and menus) over D-Bus from any app that registers a StatusNotifierItem. It shows all text as plain text and loads icons only as images (`image://icon/`, `image://qsimage/` or an image file under `/usr` or the home directory). It never runs menu text as code and logs counts only.

Startup runs no shell. The autostart line or the unit runs `qs` with the fixed config name `noir-shell`. Startup opens no new listener.
The user runs the `ln -s` step once to link the checkout into the Quickshell config folder.

The shell runs `umbriel subscribe workspaces` with fixed arguments and no shell to list workspaces, and it runs `umbriel msg workspace-switch` through `setsid` when a workspace dot is activated. Both commands take only values read from the compositor snapshot, validated before use, and the switch command runs only on activation.

Screenshots copy to `wl-copy -t image/png` by default and never touch the disk unless saving to disk is enabled or Save is pressed in the editor. The only shell in the capture path is a fixed `sh -c` pipeline whose script never changes: every path travels as a positional parameter, never interpolated into shell code (Quickshell process stdin is text-only, so piping grim into wl-copy needs that shell). `umbriel focused-window` runs only for window capture, and the window title never reaches a command line: only the parsed `x,y WxH` geometry does. Disk writes go through `mkdir -p` and `cp` with fixed arguments into the validated screenshot directory.

Idle hibernation runs `id -u` and `busctl --system --timeout=5s --json=short call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager` (`CanHibernate`, `ListInhibitors`, `Hibernate`) with fixed argument arrays and no shell, only when `power.hibernate_on_idle` is enabled and an idle interval expires.

The shell reads the battery charge and health through the Quickshell UPower module and sets the power profile through its `PowerProfiles` singleton. It reads the cycle count from `cycle_count` under `/sys/class/power_supply/` (the device name is validated before it builds the path) and runs `powerprofilesctl get` once at startup through `setsid` with fixed arguments and no shell to detect an unavailable `power-profiles-daemon`. It never runs `powerprofilesctl set`.

## Contributing

This is a personal experiment, and pull requests are not open yet. Questions and ideas are welcome in the [issues](https://github.com/noir-desktop/noir-shell/issues).

## Acknowledgements

Inspired by [Noctalia](https://github.com/noctalia-dev/noctalia). Architecture notes compare [Dux Shell](https://github.com/duxlabs-dev/dux-shell) and [Mandara](https://github.com/theHamdiz/mandara). These projects are independent and not affiliated with noir-shell. Weather data by Open-Meteo.com (CC BY 4.0, free for non-commercial use).

## License

MIT. See [LICENSE](LICENSE).
