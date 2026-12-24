# Memory and performance

What the shell holds in memory and what changes it.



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
