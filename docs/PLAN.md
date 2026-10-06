# Zeigefinger — Implementation Plan

See [REQUIREMENTS.md](REQUIREMENTS.md) for features (F1–F8) and [DECISIONS.md](DECISIONS.md)
for the reasons behind the stack.

## Status

| Phase | Status |
|---|---|
| 0 — Scaffold | done |
| 1 — Overlay + cursor highlight | done (CPU: 1.7% at a synthetic 120 Hz move, 0% idle; `sharingType = .none` hides Settings from ⌘⇧3) |
| 2 — Click feedback + spotlight | done (ripple needs no Input Monitoring) |
| 3 — Webcam bubble | done |
| 4 — Zoom | done (zoom anchors on the cursor, so the point under it stays fixed) |
| 5 — Shortcuts + Settings polish | done (sidebar Settings with grouped cards; the sidebar gets Liquid Glass from macOS 26) |
| 6 — Release on Setapp | deferred until assistant mode is built (6a done: `just app` builds universal) |
| 7 — Onboarding | in progress (first-launch window and page order verified; Allow and Relaunch click-through not yet checked) |
| 8 — Assistant bridge (F9) | done (Claude Code connected via `claude mcp add`; first `context` call approved in the dialog and saved as `claude-code`) |
| 9 — Assistant perception | in progress (all checks pass except the switch-on prompts, which need a permission reset by the owner) |
| 10 — Assistant pointing | in progress (all checks pass except a real click for `wait_for_click` and the end-to-end firewall guidance, which need the owner) |
| 11 — Assistant acting | planned |

## Stack

| Concern | Choice |
|---|---|
| Build | Swift Package Manager with Xcode's toolchain, no Xcode project (D7) |
| App shell | SwiftUI `MenuBarExtra` + `Settings` scene, `LSUIElement` |
| Settings storage | `@Observable` store persisted in `UserDefaults` |
| Overlays | AppKit `NSPanel` per screen, Core Animation layers |
| Cursor tracking | Display link + `NSEvent.mouseLocation` |
| Click feedback | `NSEvent.addGlobalMonitorForEvents` (fallback: `CGEventTap`) |
| Zoom | ScreenCaptureKit, own app excluded, IOSurface → `CALayer.contents` |
| Webcam | AVFoundation `AVCaptureSession` + `AVCaptureVideoPreviewLayer` |
| Glass | `NSGlassEffectView` / SwiftUI `glassEffect` |
| Shortcuts | [`sindresorhus/KeyboardShortcuts`](https://github.com/sindresorhus/KeyboardShortcuts) |
| Tests | Swift Testing |
| Icon | `Resources/AppIcon.icon` compiled by `actool` in `just app` (D9) |

## Project layout

```
Package.swift                      macOS 26+, Swift 6 strict concurrency
Sources/ZeigefingerCore/           pure logic, unit-tested
  settings model · coordinate conversion · spotlight geometry ·
  zoom rect clamping/smoothing · webcam bubble snapping
Sources/Zeigefinger/               SwiftUI + AppKit, one folder per area
  App/        app entry, AppDelegate, menu, Feature (names, settings, shortcuts)
  Settings/   settings store, window, sidebar sections, reusable controls
  System/     permissions, system status, login item, keyboard activity
  Shortcuts/  global shortcut registration, SwiftUI bridge
  Onboarding/ first-launch window: feature pages and permissions page
  Overlay/    overlay panels, view, pointer tracker (render thread)
  Effects/    Highlight/ · Ripple/ · Spotlight/ · Zoom/
  Webcam/     controller, bubble panel and view, camera session
  Support/    small AppKit extensions and bridges
Tests/ZeigefingerCoreTests/        one test file per Core file
Resources/  Info.plist · Zeigefinger.entitlements
mise.toml               project tools (just)
Justfile
  build                 swift build -c release --arch arm64 --arch x86_64 (universal)
  app                   build → assemble .build/Zeigefinger.app → sign (dev identity, else ad-hoc)
  dev-cert              create the self-signed "Zeigefinger Development" signing identity
  run                   app + launch
  test                  swift test
  verify                codesign --verify --strict
  zip                   app → .build/Zeigefinger.zip
  dmg                   app → .build/Zeigefinger.dmg (drag to Applications)
  version               print the version and build number the next build gets
  tag X.Y.Z             tag a release; must be a higher MAJOR.MINOR.PATCH (D22)
  mcp-probe [client] [tool] [json]  call one assistant tool through `Zeigefinger mcp`
  reset                 tccutil reset for com.r16t.zeigefinger
  reset-onboarding      show the onboarding again on the next launch
  release               (Phase 6) universal Setapp build → Developer ID sign → notarize → staple → zip
  verify-setapp         (Phase 6) check the release against every Phase 6 requirement
.github/workflows/ci.yml  macos-26 runner: test → zip → verify → upload artifact
```

## Technical approach

### Overlay panels
One borderless `NSPanel` per `NSScreen`, rebuilt on `NSApplication.didChangeScreenParametersNotification`:

- `styleMask: [.borderless, .nonactivatingPanel]`, transparent background, no shadow
- `level = .screenSaver` (above full-screen apps)
- `collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]`
- `ignoresMouseEvents = true` (click-through)
- default `sharingType`, so screen captures include the overlay

### Webcam bubble
Separate small `NSPanel` with the same level and collection behavior, but accepting mouse events
for dragging. Non-activating, so it never takes focus from the presented app.

### Settings window
`sharingType = .none` to hide it from captures (may be ignored by ScreenCaptureKit, see open risks).

### Cursor tracking
Display link (`NSScreen.displayLink(target:selector:)`) reads `NSEvent.mouseLocation` once per
refresh and updates layer positions inside a `CATransaction` with implicit animations disabled.

### Zoom
`SCStream` per display with `SCContentFilter(display:excludingApplications:[Zeigefinger])`.
Each frame's IOSurface is set as `CALayer.contents`; the layer is scaled and offset around the
cursor. The stream runs only while zoom is active.

## Phases

### Phase 0 — Scaffold
Package (`swift-tools-version` supported by both the local toolchain and the CI runner), targets,
Info.plist, entitlements (camera), menu-bar item with Settings… and Quit. `mise.toml`, `Justfile`
and CI already exist from the baseline setup.

- verify: `just test` and `just app` pass
- verify: `just verify` passes
- verify: app launches with a menu-bar icon only, no Dock icon

### Phase 1 — Overlay + cursor highlight (F1)
Click-through panels on every screen and Space, above full-screen apps; circle/ring/squircle,
color, size, opacity; rebuild panels on display configuration changes.

- verify: unit tests for AppKit ↔ CG coordinate conversion across multiple displays
- verify: `screencapture` output shows the highlight at the cursor position
- verify: highlight visible over a full-screen app and on a second display
- verify: CPU < 2% while moving the cursor (`top -pid`)
- verify: whether `sharingType = .none` hides the Settings window from capture

### Phase 2 — Click feedback + spotlight (F2, F3)
Ripple animation with left/right colors; spotlight dim layer with soft-edged hole.

- verify: ripple fires with no Input Monitoring prompt (else switch to event tap)
- verify: unit tests for spotlight geometry

### Phase 3 — Webcam bubble (F5, F8 camera)
Non-activating draggable panel, circle/rounded rect, S/M/L, mirror, corner snapping,
camera picker incl. Continuity Camera, glass rim, camera permission flow.

- verify: camera prompt appears only when the bubble is first enabled
- verify: bubble visible in `screencapture` output and a QuickTime screen recording
- verify: dragging does not take focus from the frontmost app
- verify: unit tests for snapping

### Phase 4 — Zoom (F4, F8 screen recording)
ScreenCaptureKit stream per display excluding Zeigefinger, magnified layer following the cursor,
highlight on top, stream only while active.

- verify: no feedback loop (Zeigefinger's own windows not in the zoomed image)
- verify: unit tests for zoom rect clamping and smoothing
- verify: stream stops when zoom is turned off

### Phase 5 — Shortcuts + Settings polish (F6, F7)
`KeyboardShortcuts` recorders, menu toggles, glass Settings window, live preview, persistence.

- verify: shortcuts work while another app is focused
- verify: settings persist across relaunch

### Phase 6 — Release on Setapp (D10, D21)
Prerequisites from the owner: Apple Developer Program membership with a "Developer ID Application"
certificate, notarization credentials stored for `notarytool`, and a Setapp developer account with the
app's public key. For the listing and submission, the owner also provides a privacy policy URL,
description, screenshots, support contact and release notes per version.
Launch at login (`SMAppService`) is already opt-in, as Setapp asks.
`just verify-setapp` runs every automatic check below against the finished app and fails on any miss.

#### 6a — Universal build
- verify: `lipo -archs` on the app's executable shows `x86_64 arm64`
- verify: `just check` passes

#### 6b — Developer ID signing and notarization
- verify: `security find-identity -v -p codesigning` lists the "Developer ID Application" identity
- verify: the release signature has a secure timestamp: sign with
  `codesign --force --options runtime --timestamp --entitlements … --sign "Developer ID Application: …"`
  and check that `codesign -dvv` shows `Timestamp=` (notarization rejects signatures without one;
  dev builds stay without it, since `--timestamp` is invalid for ad-hoc signing)
- verify: hardened runtime on and no `get-task-allow` entitlement in the notarized build
- verify: `xcrun stapler validate` passes and `spctl -a -vv` reports
  "accepted, source=Notarized Developer ID"
- verify: each release has a higher build number (`CFBundleVersion`) than the last, since Setapp
  delivers updates by version (D22: the commit count, so this holds for releases from `main`)

#### 6c — Setapp variant
- verify: the Setapp build's bundle ID is `com.r16t.Zeigefinger-setapp`; dev builds keep `com.r16t.zeigefinger`
- verify: `Contents/Resources/setappPublicKey.pem` has the same checksum as the key from the Setapp account
- verify: the Setapp build links the Setapp Framework and starts it at launch; dev builds don't link it.
  Setapp documents start-up code only for iOS, so confirm from the framework's own API whether macOS
  needs a start call
- verify: the framework's SwiftPM package (binary target plus resource bundle) builds with `just`,
  without an Xcode project (D7), and a build trait switches the variant; otherwise fall back to a
  separate executable target
- verify: `lipo -archs` still shows `x86_64 arm64` with the framework linked
- verify: no licensing, trial, in-app purchase or updater code in the build
- verify: `just test`, `just smoke` and CI still pass (smoke runs the dev build if the framework's
  "Setapp not installed" dialog blocks it)

#### 6d — Setapp client test
Quit the dev build first: both copies would draw overlays and show a webcam bubble, and they compete
for the same global shortcuts. The Setapp build is a separate app to macOS, so it starts with default
settings and shortcuts, shows the onboarding, and needs Camera and Screen Recording granted again.

- verify: before the Setapp client is installed, the framework tells the user the app needs Setapp
- verify: with the client installed and signed out, Setapp's sign-in appears and the app works afterwards
- verify: signed in, the app starts and is ready with no prompts
- verify: all five features work, with no licensing, trial or update prompts from the app
- verify: while the app runs and every feature is used, its only network connections go to Setapp
- verify: onboarding, permission prompts and Start at Login behave as in the dev build

Then the owner submits the build for Setapp review.

### Phase 7 — Onboarding (F8)
First-launch window: welcome, one page per feature with a live animated demo and its read-only shortcut,
permissions page with Allow buttons.

- verify: unit tests for the page order and the demo motion (pointer path, clicks, webcam drag and snap)
- verify: the window appears on first launch and not after the permissions page was reached
  (`just reset-onboarding` to retest)
- verify: no permission prompt until Allow is clicked; Screen Recording leads to Relaunch, which
  does not show the onboarding again
- verify: Show Onboarding in the menu reopens the window on the welcome page

### Assistant mode (F9, D23) — design
An assistant connects through the Model Context Protocol (MCP), the way Claude Code connects to
Claude in Chrome, over stdio: `claude mcp add zeigefinger -- …/Zeigefinger.app/Contents/MacOS/Zeigefinger mcp`.
Started with `mcp`, the app's own executable shows no UI, speaks MCP on stdin/stdout and relays each
call over a local Unix socket to the running menu-bar app, which does the work. The relay is needed because there is
one Zeigefinger per Mac (overlays, pointer, global shortcuts), several sessions share it, and macOS
attributes privacy permissions of a process started from a terminal to that terminal, so only the
running app holds Accessibility and Screen Recording. No network port is opened. The official Swift
SDK (`modelcontextprotocol/swift-sdk`) is the first choice, a small hand-written JSON-RPC layer the
fallback; Phase 8 confirms it builds with `just`.
The socket lives in the user's temporary folder (`<DARWIN_USER_TEMP_DIR>/<bundle ID>/mcp.sock`, folder
0700, socket 0600), and the app checks every connecting process's code signature against its own
designated requirement (`LOCAL_PEERTOKEN` → `SecCodeCheckValidity`). XPC was the first idea, but a
menu-bar app can only offer an XPC service through a launchd-registered launch agent. The app hosts
one MCP server per connection, so several sessions work at once.

The tools mirror Claude in Chrome's granularity:

| Tool | Like Chrome's | Does |
|---|---|---|
| `context` | `tabs_context_mcp` | displays, frontmost app, its windows |
| `read_ui` | `read_page` | Accessibility tree of an app (windows, menu bar, Dock, menu extras): role, title, frame, ref; `interactive` filter, depth, subtree by ref, or the element at a point |
| `find` | `find` | up to 20 elements matching keywords (lexical, with role words such as button or switch), as refs |
| `screenshot` | `computer` screenshot / zoom | a display or region, without Zeigefinger's overlays |
| `point` | — (new) | assistant pointer travels to a ref or coordinate, with label and highlight or spotlight (zoom later) |
| `wait_for_click` | — (new) | waits for the user's next click; reports where it landed, the element under it, and whether it hit the target |
| `clear` | — | removes the pointer and effects |
| `act` | `computer` click / type / key / scroll / drag / hover | Phase 11 only; each action carries a short summary shown as the pointer's label |

Pure logic goes in `ZeigefingerCore` with tests: tree pruning and serialization, ref lookup,
Accessibility (top-left) ↔ AppKit coordinate conversion (`DisplayCoordinates`), the session state
machine (off → connected → pointing → in control → stopped), action validation (targets on a
display, never a secure text field) and the tool schemas.

Security: assistant mode off means every tool returns "disabled"; the app accepts socket connections
only from its own signed executable in `mcp` mode; each assistant is approved by the user on first connection; the Stop shortcut and
user mouse movement take control back. These also limit prompt injection through on-screen text.
Known limitation until Phase 11: the signature check proves the caller is Zeigefinger's own relay, not
which assistant started it, and approvals are keyed on the name the assistant reports. Any local
process could start the relay under an approved name. Harmless while tools only read, but before
`act` exists the app must identify the relay's parent process (`LOCAL_PEERPID`, then its parent via
`proc_pidinfo`), check that process's code signature, and key approvals on it.

### Phase 8 — Assistant bridge
Settings opt-in, `mcp` relay mode of the app's executable, local socket, per-assistant approval,
menu-bar indicator, and the `context` tool (displays and the app in front; needs no permission).

- verify: without the running app, `Zeigefinger mcp` prints that Zeigefinger isn't running and exits 1
- verify: `just mcp-probe` (raw JSON-RPC through `Zeigefinger mcp`) gets answers to `initialize`,
  `tools/list` and `tools/call`
- verify: when the app refuses the connection (different signature), `Zeigefinger mcp` says so and exits 1
- verify: with assistant mode off, no permission prompt appears and every tool returns "Assistant mode is off"
- verify: an approved assistant gets the displays (top-left points) and the app in front from `context`;
  a refused one gets a refusal that names Settings → Assistant
- verify: the first tool call from a new assistant asks the user to approve it; a refusal sticks until
  changed in Settings (manual: the dialog can't be clicked from a script; also check how long Claude
  Code waits for the first tool call while the dialog is open)
- verify: a process that isn't Zeigefinger's own signed executable (e.g. `nc -U`) gets no answer;
  socket 0600 in a 0700 folder; `lsof -i -a -p <pid>` shows no network socket
- verify: the menu-bar icon shows a badge and the menu names the assistant while one is connected
- verify: after `claude mcp add`, `claude mcp list` shows Zeigefinger connected (needs the owner's go-ahead,
  since it changes their Claude Code configuration)
- verify: Core unit tests for the approval decisions, the socket path and top-left display frames

### Phase 9 — Assistant perception
`context` (now with the running apps), `read_ui`, `find`, `screenshot`; the Accessibility permission
flow. Turning assistant mode on asks for Accessibility and Screen Recording together (owner's choice).

- verify: turning assistant mode on asks for Accessibility and Screen Recording, and nothing else does;
  both show in Settings → Assistant (with Allow… while not asked), Settings → General and on the
  onboarding permissions page (manual: needs `just reset`, since both are granted on the dev Mac)
- verify: without Accessibility, `read_ui` and `find` explain how to allow it; without Screen
  Recording, `screenshot` does
- verify: Core unit tests for rendering (interactive and full outlines, unnamed wrappers, offscreen
  elements, truncation), keyword search and top-left display frames
- verify: for System Settings on this Mac, element frames from `read_ui` match the controls' positions
  in a `screencapture` (`just mcp-probe claude-code read_ui '{"app":"System Settings"}'`)
- verify: `screenshot` output contains none of Zeigefinger's overlays while highlight and spotlight
  are visible on screen
- verify: secure text fields appear without their value in `read_ui` and `find`; the value is never read
- verify: the pixel-to-point mapping in the `screenshot` reply uses a decimal point in every locale
- verify: a second copy of the app (e.g. `just smoke`) leaves the running app's socket alone, so the
  running app stays reachable afterwards
- verify: during any allowed tool call every display shows the edge glow, which fades out about 3 s
  after the last call; a `screencapture` shows it, the assistant's own `screenshot` doesn't
- verify: Core unit tests for the working state (overlapping calls, the 3 s linger)

### Phase 10 — Assistant pointing
`point` (orange assistant pointer with label; highlight ring or spotlight on the target), `wait_for_click`,
`clear`. Zoom emphasis on the target is a follow-up (owner's choice): the existing zoom follows the
real cursor and would need a capture path pinned to the element.

- verify: `read_ui` and `find` cover an app's windows, its menu bar (an open menu with its items,
  closed menus collapsed), the Dock's icons and the menu-bar extras, each listed once
- verify: `read_ui` with `x` and `y` names the element at that point and its app, e.g. the
  Spotlight icon (owned by Siri), so a screenshot position becomes a ref
- verify: `point` at a ref re-reads the element's current frame, puts the arrow tip on its center
  and the label beside it (flipped at display edges); an offscreen element is refused with a hint
- verify: highlight draws a pulsing ring, spotlight dims everything else, on the display of the target
- verify: pointer, label and emphasis are visible in a `screencapture` but not in the assistant's
  `screenshot`; `clear`, a new `point`, and the last assistant disconnecting remove them
- verify: `wait_for_click` reports the user's click, the element under it (with a ref) and whether it
  hit the target ref or the pointed element; without a click it reports the timeout
- verify: in Claude Code, "show me where to turn on the firewall" points step by step (Apple menu,
  System Settings, Network, Firewall), each step continuing after the user's click (manual: needs the owner)
- verify: the real pointer is never moved and no input is sent:
  `grep -rn -e CGWarp -e CGEventPost -e 'CGEvent(' Sources` finds nothing
- verify: Core unit tests for the pointer tip, travel duration, label placement and top-left ↔ layer
  coordinates on two displays

### Phase 11 — Assistant acting
Separate "Allow the assistant to act" opt-in; `act` with click, type, key, scroll, drag, hover;
the edge glow (built in Phase 9) stays on while in control; Stop shortcut; pause on user mouse movement.

- verify: with acting off, `act` returns "not allowed" and nothing happens
- verify: the edge glow stays on every display while the assistant is in control and fades when it ends
- verify: the Stop shortcut and moving the mouse end control before the next action runs
- verify: typing into a secure text field is refused
- verify: each action's summary is shown as the pointer's label while it runs
- verify: approvals are keyed on the code signature of the process that started the relay; a script
  claiming an approved assistant's name is asked for approval
- verify: CPU stays below 2% while connected and idle

## Development notes

- **Assistant bridge:** the app accepts only relays with its own code signature. After an ad-hoc
  rebuild the running app refuses the new binary until it is relaunched; with `just dev-cert` the
  signature stays stable across rebuilds.
- **Signing:** run `just dev-cert` once. Builds are then signed with a stable self-signed identity,
  so Camera and Screen Recording grants survive rebuilds (D11). Without it, builds are signed ad-hoc
  and macOS asks again after every build. Clear grants with `just reset` to retest the prompts.
- **Coordinates:** AppKit (`NSEvent.mouseLocation`, `NSScreen.frame`) measures from the bottom-left of
  the primary display; Core Graphics and ScreenCaptureKit measure from the top-left. Convert in
  `ZeigefingerCore` and unit-test it, especially with multiple displays.
- **Capture checks:** to verify overlays with `screencapture` from a terminal, grant the terminal app
  Screen Recording permission.
- **Toolchain:** builds use Xcode's toolchain via `xcode-select` (D7); no Xcode project. Use
  Instruments, or `top -pid`, `sample` and `powermetrics`, for performance checks.
- **CI:** `.github/workflows/ci.yml` runs `just check`, `just zip`, `just verify` and `just smoke` on
  GitHub's `macos-26` runner. Overlay, camera, zoom and permission behavior is checked manually.
