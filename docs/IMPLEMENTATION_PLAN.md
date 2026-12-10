# Feature Implementation Plan

## Phase 0 — Project foundation

Deliver:
- Xcode project with iPad and native Mac targets.
- Shared protocol module or shared source group.
- Git repository and license.
- Build and run instructions.
- Basic app shells.

Exit criteria:
- Both apps compile and launch on their target platforms.

## Phase 1 — Trackpad MVP

**Status:** Implemented — nearby Multipeer transport (Bluetooth + peer Wi‑Fi).

### Mac
- Advertise for nearby iPads. ✅ (`MacServer` + MultipeerConnectivity)
- Accept one iPad connection initially. ✅
- Decode and validate input messages. ✅ (version check + Codable payloads)
- Provide a pointer event adapter. ✅ (`CGPointerEventAdapter`)
- Request Accessibility permission with an explanation. ✅
- Show server and connection state. ✅

### iPad
- Auto-discover / connect to nearby Mac. ✅ (`iPadClient` browser + auto-invite)
- Display connection state. ✅
- Capture one-finger movement. ✅ (`TrackpadSurfaceView`)
- Send relative pointer deltas. ✅ (unreliable Multipeer + run-loop coalesce)
- Send tap/click messages. ✅ (reliable)
- Provide disconnect. ✅

### Acceptance tests
- Connect on the same reachable Wi-Fi network. (hardware)
- Move the pointer in all directions. (hardware)
- Tap to click. (hardware)
- Disconnect and reconnect. (hardware)
- Verify the app remains responsive. (hardware)

## Phase 2 — Trackpad refinement

- Two-finger scrolling.
- Right-click.
- Drag and button state handling.
- Sensitivity and acceleration settings.
- Gesture configuration.
- Multi-display testing.
- Input coalescing and queue limits.
- Reconnection handling.

## Phase 3 — Dedicated sketchpad

**Status:** Implemented (debounced PKDrawing snapshot sync over Multipeer).

### iPad
- PencilKit canvas. ✅
- Apple Pencil input. ✅ (`drawingPolicy = .anyInput`)
- Tool selection and eraser. ✅ (`PKToolPicker`)
- Undo / redo. ✅
- Drawing state persistence. ✅ (local canvas + Mac save)

### Mac
- Receive drawing data. ✅ (`drawingSnapshot` / `drawingClear`)
- Render the drawing. ✅ (`SketchpadCanvasView`)
- Save and export. ✅ (`~/Documents/TouchBridge/Drawings` · `.pkdrawing` + `.png`)
- Recover from interrupted transfer. ✅ (full snapshot replace by revision)

Begin with completed-stroke or debounced snapshot synchronization. ✅ Move to incremental point streaming after the basic path works.

## Phase 4 — Automatic discovery and security

- Bonjour advertisement and browsing.
- Device pairing UX.
- TLS.
- Keychain credential storage.
- Session authentication.
- Replay protection.
- Input validation and rate limiting.
- Security documentation.

This phase must be completed before a public beta that accepts connections on user networks.

## Phase 5 — System-wide drawing research

Build a separate technical proof of concept.

Investigate:
- What macOS input APIs expose.
- How target creative apps recognize tablet input.
- Whether pressure and tilt can be delivered to those apps.
- Virtual HID / DriverKit feasibility.
- Required Apple entitlements and distribution constraints.
- Compatibility across macOS versions.

Exit criteria:
- Demonstrated behaviour in named target applications.
- Documented limitations.
- Entitlement and distribution feasibility established.

Do not claim universal tablet compatibility based on a mouse-event prototype.

## Phase 6 — Wired transport research

Investigate supported wired IP or accessory paths. Validate on actual USB-C iPad and Apple Silicon Mac hardware.

Document:
- Required cable and adapters.
- Supported OS versions.
- User setup steps.
- Whether simultaneous charging is possible.
- Reliability and throughput.
- Any platform restrictions.

## Phase 7 — Public beta

- Accessibility and local network permission guidance.
- Privacy review.
- Security review.
- Crash and reconnection testing.
- Release notes.
- Installation guide.
- Known limitations.
- Contribution guidelines.
