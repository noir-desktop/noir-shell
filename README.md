# Noir Shell

Noir Shell is a personal Wayland desktop shell for Umbriel, shaped around a clean daily workflow.

## Why

Fernando used Noctalia v4 and preferred its interface, but did not adapt to the v5 interface. Adjusting v5 did not restore the experience he wanted. Noir Shell explores a smaller shell that fits his daily use; Noctalia remains a capable alternative, but its broader interface is not the direction he wants for his own setup.

## Status

Design phase. No installable build or runtime behavior is available yet.

## Planned scope

- Keep a bottom bar visible across active monitors and reserve its screen space.
- Open Wi-Fi, Bluetooth, and audio controls from their matching bar indicators.
- Show the date and time, with a monthly calendar that has no event integration.
- Display notifications with dismiss and open-destination actions.
- Load user-editable JSON theme variants, including dark and light palettes.

The first release targets Umbriel and uses Quickshell/QML in one process. The launcher is deferred to a later plugin named Noir Launcher. See [the product brief](docs/BRIEF.md) and [MVP scope](docs/MVP-SCOPE.md).

## Install

No installation is available while the project is in the design phase.

## Usage

No runnable commands are available yet. Development will start manually, alongside the existing shell, and each surface will be validated on the maintainer's Umbriel setup.

## Security

This repository has no executable code yet, so it currently opens no network listeners, runs no shell commands, and reads no runtime data. The planned shell will integrate with local Wayland, D-Bus, and desktop services for notifications, networking, Bluetooth, and audio. Review those access boundaries before implementation and document the resulting behavior here.

## Contributing

The project is an early personal experiment. Contributions are not yet enabled; design decisions and implementation status are documented in `docs/`.

## Acknowledgements

Noir Shell takes inspiration from the author's experience with [Noctalia](https://github.com/noctalia-dev/noctalia) and compares architecture with [Dux Shell](https://github.com/duxlabs-dev/dux-shell) and [Mandara](https://github.com/theHamdiz/mandara). These projects are independent and are not affiliated with Noir Shell.

## License

MIT. See [LICENSE](LICENSE).
