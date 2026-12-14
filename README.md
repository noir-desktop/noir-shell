# noir-shell

Opening a terminal to check Claude Code usage interrupts work in Umbriel. The maintainer wanted the usage and reset time next to the clock and system controls he already uses.

noir-shell is a small Wayland desktop shell for Umbriel, built with Quickshell.

> Early development. The bar includes Overview, System, Wi-Fi, Bluetooth, Audio, session controls and AI usage.

## Install

There is no package yet. Run it from a checkout. You need:

- [Quickshell](https://quickshell.org) 0.3.2 or later
- A Wayland compositor with the layer-shell protocol (the maintainer tests on Umbriel and Niri)
- The Inter font, which the bar uses for the clock

## Usage

```bash
git clone git@github.com:noir-desktop/noir-shell.git
cd noir-shell
qs -p shell
```

A 34 px bar appears on the bottom edge of every output and reserves its height. Click the clock to open the Overview popover. On bars at least 1400 px wide, the center shows CPU, memory and network values; click that group to open the System panel. Press `Ctrl+C` to stop. Saving a file in `shell/` reloads the running shell.

### Wi-Fi

Open the Wi-Fi item to switch the radio on or off and connect to or disconnect from networks. The panel groups connected, saved and available networks. It keeps the available network list current while open. The scan indicator ends after ten seconds. Use **Wi-Fi settings** to enter a password for a new secured network.

### AI usage

The bar shows how much quota the selected AI provider has used and when it resets. Open the item to see usage windows for Claude Code, Codex, Antigravity or Muse. Click a tab to change the bar source. Middle-click the bar item to cycle through the enabled providers.

Each provider uses its own login. Open Claude Code or Codex to renew an expired session. Antigravity and Muse need their CLIs (`agy` and `muse`) on Quickshell's `PATH`. After an Antigravity failure, the shell waits five minutes before it runs `agy` again.

Refresh the panel to update all enabled providers. If an outdated Claude Code User-Agent causes HTTP 429, update `ai_usage.claude_user_agent` in `config.json` to match the installed CLI.

### Configuration

The shell reads `$XDG_CONFIG_HOME/noir-shell/config.json` (`~/.config/noir-shell/config.json` by default) and reloads it when it changes. Every key is optional, and an invalid file falls back to the defaults.

| Key | Default | Meaning |
|---|---|---|
| `bar.height` | `34` | Bar height in pixels |
| `bar.blur` | `true` | Blur the wallpaper behind the bar (needs the Umbriel rule below) |
| `bar.metrics` | `true` | Show the CPU, memory and network group in the center of wide bars |
| `audio.settings_command` | `["pavucontrol"]` | Mixer command run from the Audio panel's "Audio settings" button |
| `wifi.settings_command` | `["nm-connection-editor"]` | Wi-Fi settings command, a non-empty array of non-empty strings |
| `bluetooth.settings_command` | `["blueman-manager"]` | Bluetooth manager command run from the Bluetooth panel's "Bluetooth settings" button |
| `ai_usage.show_codex` | `true` | Show and poll Codex, a boolean |
| `ai_usage.show_agy` | `true` | Show and poll Antigravity, a boolean |
| `ai_usage.show_muse` | `true` | Show and poll Muse, a boolean |
| `ai_usage.bar_provider` | `"claude"` | Initial bar source: `claude`, `codex`, `agy` or `muse`. Falls back to Claude if the configured provider is off |
| `ai_usage.poll_minutes` | `5` | Poll interval in minutes, an integer from 2 to 60 |
| `ai_usage.claude_user_agent` | `"claude-cli/2.1.281 (external, cli)"` | Claude usage User-Agent, 1 to 200 printable ASCII characters without quotes or backslashes |
| `launcher.command` | `["noir-launcher-toggle"]` | Launcher command, a non-empty array of strings, run when the launcher button is activated |
| `session.commands.lock` | `["noir-lock"]` | Lock command, run when the Lock row is activated (each value is a non-empty array of strings) |
| `session.commands.sleep` | `["systemctl", "suspend"]` | Sleep command, run when the Sleep row is activated |
| `session.commands.restart` | `["systemctl", "reboot"]` | Restart command, run when the Restart row is activated |
| `session.commands.shutdown` | `["systemctl", "poweroff"]` | Shutdown command, run when the Shutdown row is activated |
| `session.commands.logout` | `["umbriel", "msg", "session-quit", "skip-confirmation"]` | Logout command, run when the Logout row is activated |
| `theme` | `"noir"` | Theme name, a file in `shell/themes/` or in `noir-shell/themes/` next to the config |

Two themes ship today: `noir` (dark) and `noir-light`.

### Blur

The bar draws its strip with the background color at 50% opacity, and Umbriel blurs the wallpaper behind it. The shell sets the layer namespace `noir-shell-bar`; add this rule to the Umbriel config so the blur applies (the popups of the bar blur too):

```toml
[[layer_rule]]
match.namespace = "^noir-shell-bar$"
blur = true
blur_ignore_alpha = 0.3
blur_popups = true
```

`blur_ignore_alpha` must stay below `0.5`, or the 50% strip is skipped. Adjust it by eye for the wallpaper. With `"bar": { "blur": false }` the strip is the opaque background color and no rule is needed.

## Development

```bash
qmltestrunner -input tests/tst_config.qml
```

Run any `tests/tst_*.qml` the same way. `qmltestrunner` comes with Qt 6 declarative tools. The theme file tests read files from disk, so run them with `QML_XHR_ALLOW_FILE_READ=1`.

## Roadmap

Planned surfaces include the Wi-Fi panel and notifications. Follow progress in the [issues](https://github.com/noir-desktop/noir-shell/issues). The surfaces that exist today are the only ones this README documents.

## Security

The shell opens no network listeners. It reads the system clock and the files above (`config.json` and the theme files), plus `/proc/stat`, `/proc/meminfo`, `/proc/net/dev` and `/proc/uptime` for the system values, the CPU temperature sensor under `/sys/class/hwmon/`, and the user's `~/.face` avatar image in the Overview profile card, talks to PipeWire (through the Quickshell PipeWire module) for audio devices and streams, talks to BlueZ (through the Quickshell Bluetooth module) for the radio state, discovery and device connect, disconnect and pair actions, and talks to the Wayland compositor through layer-shell windows. It runs `df -B1 --output=used,size /` for disk use and `ps -eo comm=,pcpu= --sort=-pcpu` for the top processes, both with fixed arguments and no shell; `ps` runs only while the System panel is open. It runs the configured `launcher.command`, `audio.settings_command` or `bluetooth.settings_command` through `setsid` when activated, with fixed arguments and no shell. It runs the five configured `session.commands.*` commands (fixed arguments, no shell) only when a session menu row is activated. Planned panels will use additional local D-Bus services, and this section will document each one before it ships.

The AI usage service calls `api.anthropic.com` over HTTPS every `ai_usage.poll_minutes` minutes and on manual refresh. It reads `~/.claude/.credentials.json` without writing the file, copying it, or refreshing the token. The token goes to `curl` through standard input and stays out of the process arguments. The shell logs the usage state and percentage. It keeps tokens, headers and response bodies out of the logs. The gear opens the shell configuration with `xdg-open`.

Codex polls `chatgpt.com` over HTTPS and reads `~/.codex/auth.json` without writing to it. The shell passes the access token and account ID to `curl` through standard input. It keeps both out of process arguments and logs.

The shell runs `agy -p "/quota" --output-format json` and `muse usage --json` using fixed arguments, without a shell. Each CLI handles its own authentication. The shell reads neither CLI's tokens and logs neither CLI's output. A provider turned off in the configuration is never polled.

The Wi-Fi panel talks to the local NetworkManager service through the Quickshell Networking module. The shell does not log network names. The Wi-Fi settings button runs `wifi.settings_command` through `setsid` with fixed arguments and no shell.

## Contributing

This is a personal experiment, and pull requests are not open yet. Questions and ideas are welcome in the [issues](https://github.com/noir-desktop/noir-shell/issues).

## Acknowledgements

Inspired by [Noctalia](https://github.com/noctalia-dev/noctalia). Architecture notes compare [Dux Shell](https://github.com/duxlabs-dev/dux-shell) and [Mandara](https://github.com/theHamdiz/mandara). These projects are independent and not affiliated with noir-shell.

## License

MIT. See [LICENSE](LICENSE).
