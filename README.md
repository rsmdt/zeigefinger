# Zeigefinger

A native macOS menu-bar app that makes any screen share look like a professional presentation:
cursor highlight, click feedback, spotlight, zoom and an on-screen webcam bubble. Fully local and offline.

- Product requirements: [docs/REQUIREMENTS.md](docs/REQUIREMENTS.md)
- Implementation plan and status: [docs/PLAN.md](docs/PLAN.md)
- Decisions and their reasons: [docs/DECISIONS.md](docs/DECISIONS.md)

> **Status:** baseline setup only (docs, `mise.toml`, `Justfile`, CI). The recipes and CI work once
> Phase 0 adds `Package.swift` and `Resources/`.

## Prerequisites

- macOS 26 or newer
- Command Line Tools with Swift 6 and the macOS 26+ SDK (`xcode-select --install`)
- [mise](https://mise.jdx.dev) — installs the project tools from `mise.toml` (currently `just`)
- Xcode is **not** required

Install the project tools:

```sh
mise trust && mise install
```

Check the toolchain:

```sh
sw_vers -productVersion          # 26.0 or newer
swift --version                  # Swift 6.x
xcrun --show-sdk-version         # 26.0 or newer
```

## Build, run, test

```sh
just                             # list all recipes
just build                       # swift build -c release
just dev-cert                    # once: self-signed signing identity so permissions survive rebuilds
just app                         # build → .build/Zeigefinger.app → sign
just run                         # app + launch
just test                        # unit tests (ZeigefingerCore)
just verify                      # check the code signature of the app
just zip                         # app → .build/Zeigefinger.zip
just reset                       # clear granted permissions for com.r16t.zeigefinger
```

## CI

`.github/workflows/ci.yml` runs on GitHub's `macos-26` runner for every push to `main` and every
pull request: `just test`, `just zip`, `just verify`, and uploads `Zeigefinger.zip` as an artifact.
Overlay, camera, zoom and permission behavior can't be tested there and are checked manually.

## Permissions

| Feature | Permission |
|---|---|
| Cursor highlight, spotlight, click feedback | none |
| Webcam bubble | Camera |
| Zoom | Screen Recording |

To verify overlays with `screencapture` from a terminal, grant the terminal app Screen Recording
permission in System Settings → Privacy & Security.

## Development notes

- **Signing:** run `just dev-cert` once. Builds are then signed with a stable self-signed identity,
  so Camera and Screen Recording grants survive rebuilds. Without it, builds are signed ad-hoc and
  macOS asks again after every build. Clear grants with `just reset` to retest the prompts.
- **Coordinates:** AppKit (`NSEvent.mouseLocation`, `NSScreen.frame`) measures from the bottom-left of
  the primary display; Core Graphics and ScreenCaptureKit measure from the top-left. Convert in
  `ZeigefingerCore` and unit-test it, especially with multiple displays.
- **Window sharing:** overlays only appear when the whole screen is shared or recorded, not a single window.
- **Without Xcode:** no SwiftUI previews and no Instruments. Use `top -pid`, `sample` and
  `powermetrics` for performance checks.
- **App icon:** `Resources/AppIcon.icns` is a placeholder built with `iconutil`.
