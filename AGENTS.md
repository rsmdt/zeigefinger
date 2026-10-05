# AGENTS.md

Zeigefinger: native macOS (26+) menu-bar app in Swift that draws cursor effects and a webcam bubble
on top of the screen, so any full-screen share or recording includes them. Nothing the user shows leaves the Mac.

## Read first

- [README.md](README.md) — overview, requirements, build / run / test commands
- [docs/REQUIREMENTS.md](docs/REQUIREMENTS.md) — features, success criteria, open questions
- [docs/PLAN.md](docs/PLAN.md) — architecture, phases with verify checks, current status, development notes
- [docs/DECISIONS.md](docs/DECISIONS.md) — settled decisions; don't reopen without a new reason

## Project rules

- Build with Swift Package Manager; run every repeatable command through a `Justfile` recipe.
  Project tools are declared in `mise.toml`. No Xcode project files.
- Swift 6 with strict concurrency; minimum deployment target macOS 26.
- Pure logic (geometry, coordinate conversion, settings model) goes in `ZeigefingerCore` with
  Swift Testing unit tests. AppKit / SwiftUI / AVFoundation / ScreenCaptureKit code goes in `Zeigefinger`.
- Draw with Core Animation layers; overlays and the webcam bubble are AppKit `NSPanel`s.
- No data collection: no analytics, tracking or uploads; screen, camera and settings never leave the Mac.
  The only data sent is the distribution store's required usage reporting (Setapp Framework, D18).
- Request a permission only when the feature that needs it is enabled, or when the user clicks Allow
  in the onboarding (D20).
- Work phase by phase. A phase is done only when all its verify checks in `docs/PLAN.md` pass;
  then update the status there.
- Don't decide open questions in `docs/REQUIREMENTS.md` yourself; ask.
