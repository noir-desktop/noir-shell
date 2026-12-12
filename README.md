# Noir Shell

Noir Shell is a personal Wayland desktop shell for Umbriel, shaped around a clean daily workflow.

## Why

Fernando used Noctalia v4 and preferred its interface, but did not adapt to the v5 interface. Adjusting v5 did not restore the experience he wanted. Noir Shell explores a smaller shell that fits his daily use; Noctalia remains a capable alternative, but its broader interface is not the direction he wants for his own setup.

## Status

Early development. A bottom bar with a clock and a placeholder popup runs on every Umbriel output. No other surface exists yet. The runtime has been tried on the maintainer's Umbriel setup only.

## Planned scope

- Keep a bottom bar visible across active monitors and reserve its screen space.
- Open Wi-Fi, Bluetooth, and audio controls from their matching bar indicators.
- Show the date and time, with a monthly calendar that has no event integration.
- Display notifications with dismiss and open-destination actions.
- Load user-editable JSON theme variants, including dark and light palettes.

The first release targets Umbriel and uses Quickshell/QML in one process. The launcher is deferred to a later plugin named Noir Launcher. See [the product brief](docs/BRIEF.md) and [MVP scope](docs/MVP-SCOPE.md).

## Install

There is no package yet. Run the shell from a checkout. It needs [Quickshell](https://quickshell.org) 0.3.2 or later and a compositor that supports the layer-shell protocol (Umbriel is the only tested one).

## Usage

```bash
qs -p shell
```

The bar sits on the bottom edge of every output and reserves its height, so it can run next to another shell that uses the top edge. Click the bar to toggle the placeholder popup. Stop it with `Ctrl+C`. Saving a file in `shell/` reloads the running shell.

## Security

The shell currently opens no network listeners, runs no external commands, and reads no files. It talks only to the Wayland compositor (layer-shell windows) and reads the system clock. The planned shell will integrate with local D-Bus and desktop services for notifications, networking, Bluetooth, and audio. Review those access boundaries before implementing each surface and document the resulting behavior here.

## Contributing

The project is an early personal experiment. Contributions are not yet enabled; design decisions and implementation status are documented in `docs/`.

## Acknowledgements

Noir Shell takes inspiration from the author's experience with [Noctalia](https://github.com/noctalia-dev/noctalia) and compares architecture with [Dux Shell](https://github.com/duxlabs-dev/dux-shell) and [Mandara](https://github.com/theHamdiz/mandara). These projects are independent and are not affiliated with Noir Shell.

## License

MIT. See [LICENSE](LICENSE).
