# Zeigefinger — Product Features & Requirements

## Vision

Zeigefinger is a native macOS menu-bar app that makes any screen share look like a professional
presentation. It draws cursor effects and a webcam bubble on top of the screen. It never talks to
any sharing app: any full-screen share or recording made through macOS screen capture includes them.

Inspired by [Presentify](https://presentifyapp.com), but focused on two core features:

1. Cursor highlighting — shape, color, click feedback, spotlight and zoom
2. Webcam self-view placed on the screen, like Loom or streaming tools

## Non-goals

- No analytics, tracking or uploads by Zeigefinger itself. Data leaves the Mac only through services
  the user connects: an AI assistant in assistant mode, and the store's usage reporting (D18).
- No annotation / drawing tools.
- No integration with specific sharing apps.
- Overlays are not visible when the user shares a single window or app instead of the whole screen;
  this is how macOS window capture works.
- No Windows or Linux support.
- No Mac App Store distribution for now (later, D10); no direct sales from a website.

## Platform & distribution

| Item | Decision |
|---|---|
| Platform | macOS 26 (Tahoe) and newer |
| Language / UI | Swift 6, SwiftUI + AppKit |
| Build | Swift Package Manager + `just` recipes (tools via mise), Xcode as toolchain, no Xcode project |
| Distribution | Setapp (D10, D21): universal, Developer ID, notarized, not sandboxed, hardened runtime; Mac App Store later |
| Signing (dev) | Self-signed "Zeigefinger Development" identity (`just dev-cert`), ad-hoc fallback; see D11 |
| Signing (release) | Developer ID + notarization (deferred) |
| Bundle ID | `com.r16t.zeigefinger` |
| App presence | Menu-bar only, no Dock icon |

## Features

### F1 — Cursor highlight

- Shapes: circle or rounded square, each filled or outlined
- Configurable color, size and opacity
- Follows the cursor without visible lag at the display's refresh rate (incl. 120 Hz ProMotion)
- Works on all connected displays, on every Space, and above full-screen apps
- Click-through: never intercepts mouse or keyboard input, never takes focus

### F2 — Click feedback

- Animated ripple on mouse down
- Separate colors for left and right click
- Should not require the Input Monitoring permission (to be verified)

### F3 — Spotlight

- Dims the whole screen except a soft-edged area around the cursor
- Configurable radius, dim strength and edge softness
- Toggled by a global shortcut

### F4 — Zoom

- Magnifies the area around the cursor, 1.5× to 4×
- Two modes: the whole screen (default) or a lens at the cursor, chosen with a "Use lens for zoom"
  toggle in Settings; the lens options are nested under it and disabled while it is off
- Lens: circle or rounded square, 120–480 pt, glass rim and a soft shadow, with an effect that only
  changes the magnification: Loupe (flat; default) or Fisheye (gentle bulge);
  no glare overlays
- Full screen: smoothly follows the cursor; the zoomed area is clamped to the screen edges
- Cursor highlight is drawn on top of the zoomed image
- Toggled by a global shortcut; screen capture runs only while zoom is active
- Requires the Screen Recording permission

### F5 — Webcam bubble

- Shapes: circle, rounded rectangle; size adjustable with a slider
- Freely draggable; snaps to screen corners and edges
- Mirror toggle
- Camera picker, including Continuity Camera
- Liquid Glass rim
- Dragging the bubble does not take focus away from the presented app
- Requires the Camera permission

### F6 — Global shortcuts

- A configurable shortcut per feature (highlight, spotlight, zoom, webcam)
- Shortcuts work while any other app is focused
- Shortcut recorder in Settings (via the `KeyboardShortcuts` package)

### F7 — Menu bar & Settings

- Menu-bar menu with quick toggles for each feature, Show Onboarding, Settings…, Quit
- Settings window with Liquid Glass styling and live preview of changes
- Settings persist across relaunches
- Settings window is hidden from screen capture where macOS allows it

### F8 — Onboarding & permissions

- On the very first launch, an onboarding window introduces each feature with a looping animated demo
  (drawn live in the user's current colors and shapes) and its shortcut, shown read-only like in
  Settings, and ends with a permissions page; Show Onboarding in the menu opens it again anytime
- The permissions page shows Camera and Screen Recording with an Allow button each, so both can be
  granted in one place; nothing is requested until the user clicks Allow
- Shows the status of each permission (Camera, Screen Recording)
- Otherwise requests a permission only when the feature that needs it is first enabled
- Features without permission needs (highlight, spotlight, click feedback) work immediately

### F9 — Assistant mode (planned, D23)

Lets a coding assistant such as Claude Code use Zeigefinger to work with the whole Mac, the way
Claude in Chrome works with a browser tab. The user prompts the assistant; Zeigefinger is its eyes
and its finger.

- **Opt-in:** off by default in every build; turned on in Settings. Assistants connect locally over
  MCP (stdio, through the app's own executable started with `mcp`), and
  each one needs the user's approval the first time it uses a tool.
- **Seeing:** the assistant reads the UI structure of apps through macOS Accessibility (buttons,
  labels, positions), finds elements by keywords, and takes screenshots as a fallback. Zeigefinger's
  own overlays never appear in what the assistant sees.
- **Pointing (first):** the assistant shows the user where things are: an orange assistant pointer
  that travels to a control, with a short label, plus a highlight ring or a spotlight on it (zoom on
  the control later). The user does the
  clicking; the assistant can wait for the user's click and continue step by step.
- **Acting (later, separate opt-in):** the assistant clicks, types, scrolls and presses keys itself,
  showing each action with its pointer and label.
- **Working glow:** whenever an assistant uses Zeigefinger, every display gets a soft orange glow
  along its edges, like Chrome's glow when Claude controls a tab. It fades in with the first tool
  call and out about 3 seconds after the last one, appears in screen shares and recordings, and
  never in the assistant's own screenshots. The menu-bar badge shows a connected but idle assistant.
- **In control (later):** a global Stop shortcut and moving the mouse hand control back to the user
  immediately.
- **Never:** reads or types into password fields; acts while the feature is off; listens on a
  network port.
- Requires the Accessibility permission and Screen Recording (for screenshots); turning assistant mode
  on asks for both.

## Permission matrix

| Feature | Permission |
|---|---|
| Cursor highlight, spotlight | none |
| Click feedback | none (to verify; fallback: Input Monitoring) |
| Webcam bubble | Camera |
| Zoom | Screen Recording |
| Assistant mode (F9) | Accessibility; Screen Recording for screenshots |

## Quality requirements

- Overlays and the webcam bubble appear in any full-screen capture made through macOS,
  verified with `screencapture` and a QuickTime screen recording
- CPU usage below 2% while moving the cursor with highlight enabled
- No permission prompts for features the user has not enabled, except when asked for in the onboarding
- Zeigefinger collects no data; data leaves the Mac only through services the user connects (D18)

## Success criteria

The implementation is successful when all of these hold. Release work (Developer ID signing,
notarization, Setapp integration, final icon) is not part of this definition.

1. **Visible in any full-screen capture** — overlays and the webcam bubble appear in any full-screen
   capture made through macOS (verified with `screencapture` and a QuickTime recording); no setup in
   any sharing app.
2. **Cursor highlight feels instant** — follows the cursor at the display's refresh rate, on every
   display and Space, above full-screen apps; never blocks clicks or takes focus.
3. **All three cursor tools work** — click ripple, spotlight, and zoom (1.5–4×, follows the cursor
   smoothly, never zooms into its own output).
4. **Webcam bubble works like Loom's** — draggable, snaps to corners, circle or rounded rectangle,
   mirroring, camera picker, glass rim; dragging never steals focus from the presented app.
5. **Every feature works from the keyboard** — a global shortcut per feature that works from any app;
   settings survive a restart.
6. **Permissions only when needed** — highlight, spotlight and ripple need none; the Camera prompt
   appears only when the webcam is turned on, the Screen Recording prompt only when zoom is turned on,
   or either one when the user clicks its Allow button in the onboarding.
7. **Light and private** — under 2% CPU while the cursor moves; Zeigefinger collects no data.
8. **Builds without an Xcode project** — `just app` produces a signed `Zeigefinger.app` that runs on
   macOS 26+, and `swift test` passes.

## Open questions

To be answered by the product owner before the phase that needs them.

| # | Question | Needed by | Answer |
|---|---|---|---|
| Q1 | Default values: highlight shape, color, size, opacity; ripple colors; spotlight radius and dim strength; zoom level | Phase 1 | All features start turned off, also after Reset All. Highlight: ring, `#FFD60A`, 56 pt, 60% opacity. Ripple: left `#0A84FF`, right `#FF453A`. Spotlight: radius 160 pt, dim 60%, softness 48 pt. Zoom: 2× |
| Q2 | Should the highlight hide while typing, or when the system hides the cursor (e.g. video playback)? | Phase 1 | Revised: the highlight (not the spotlight) fades out after 3 s without pointer movement (adjustable 1–10 s, like other cursor highlighters) and, optionally, instantly when typing (detected when macOS hides the pointer); both on by default |
| Q3 | Can spotlight and zoom be active at the same time? | Phase 4 | Yes, both can be active; spotlight dims over the zoomed image |
| Q4 | Webcam bubble with multiple displays: which screen does it start on, does its position persist, what happens when that display is disconnected? | Phase 3 | Starts bottom-right on the menu-bar display; display and position persist across relaunch; if that display is gone, it moves to the same corner on the menu-bar display |
| Q5 | Default global shortcuts per feature | Phase 5 | Highlight ⌃⌥C (⌃⌥H is taken system-wide on the owner's Mac), spotlight ⌃⌥S, zoom ⌃⌥Z, webcam ⌃⌥W, click ripple ⌃⌥R; all rebindable |
| Q6 | Privacy promise with assistant mode: the assistant sends what it reads and sees to its AI provider, so "nothing you show leaves your Mac" no longer holds once it is on. Proposed: "Zeigefinger sends nothing. If you connect an assistant, it sees only what it asks for, and only while assistant mode is on." | Phase 8 | Use the wording other apps with AI features use; privacy is no selling point. Zeigefinger collects no data; a connected assistant sends what it requests to its provider under that provider's privacy policy (D18) |
| Q7 | Mac App Store (D10): the App Sandbox blocks reading and controlling other apps through Accessibility. Ship the App Store version without assistant mode, or reconsider the App Store? | Before the App Store phase | Deferred: all stores wait until assistant mode is built (Q8) |
| Q8 | Ship Zeigefinger 1.0 to Setapp before assistant mode lands, and does Setapp accept assistant mode (it must be described in the listing)? | Phase 8 | Assistant mode comes before anything else; all store releases, Setapp included, are deferred |
| Q9 | Indicator while the assistant is connected or pointing but not in control: a menu-bar badge only, or also a subtler outline? | Phase 10 Edge glow while the assistant works (from any tool call until about 3 s after the last); menu-bar badge while it is only connected |
| Q10 | Should the in-control outline also appear in the user's screen shares, so an audience sees that an assistant is in control? | Phase 11 Yes, the glow is visible in shares and recordings; it never appears in the assistant's screenshots |
| Q11 | Default Stop shortcut while the assistant is in control | Phase 11 | |

## Open risks

- `NSWindow.sharingType = .none` may be ignored by ScreenCaptureKit-based capture on macOS 15+,
  so the Settings window could appear in full-screen shares.
- A global mouse-down monitor may require a permission; if so, click feedback falls back to an event tap.
