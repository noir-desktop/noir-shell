# Startup

Run the shell from the compositor autostart list or a systemd user unit, read its logs and switch from Noctalia.

Run the shell inside an Umbriel session. Pick the compositor autostart list or a systemd user unit. Both run the installed `qs` binary with a fixed config name.

## Autostart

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

## systemd user unit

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

## Logs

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

## Restart

Autostart starts the shell once per compositor start. It does not restart a crashed shell. Use the systemd user unit for restart on failure.

## Switching from Noctalia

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
