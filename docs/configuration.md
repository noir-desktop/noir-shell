# Configuration

Every key of `config.json`, plus idle hibernation and blur.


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

## Power

Idle hibernation is opt-in (`power.hibernate_on_idle: false` by default, `power.hibernate_after_minutes: 30`). When enabled, the shell arms a Wayland `IdleMonitor` with `respectInhibitors: true` and checks `logind` before requesting sleep:

- **Requirements:** compositor support for `ext_idle_notifier_v1`, `logind` `CanHibernate` returning `yes`, and an active `noir-lock` sleep delay inhibitor (`noir-lock.service`).
- **Failure behavior:** if `CanHibernate` is not `yes`, the `noir-lock` delay inhibitor is missing, or `Hibernate` is rejected (for example by a blocking `systemd-inhibit` lock), the shell logs the failure once and waits for the next idle interval before retrying.

## Blur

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
