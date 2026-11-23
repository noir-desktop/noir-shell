## Platform

desktop: Wayland shell for Umbriel

## Stack

Quickshell and QML in one process; JSON theme variants. Verify protocol and service support against the exact Umbriel setup.

## Users

Fernando, the maintainer and daily Umbriel user. He wants a clean shell with only the surfaces he uses.

## Product Purpose

Noctalia v5 did not fit the interface Fernando wanted after he had preferred Noctalia v4. Noir Shell tests whether a smaller, self-directed interface can serve his daily setup. Success means using its MVP surfaces in his normal Umbriel session.

## Positioning

Noir Shell is a personal, open-source alternative shaped around a narrow workflow. Noctalia, Dux Shell, and Mandara remain comparison references. Noir Shell does not claim feature parity or broader capability.

## Operating Context

Run in Fernando's Umbriel Wayland session. Start manually during development. Validate each surface on the real setup. Add startup integration after the surfaces stabilize.

## Capabilities and Constraints

The MVP includes a bottom bar, individual Wi-Fi/Bluetooth/audio panels, notifications, date/time/calendar, and customizable themes. Umbriel is the only initial target. Launcher is deferred as the first plugin, Noir Launcher. Theme files use JSON under `$XDG_CONFIG_HOME/noirshell/themes`.

## Brand Commitments

Product name: Noir Shell. Default theme label: Noir. The public project uses the MIT license and English documentation. The project does not promise adoption by other users.

## Evidence on Hand

The maintainer preferred Noctalia v4 and did not adapt to v5 after trying customization. Exact setup compatibility and performance are baseline pending.

## Product Principles

1. **Build for the maintainer's real workflow:** reject features without a demonstrated daily need.
2. **Test on Umbriel early:** do not infer compositor support from generic Wayland compatibility.
3. **Keep the first runtime small:** one process limits initial operational complexity.
4. **Preserve the last valid theme:** malformed user data must not blank the interface.
5. **Add plugins after core stability:** Noir Launcher will test the first extension point.

## Accessibility & Inclusion

Provide keyboard navigation, visible focus, meaningful accessible names, reduced-motion behavior, and contrast feedback. Theme users can apply low-contrast palettes after a warning. Document any accessibility limits imposed by QML or the host environment.
