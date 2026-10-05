# Zeigefinger

*German for "index finger".*

A native macOS menu-bar app that makes screen shares and recordings easier to follow: it highlights
your cursor, shows your clicks, spotlights or zooms what you point at, and puts your webcam on screen.
It works with every sharing or recording app, with no plugins and no setup.

## Features

- **Cursor Highlight**: a circle or rounded square around the pointer, filled or outlined, in any color
  and size. Fades out when the pointer rests or while you type.
- **Click Ripple**: an animated ring on every click, with separate colors for left and right.
- **Spotlight**: dims the screen except a soft circle around the pointer.
- **Zoom Screen**: magnifies the area around the pointer, 1.5× to 4×, following it smoothly.
- **Webcam Bubble**: your camera in a draggable circle or rounded rectangle that snaps to the screen
  corners. Mirroring, camera picker (incl. Continuity Camera) and a Liquid Glass rim.
- **Global shortcuts**: ⌃⌥C, ⌃⌥R, ⌃⌥S, ⌃⌥Z and ⌃⌥W toggle each feature from any app; all rebindable.

## How it works

Zeigefinger draws its effects in transparent, click-through windows on top of everything, on every
display and Space. Any **full-screen** share or recording made through macOS, such as Zoom, Teams, Meet,
QuickTime or OBS, captures them automatically. Sharing a single window or app doesn't include them.

Everything runs locally: no analytics, no tracking, and nothing you show or do leaves your Mac.

## Permissions

On first launch, a short onboarding walks through the features and ends with the permissions, so you
can allow them in one place; Show Onboarding in the menu brings it back. Otherwise they are requested when you first turn on the feature that needs them.

| Feature | Permission |
|---|---|
| Cursor Highlight, Click Ripple, Spotlight | none |
| Webcam Bubble | Camera |
| Zoom Screen | Screen Recording |

## Requirements

- macOS 26 (Tahoe) or newer
- To build: Xcode 26 or newer, used only as the toolchain (`sudo xcode-select --switch /Applications/Xcode.app`),
  and [mise](https://mise.jdx.dev). There is no Xcode project; everything builds with SwiftPM and `just`.

## Build and run

```sh
mise trust && mise install   # installs just
just dev-cert                # once: a local signing identity, so permissions survive rebuilds
just run                     # build, sign and launch Zeigefinger.app
just test                    # unit tests
```

Run `just` to list all recipes.

## Documentation

- [Requirements](docs/REQUIREMENTS.md): features, success criteria, answered questions
- [Plan](docs/PLAN.md): architecture, phases and status
- [Decisions](docs/DECISIONS.md): the decisions behind the stack, and why
