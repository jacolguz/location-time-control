# Location & Time Control

**English** | [Español](README.es.md)

A lightweight, customizable utility mod for Factorio that combines your current location, planetary clock, game speed control and simulation pause in a compact, vanilla-style interface.

Designed to integrate naturally into Factorio's interface while minimizing CPU usage and UPS impact.

## Features

### Location

- Displays the icon and name of the location you are currently viewing.
- Follows remote view rather than your character's physical location.
- Supports planets, surfaces and space platforms.
- Displays the platform name, current orbit or travel destination.
- Detects changes in travel direction between space locations.
- Optionally opens Factoriopedia by clicking the location icon.

### Planetary clock

- Displays local planetary time in 24-hour format.
- Automatically follows the surface you are viewing.
- Displays the local time of the orbited planet when viewing a space platform in orbit, provided its surface is available.
- Indicates unavailable time with a dimmed `--:--` display.
- Visually distinguishes frozen day/night cycles.
- Supports fixed and dynamic clock precision.

#### Clock precision

Choose between fixed intervals of 1, 5, 10, 15, 20, 30 or 60 minutes, or enable Dynamic mode.

Dynamic precision automatically selects an appropriate interval of 5, 10, 15, 20 or 30 minutes based on the length of the planetary day, independently of simulation speed.

The default precision is 1 minute.

### Simulation controls

- Pause and resume the simulation without entering the map editor.
- Halve or double the current simulation speed.
- Switch between normal speed and the previous speed.
- Configure the maximum speed from x2 to x128.
- Automatically reflect speed changes made outside the mod.

The minimum speed is /8, and the default maximum is x16.

The speed indicator uses three colors:

| Color | Simulation speed |
|---|---|
| White | Normal speed (x1) |
| Light blue | Below normal speed |
| Amber | Above normal speed |

### Keyboard shortcuts

| Action | Default shortcut |
|---|---|
| Pause / resume simulation | Alt + Pause |
| Halve simulation speed | Shift + Numpad − |
| Double simulation speed | Shift + Numpad + |
| Toggle normal / previous speed | Shift + Numpad * |

All shortcuts can be reassigned in Factorio's control settings.

The default speed shortcuts follow Factorio's native map editor bindings. The mod does not execute its speed shortcuts while the map editor controller is active, avoiding duplicate actions.

### Customization

The interface can be individually customized by each player through the mod settings.

| Setting | Default |
|---|---|
| Show current location | Enabled |
| Show location icon | Enabled |
| Open Factoriopedia from the icon | Disabled |
| Show location name | Enabled |
| Show planetary clock | Enabled |
| Clock precision | 1 minute |
| Show simulation controls | Enabled |
| Show pause button | Enabled |
| Experimental remote camera movement | Disabled |

The maximum simulation speed is a global setting.

Individual preferences are preserved when their parent settings are disabled. Keyboard shortcuts remain available to authorized players even when simulation controls are hidden.

### Experimental remote camera movement

An optional feature allows you to move the remote camera while the simulation is paused.

Each press of a movement key moves the camera two tiles without advancing the simulation.

This feature has some limitations:

- Only available in remote view.
- Holding a movement key does not provide continuous movement.
- Native inventories and entity interfaces remain restricted while paused.
- Normal character movement is unaffected.

This feature is disabled by default.

## Multiplayer

Location & Time Control supports multiplayer.

- Only administrators can change simulation speed or pause and resume the simulation.
- All players can view their current location, planetary time and simulation speed.
- Interface preferences are configured individually.
- Non-administrators retain the color-coded speed indicator, with simulation controls disabled.
- Players observing the same surface with the same clock precision share clock calculations.

Multiplayer functionality has been tested in a two-player LAN session.

## Performance

Location & Time Control is designed to minimize its impact on simulation performance.

Its implementation includes:

- Adaptive clock scheduling based on the next required display update.
- Shared clock calculations across players observing the same surface.
- Conditional registration of per-tick clock events.
- Cached GUI references and location information.
- GUI updates only when displayed values change.
- Event-driven updates where supported by the Factorio API.
- Lightweight periodic checks for external simulation changes.
- No periodic scanning of entities, chunks or unobserved platforms.

General state checks run every six simulation ticks. Clock sampling is scheduled adaptively, with a maximum safety interval of 60 simulation ticks to detect external changes to planetary time and day length.

No third-party libraries are required.

## Compatibility

- **Factorio:** 2.1.25 or later within the 2.1 series.
- **Space Age:** Supported, but not required.
- **Single-player:** Supported.
- **Multiplayer:** Supported.
- **Remote view:** Supported.
- **Additional planet mods:** Supported by design through Factorio's native surface and space location APIs, although individual planet mods have not been tested.

Other mods that control simulation speed, pause or display planetary time may introduce duplicate interface elements or conflicting keyboard shortcuts.

## Languages

Full in-game localization is available in 14 languages.

| Language | Language |
|---|---|
| English | Japanese |
| Spanish | Korean |
| German | Brazilian Portuguese |
| French | Polish |
| Russian | Italian |
| Simplified Chinese | Ukrainian |
| Czech | Turkish |

Translation corrections and improvements are welcome.

## Installation

Install Location & Time Control through Factorio's built-in mod browser.

For manual installation, place the ZIP archive in your Factorio mods directory without extracting it.

On Windows, the default directory is:

`%APPDATA%\Factorio\mods`

The mod can be added to an existing save. Backing up your save before installing or removing mods is recommended.

## Removal and recovery

Before removing the mod, resume the simulation and restore normal speed (x1).

If the simulation is paused while the regular pause button is hidden, a recovery button becomes available to authorized players.

Alternatively, use the following command:

`/ltc-resume`

Only administrators can execute this command in multiplayer.

If the mod was removed while the simulation was paused and cannot be resumed normally, reinstall it and use the recovery controls.

## Development

The project uses Lua and Factorio's native runtime and prototype APIs.

| File or directory | Purpose |
|---|---|
| `control.lua` | Event handling, interface and simulation controls |
| `data.lua` | GUI styles, fonts, sprites and keyboard shortcuts |
| `settings.lua` | Mod settings |
| `scripts/model.lua` | Location resolution and clock calculations |
| `scripts/clock.lua` | Adaptive clock scheduler and shared subscriptions |
| `locale/` | In-game localization |
| `tests/` | Standalone Lua tests |

Automated tests cover clock calculations, scheduling, simulation controls, interface behavior and shared clock subscriptions.

These tests complement in-game validation and do not require a running Factorio instance.

Official API documentation: [Factorio Lua API](https://lua-api.factorio.com/2.1.25/).

## Feedback and contributions

Bug reports, suggestions, translation improvements and code contributions are welcome.

When reporting an issue, please include your Factorio version, mod version, relevant mod settings and the steps needed to reproduce the problem.

## Acknowledgements

Inspired in part by [Time Tools](https://mods.factorio.com/mod/TimeTools) for its speed controls and [It's About Time!](https://mods.factorio.com/mod/its-about-time) for its planetary clock and dynamic precision concept.

## License

Copyright © 2026 jacolguz.

Location & Time Control is licensed under the GNU General Public License, version 3 or (at your option) any later version (`GPL-3.0-or-later`).

See [LICENSE](LICENSE) for the full license text and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for third-party notices.
