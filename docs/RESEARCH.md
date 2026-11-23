# Noir Shell - Research

> **Status:** reviewed for discovery
> **Research date:** 2026-11-23

## Research question

Can a small Quickshell/QML Wayland shell provide the author's preferred daily surfaces on Umbriel without reproducing a larger shell's feature set?

## Method and limits

Reviewed project documentation and source repositories for Noctalia, Dux Shell, Mandara, Caelestia, Waybar, and AGS. Checked the local Dux Shell checkout at commit `ead2e7406`. Compared documented architecture and features. No benchmark or graphical integration test was run as part of this research. Star counts and repository activity are time-sensitive and are intentionally omitted from this project decision.

## Comparable projects

| Project | Observed approach | Relevance to Noir Shell |
|---------|-------------------|------------------------|
| [Noctalia](https://github.com/noctalia-dev/noctalia) | Native C++ application with integrated event loop, Wayland surfaces, D-Bus, timers, and a plugin system | Product and interaction reference; the author preferred v4 but did not adapt to v5 |
| [Dux Shell](https://github.com/duxlabs-dev/dux-shell) | Quickshell/QML UI with Go services and a CLI/backend component | Useful comparison for the cost of splitting UI and services |
| [Mandara](https://github.com/theHamdiz/mandara) | Rust application with a primary supervisor, shell surfaces, Studio, and helper processes | Useful comparison for a supervisor and multi-process model |
| [Caelestia](https://github.com/caelestia-dots/shell) | Quickshell/QML modules and animated shell surfaces | Reference for building rich shell UI with Quickshell |
| [Waybar](https://github.com/Alexays/Waybar) | C++ status bar with compositor and module integrations | Reference for bar scope and the cost of compositor-specific integration |
| [AGS](https://github.com/Aylur/ags) | TypeScript and GTK ecosystem with Astal and Gnim | Alternative UI/toolkit direction, not selected for this project |

## Architecture observations

- Noctalia uses a native C++ application and its own UI/rendering infrastructure. Its architecture is substantially broader than this MVP requires. [Architecture](https://github.com/noctalia-dev/noctalia/blob/main/ARCHITECTURE.md)
- Dux Shell uses Quickshell/QML for UI and separates Go services and CLI/backend responsibilities. [Repository structure](https://github.com/duxlabs-dev/dux-shell#repository-structure) · [Core](https://github.com/duxlabs-dev/dux-shell/blob/master/core/README.md)
- Mandara's application entry point describes a primary supervisor and separately managed shell UI, Studio, and helper processes. [Application entry point](https://github.com/theHamdiz/mandara/blob/main/crates/mandara-app/src/main.rs)
- Layer-shell surfaces and exclusive zones are central to a bar that reserves desktop space. Workspace access and system controls depend on protocols and local service APIs. These must be verified against the exact Umbriel and Quickshell versions before the implementation assumes support.
- QML uses its own component and property system. It is not browser CSS. User themes can still use JSON semantic color tokens bound to QML components.

## Project-specific implications

1. A single process is a reasonable first experiment because the initial surface set is small. Component failure isolation must be tested.
2. Quickshell/QML minimizes custom rendering and gives the project a direct path to shell surfaces. It does not prove Umbriel protocol support.
3. The project's differentiator is personal fit and deliberate scope, not missing functionality in the ecosystem.
4. Each surface should be tested on the author's Umbriel setup while Noctalia remains available. Notification ownership tests need special handling because Noctalia currently owns `org.freedesktop.Notifications`.
5. The first P0 implementation spike should verify layer-shell placement and exclusive-zone reservation, indicator popover anchoring, workspace support if needed, and access to network, Bluetooth, audio, and notification services.

## Technical uncertainty

| Question | Current state | Required evidence |
|----------|---------------|-------------------|
| Does the installed Quickshell build support the required Umbriel layer-shell behavior? | Unverified | Minimal bottom surface on the actual session |
| Can the bar reserve height on every active monitor? | Unverified | Inspect work-area behavior on the actual display layout |
| Does Quickshell expose the needed Umbriel workspace protocol? | Unverified; workspace feature is P1 | Test the installed versions and record protocol/API behavior |
| Which local APIs control Wi-Fi, Bluetooth, and audio? | Unverified in the project implementation | Inspect available session services and test a change from the shell |
| How will notifications coexist with Noctalia? | Noctalia currently owns `org.freedesktop.Notifications` | Test mock UI with Noctalia running, then real ownership with Noctalia temporarily stopped and restored |
| What is the runtime cost of one process? | No measurements | Measure idle CPU/RAM and interaction response after a stable prototype |

## Decision

Proceed with Quickshell/QML and one process as a hypothesis for the initial implementation. The Umbriel compatibility spike is a prerequisite for assuming that the required integrations are viable. If a protocol is unavailable, reassess the affected feature before introducing a larger backend architecture.

## Sources

- [Noctalia architecture](https://github.com/noctalia-dev/noctalia/blob/main/ARCHITECTURE.md)
- [Noctalia scope](https://github.com/noctalia-dev/noctalia/blob/main/SCOPE.md)
- [Noctalia Umbriel documentation](https://docs.noctalia.dev/umbriel/)
- [Dux Shell repository structure](https://github.com/duxlabs-dev/dux-shell#repository-structure)
- [Dux Shell core README](https://github.com/duxlabs-dev/dux-shell/blob/master/core/README.md)
- [Mandara application entry point](https://github.com/theHamdiz/mandara/blob/main/crates/mandara-app/src/main.rs)
- [Caelestia shell](https://github.com/caelestia-dots/shell/blob/main/shell.qml)
- [Waybar repository](https://github.com/Alexays/Waybar)
- [AGS repository](https://github.com/Aylur/ags)
