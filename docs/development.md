# Development

Tests, output failure isolation and the noir-ui submodule.

```bash
qmltestrunner -input tests/tst_config.qml
```

Run any `tests/tst_*.qml` the same way. `qmltestrunner` comes with Qt 6 declarative tools. The theme file tests read files from disk, so run them with `QML_XHR_ALLOW_FILE_READ=1`.

To test output failure isolation, set `NOIR_SHELL_FAIL_OUTPUT` to a compositor output name before starting the shell:

```bash
NOIR_SHELL_FAIL_OUTPUT=eDP-1 qs -p shell
```

The shell logs `noir-shell: bar window <name> backed=<true|false>`, `noir-shell: bar failed <name> not visible`, `noir-shell: bar retry <name>` and `noir-shell: bar gave up <name>`. A failed output is retried after output-list changes and every five seconds up to three timer retries.

Motion numbers, the palette, the Lucide icon set and the shared QML core come from the [`noir-ui`](https://github.com/noir-desktop/noir-ui) submodule at `vendor/noir-ui` (pinned at `v0.13.0`, read through the `shell/ui` symlink). To bump it, check out the new tag inside `vendor/noir-ui` and commit the changed gitlink. A clone without `--recurse-submodules` leaves a dangling symlink and the shell fails at startup; run `git submodule update --init` in that case.
