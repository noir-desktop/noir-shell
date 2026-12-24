# Keybindings and media keys

Compositor key fragments for the shell IPC targets, and how to debug a key that does nothing.

## Hardware media keys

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
