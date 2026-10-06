# Zeigefinger — Decision Log

Decisions already made, with their reasons and rejected alternatives. Revisit one only with a new reason.

## D1 — macOS only

- **Decision:** Support macOS only.
- **Why:** Windows would work, but Linux Wayland blocks global cursor tracking and always-on-top
  overlays for normal apps (GNOME would need a separate Shell extension in JavaScript). Focusing on
  one OS keeps the overlay engine simple and native.
- **Rejected:** Tauri 2 + Rust overlay engine with per-OS backends (macOS / Windows / Linux).

## D2 — Swift, SwiftUI + AppKit

- **Decision:** Native Swift 6 with SwiftUI for menu bar and Settings, AppKit for overlay windows.
- **Why:** Every API the app depends on (ScreenCaptureKit, AVFoundation, Core Animation, AppKit
  window levels, Liquid Glass) is Swift-first, with Apple docs and samples in Swift. SwiftUI makes
  the Settings UI cheap. Without cross-platform, Rust brings no benefit.
- **Rejected:** Rust + `objc2` (painful Settings UI); Rust core + Swift shell via UniFFI (too little
  shared logic to justify the build complexity); Tauri, egui, iced, Slint, GPUI.

## D3 — Core Animation for drawing

- **Decision:** Draw all effects with Core Animation layers (`CAShapeLayer`, `CALayer`,
  `AVCaptureVideoPreviewLayer`).
- **Why:** The macOS compositor draws them on the GPU; no render loop, near-zero CPU.
- **Rejected:** `wgpu` / Metal renderer (only useful for cross-platform or custom shaders);
  a transparent full-screen webview (input lag, battery cost).

## D4 — AppKit `NSPanel` for overlays

- **Decision:** Overlays and the webcam bubble are AppKit panels, not SwiftUI windows.
- **Why:** SwiftUI alone cannot create a click-through, non-activating window above full-screen apps
  on every Space.

## D5 — Native AVFoundation for the webcam

- **Decision:** Use `AVCaptureSession` + `AVCaptureVideoPreviewLayer` directly.
- **Why:** Zero-copy, hardware-accelerated preview; supports Continuity Camera.
- **Rejected:** `nokhwa` (Rust; buggy macOS backend, copies frames through the CPU).

## D6 — ScreenCaptureKit for zoom

- **Decision:** Zoom magnifies a ScreenCaptureKit stream that excludes Zeigefinger's own app.
- **Why:** Excluding the app avoids a feedback loop while the overlay itself still appears in the
  user's screen share. Frames arrive as IOSurfaces and go straight into a layer.

## D7 — Xcode as toolchain, no Xcode project

- **Decision:** Build with Swift Package Manager and `just` recipes using Xcode's toolchain
  (`sudo xcode-select --switch /Applications/Xcode.app`). No `.xcodeproj` / `.pbxproj` files.
- **Why:** A `Package.swift` is plain text and easy to review. Xcode's toolchain adds what the Command
  Line Tools lack: the SwiftUI, Previews and Swift Testing macro plugins, Instruments and `actool`,
  and it matches the Xcode on the CI runner.
- **Previously:** Command Line Tools only. That blocked current KeyboardShortcuts releases (D16),
  `@State` and previews, and needed a Swift Testing plugin-path workaround (D17).

## D8 — macOS 26 minimum

- **Decision:** Require macOS 26 (Tahoe) or newer.
- **Why:** Liquid Glass APIs (`NSGlassEffectView`, `glassEffect`) and the new icon format.

## D9 — Icon Composer `.icon` app icon, compiled on every build

- **Decision:** The app icon is `Resources/AppIcon.icon` (an Icon Composer document: `icon.json` plus
  SVG layers): our own drawing of a white pointer with yellow click rays on deep blue, with Liquid
  Glass. It echoes the menu-bar SF Symbol `cursorarrow.rays`, which the SF Symbols license allows in the
  interface but not in app icons.
  `just app` compiles it with `actool` into `Assets.car` and `AppIcon.icns`.
- **Why:** The `.icon` format gives the macOS 26 glass treatment; with Xcode's toolchain (D7) `actool`
  is available, so only the source document is committed and the build stays reproducible.
- **Previously:** A `.icns` placeholder, because the Command Line Tools have no `actool`.

## D10 — Setapp first, Mac App Store later, no sandbox for now

- **Decision:** Distribute through Setapp as a notarized, Developer ID-signed universal app with
  hardened runtime and no App Sandbox (D21). The Mac App Store follows later and will need the sandbox
  and StoreKit then. No direct sales from a website.
- **Why:** Setapp needs the same Developer ID + notarization as a direct download, but not the sandbox,
  and it handles payment, licensing and updates.
- **Deferred:** all store releases wait until assistant mode (F9) is built (owner, Q8).
- **Previously:** Direct download as a notarized DMG, with Sparkle 2 for updates.

## D11 — Self-signed development identity, ad-hoc fallback

- **Decision:** Sign development builds with a self-signed "Zeigefinger Development" identity
  created by `just dev-cert`; fall back to ad-hoc (`codesign -s -`) when it is missing, e.g. in CI.
- **Why:** Ad-hoc signing gives every build a new code hash, so macOS discarded the Screen Recording
  grant after each rebuild and zoom failed until it was granted again and the app relaunched.
  A fixed certificate keeps the designated requirement stable, so grants survive rebuilds.
  To retest the permission prompts, clear the grants with `just reset`.
- **Previously:** Ad-hoc signing only, chosen so every build re-prompted for permissions.

## D12 — `KeyboardShortcuts` package for global shortcuts

- **Decision:** Use [`sindresorhus/KeyboardShortcuts`](https://github.com/sindresorhus/KeyboardShortcuts).
- **Why:** Needs no permission and includes a shortcut recorder for Settings.
- **Rejected:** A hand-written Carbon hotkey module (no recorder UI).

## D13 — No integration with sharing apps

- **Decision:** Zeigefinger only draws windows on screen; it never talks to any sharing app.
- **Why:** Any full-screen capture made through macOS includes the overlays, so every sharing app
  works without integration. Sharing a single window or app does not include them.

## D14 — Bundle ID

- **Decision:** `com.r16t.zeigefinger` for development and the Mac App Store; `com.r16t.Zeigefinger-setapp`
  for Setapp, which requires the `-setapp` suffix (D21).

## D15 — mise + just for tooling and commands

- **Decision:** `mise.toml` declares project tools; a `Justfile` holds all repeatable commands.
- **Why:** SwiftPM has no scripts section, and `swift run` starts a bare executable without a bundle
  ID, `Info.plist`, entitlements or its own permissions. `just` gives one readable list of commands;
  mise installs it automatically, as in the owner's other projects. Swift itself comes from
  Xcode's toolchain (D7), not mise.
- **Rejected:** Makefile (harder syntax), shell scripts in `scripts/` (no single overview),
  SwiftPM command plugins (sandboxed, awkward for code signing).

## D16 — `KeyboardShortcuts` pinned to 3.1.0

- **Decision:** Use `exact: "3.1.0"`.
- **Why:** Current release; with Xcode's toolchain (D7) its `#Preview` builds. Its public
  `globalKeyboardShortcut(_:)` modifier shows each shortcut in the menu and follows changes.
- **Check on any upgrade:** `onKeyUp(for:)`, `reset(_:)`, `globalKeyboardShortcut(_:)` and the
  `Recorder`; then test the five shortcuts, the menu labels and recording in Settings.
- **Previously:** pinned to 1.10.0, the last release without `#Preview`, which needed parsing
  `Shortcut.description` and listening to the library's internal change notification.

## D17 — Command Line Tools workarounds (superseded by D7)

- **Previously:** No SwiftUI property-wrapper macros (`@State`), and the test target passed
  `-plugin-path` to the Command Line Tools' Swift Testing plugins.
- **Now:** Both workarounds are gone with Xcode's toolchain. Existing `@Observable` models for view
  state (`SettingsNavigation`, `SystemStatus`) stay; new UI may use `@State` where it fits.

## D18 — Zeigefinger collects no data; services the user connects follow their own policies

- **Decision:** Zeigefinger itself collects no data: no analytics, tracking or uploads. Data leaves the
  Mac only through services the user chooses: a connected AI assistant in assistant mode (F9) sends
  what it requests to its provider, under that provider's privacy policy; a distribution store may
  report usage (Setapp, D21). User-facing text states this plainly, the way other apps with AI
  features do, and makes no stronger promise.
- **Why:** Privacy is not what sets Zeigefinger apart (owner, Q6); assistant mode necessarily shares
  what the assistant reads with its provider.
- **Previously:** Screen, camera and settings never leave the Mac; before that, network access only
  for license activation and update checks, and before that, no networking at all.

## D19 — Full-featured trial, then a free core

- **Decision:** A time-limited trial unlocks every feature. Afterwards, Cursor Highlight and Click
  Ripple stay free; Spotlight, Zoom Screen and Webcam Bubble need a one-time purchase.
- **Why:** Presenters need to test every feature in a real call before paying, and the free core keeps
  the app useful against the $3–5 highlight-only apps.
- **Applies to:** the Mac App Store version (later), with StoreKit. On Setapp every feature is
  included, since Setapp doesn't allow paid features, trials or licensing (D21).
- **Open:** trial length and price for the Mac App Store (competitors: $14.99 one-time); nothing is
  built yet.

## D20 — First-launch onboarding with an opt-in permissions page

- **Decision:** The first launch opens an onboarding window: a welcome page, one page per feature with
  its shortcut, and a permissions page with an Allow button for Camera and Screen Recording. It is shown
  once; the flag is a separate `UserDefaults` key (`onboardingCompleted`), set when the permissions page
  is reached, so Reset All Settings and the relaunch after Screen Recording don't show it again.
  `just reset-onboarding` clears it.
- **Why:** The product owner wants new users guided through the features and able to grant every
  permission in one place. Prompts still appear only after an explicit click, never automatically.
- **Previously:** Permissions were requested only when the feature that needs them was first enabled.

## D21 — Setapp build as a variant of the one codebase

- **Decision:** The Setapp build adds the Setapp Framework (SwiftPM package `MacPaw/Setapp-framework`),
  the bundle ID `com.r16t.Zeigefinger-setapp` and Setapp's public key `setappPublicKey.pem` in the app's
  resources. It is a universal binary (arm64 + x86_64), signed with Developer ID and notarized. It has
  no licensing, trial, in-app purchase or updater of its own; Setapp provides them. Development builds
  keep `com.r16t.zeigefinger` and leave the framework out, so Camera and Screen Recording grants (D11)
  and the Mac App Store build later are unaffected. The variant is meant to be switched by a SwiftPM
  build trait; Phase 6 verifies that this works without an Xcode project (D7).
- **Why:** Setapp's requirements: Developer ID + notarization, universal binary, `-setapp` bundle ID,
  public key, framework, and no paid features, licensing or own updater.

## D22 — Versions come from git tags

- **Decision:** Releases are tagged `vMAJOR.MINOR.PATCH` (semantic versioning, numbers only, as macOS
  and the stores expect). `just app` writes the latest tag's version into `CFBundleShortVersionString`
  and the commit count into `CFBundleVersion`; Info.plist holds neither. `just tag X.Y.Z` creates the
  tag and refuses anything that isn't a higher `MAJOR.MINOR.PATCH`. CI checks out the full history so
  its builds see the tags.
- **Why:** One source of truth for the version, and a build number that always increases, which Setapp
  and the Mac App Store need to deliver updates.
- **Previously:** Version and build number hard-coded in Info.plist (`1.0.0`, build `1`).

## D23 — Assistant mode: pointing first, Accessibility plus screenshots, opt-in everywhere

- **Decision:** Zeigefinger gets an assistant mode (F9) that a coding assistant such as Claude Code
  drives. It starts with pointing: the assistant shows the user where things are and the user acts.
  Acting (the assistant clicks and types) follows as a separate opt-in, and while the assistant is in
  control every display gets an outline, like Chrome's tab outline. The assistant sees apps through
  the Accessibility tree, with screenshots as a fallback. Assistant mode is off by default and can be
  turned on in every build, including Setapp.
- **Why:** The owner wants a user to prompt an assistant and use Zeigefinger to navigate the computer.
  Pointing fits the app's purpose and keeps the user in charge; the Accessibility tree gives precise
  targets.
- **Settled since:** standard privacy wording (Q6, D18); assistant mode comes before any store release
  (Q8, D10).
- **Open:** the Mac App Store (Q7, deferred with the stores) and the indicator, outline and Stop
  shortcut details (Q9–Q11). Interface: MCP over stdio; the app's own executable started with `mcp`
  relays to the running app over a local Unix socket with a code-signature check
  (no network port; XPC would need a launch agent).

## D24 — Official MCP Swift SDK, pinned to 0.12.1

- **Decision:** Use `modelcontextprotocol/swift-sdk` with `exact: "0.12.1"` for the assistant bridge.
  The app hosts its `Server` over the SDK's `StdioTransport`, given the accepted socket's file
  descriptor; the `mcp` relay only copies bytes.
- **Why:** The official SDK implements the current MCP spec, builds under Swift 6 strict concurrency
  as part of the universal build, and its stdio transport accepts any file descriptor, so no protocol
  code is hand-written.
- **Cost:** It brings swift-system, swift-log and eventsource into the build; swift-nio, swift-atomics
  and swift-collections are resolved but only used by the SDK's own sample executables.
- **Check on any upgrade:** `initialize`, `tools/list` and `tools/call` through `Zeigefinger mcp`, and
  the approval and "assistant mode is off" answers.

## D25 — How the assistant sees: Accessibility outline, keyword search, JPEG screenshots

- **Decision:** `read_ui` returns an indented text outline (role, name, `[ref]`, frame, state), by
  default only controls listed under their window; unnamed wrappers, invisible elements and
  password values are left out, and scrolled-out elements are marked `offscreen`. Frames are
  Accessibility positions, which already are global top-left points, the same as `context`. `find`
  matches keywords against names and values, with role words (button, switch, field, row, tab, menu)
  narrowing the kind; there is no model in the app. Refs (`e1`, `e2`, …) point to live elements and stay
  valid for the last 10,000–20,000 elements read. `screenshot` returns a JPEG at point resolution
  (scale 0.1–2) without Zeigefinger's windows, with the pixel-to-point mapping in the reply.
  Turning assistant mode on asks for Accessibility and Screen Recording together. An app's outline
  starts with its windows, then its menu bar (closed menus collapsed), other top-level elements such
  as the Dock's icon list, and its menu-bar extras; `read_ui` at a point names that element and its app.
- **Why:** Text outlines are compact and precise for a model; positions from Accessibility need no
  conversion; JPEG keeps a full-screen image around 100 KB at half scale. Asking for both permissions
  at once is the owner's choice, so screenshots work without a second step.

## D26 — Pointing: a separate assistant pointer that never moves the real one

- **Decision:** `point` draws Zeigefinger's own pointer: a large orange arrow with a white outline,
  its tip on the center of the target, a label beside it that flips at display edges, and a pulsing
  ring (highlight) or a dimmed screen with a hole (spotlight). It travels from its last position, is
  drawn only on the target's display, and stays until `clear`, the next `point`, or the last assistant
  disconnecting. Refs are re-read when pointing, so the pointer lands where the element is now.
  `wait_for_click` watches the next click with the same global monitor as the click ripple and names
  the element under it. Nothing moves the real pointer or sends input before acting (Phase 11).
- **Why:** The user stays in charge and can't confuse the assistant's pointer with their own. Naming
  the clicked element lets the assistant guide step by step.
- **Later:** zoom emphasis on the target (owner's choice), which needs a capture path pinned to the
  element instead of the cursor.
