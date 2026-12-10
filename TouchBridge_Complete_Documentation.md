# TouchBridge --- Complete Project Documentation

# TouchBridge

## Open-source iPad Trackpad and Drawing Tablet for macOS

**Project status:** Phase 1 trackpad MVP (local TCP + pointer/click)\
**Working name:** TouchBridge\
**License proposal:** Apache License 2.0\
**Platforms:** iPadOS + macOS\
**Connectivity goals:** Wi-Fi first; USB investigated as a later
transport

TouchBridge aims to turn an iPad into a configurable input surface for a
Mac. It combines four related experiences:

1.  **Trackpad mode** --- use iPad touch gestures to control the Mac
    pointer, click and scroll.
2.  **Sketchpad mode** --- draw on an iPad canvas and synchronize the
    drawing to a Mac companion app.
3.  **Drawing-tablet mode** --- investigate input integration that lets
    creative applications receive tablet-like input system-wide.
4.  **Control-surface mode** --- provide configurable shortcuts and
    productivity controls.

The first release should prioritize a dependable Wi-Fi trackpad and a
dedicated synchronized sketchpad. System-wide pressure-sensitive tablet
support and wired USB transport are advanced investigations, not
assumptions.

## Product principles

-   Native Apple-platform implementation.
-   Local-first operation; no cloud service required.
-   Explicit device pairing and encrypted communication before public
    distribution.
-   Separate input, drawing and transport modules.
-   Useful functionality without requiring a privileged driver.
-   Open documentation and reproducible development steps.

## Documentation

-   [Product requirements](docs/PRODUCT_REQUIREMENTS.md)
-   [Technical architecture](docs/ARCHITECTURE.md)
-   [Xcode project setup](docs/XCODE_SETUP.md)
-   [Connectivity and protocol](docs/CONNECTIVITY_PROTOCOL.md)
-   [Feature implementation plan](docs/IMPLEMENTATION_PLAN.md)
-   [Development roadmap](docs/ROADMAP.md)
-   [Security and privacy](docs/SECURITY_PRIVACY.md)
-   [Testing and release checklist](docs/TESTING_RELEASE.md)
-   [Architecture decision records](docs/DECISIONS.md)

## Initial scope

### First usable milestone

-   Mac companion app starts a local network service.
-   iPad app connects to the Mac.
-   iPad touch movement controls the Mac pointer.
-   Tap and click are supported.
-   Basic scrolling is added after pointer movement and click are
    stable.
-   Mac displays connection state and provides a clear disconnect
    control.

### Next milestone

-   Apple Pencil drawing in a dedicated iPad canvas.
-   Stroke data is synchronized to a Mac canvas.
-   Save and export drawing files.

### Later investigations

-   Automatic Bonjour discovery.
-   Secure pairing and TLS.
-   USB / wired IP transport.
-   System-wide tablet input with pressure and tilt.
-   Custom gestures and productivity controls.

## Important limitations

A normal macOS mouse event is not equivalent to a professional
graphics-tablet event. Sending pointer movement and clicks does not
guarantee that applications such as Photoshop, Illustrator or Blender
receive native tablet pressure, tilt or stylus identity.

Likewise, a USB-C connector does not automatically provide a generic
application-level USB data channel between iPadOS and macOS. Wired
support must be tested against a documented and supported transport
method.

Do not advertise system-wide pressure-sensitive tablet support or
universal USB support until it has been demonstrated on real hardware.

## Development status

Phase 1 delivers a trusted-network trackpad prototype: Mac TCP listener,
iPad manual IP connection, relative pointer deltas, tap-to-click, and
Accessibility-backed Core Graphics events. Bonjour, TLS/pairing,
sketchpad, and USB are not implemented yet.

------------------------------------------------------------------------

# Product Requirements

## 1. Product vision

TouchBridge is an open-source native iPad and Mac application pair. The
iPad provides touch, Pencil and optional shortcut controls; the Mac
companion interprets the received input and integrates with macOS.

## 2. Target users

-   Mac users who want an additional wireless trackpad.
-   Designers and illustrators who want to use an iPad as a drawing
    surface.
-   Developers and power users who want configurable gesture and
    shortcut controls.
-   Open-source contributors interested in Apple-platform input and
    device communication.

## 3. Supported modes

### 3.1 Trackpad mode --- MVP

Required: - Relative pointer movement. - Single tap / left click. -
Two-finger scrolling. - Right-click gesture. - Drag interaction. -
Pointer sensitivity setting. - Visible connection state. - Disconnect
and reconnect controls.

Later: - Three-finger gestures. - Configurable gesture-to-shortcut
mappings. - Pinch and other configurable gestures. - Multiple display
mapping and pointer-boundary handling.

### 3.2 Dedicated sketchpad --- second milestone

Required: - PencilKit-based canvas on iPad. - Apple Pencil drawing. -
Eraser and basic tool selection. - Undo and redo. - Stroke
synchronization to Mac. - Drawing preview on Mac. - Save and export.

Later: - Layers, advanced brushes, custom palettes and project files. -
Canvas size and resolution settings. - Export to common image and
document formats.

### 3.3 System-wide drawing-tablet mode --- research milestone

Goal: - Draw directly in third-party Mac applications. - Preserve
pressure, tilt, stylus identity and other tablet attributes where
supported.

Constraints: - Core Graphics mouse events provide pointer-style input,
not a full professional tablet protocol. - A virtual HID or other
system-level integration may require Apple entitlements, driver support
and careful compatibility work. - DriverKit entitlement availability
must be verified with Apple; do not assume approval. - This feature must
remain a separately scoped proof of concept until feasibility is proven.

### 3.4 Control-surface mode --- later milestone

-   Configurable shortcut buttons.
-   Media and system controls where supported.
-   Application-specific layouts.
-   Custom profiles.

## 4. Connectivity requirements

### Wi-Fi

-   Primary transport for MVP.
-   Local-network operation.
-   Manual IP connection can be used for the first prototype.
-   Bonjour discovery should replace manual IP entry in a later
    milestone.
-   Reconnection and connection-state handling are required before
    release.

### USB / wired

-   A desired product capability, not an MVP commitment.
-   Investigate supported wired IP networking and any applicable
    Apple-supported accessory or device communication paths.
-   Validate on physical iPad and Mac hardware.
-   Do not describe USB-C alone as proof that direct arbitrary USB
    communication is available.

## 5. Non-functional requirements

-   Responsive pointer control on a normal local network.
-   Smooth drawing preview.
-   No cloud dependency for core features.
-   Secure pairing and encrypted transport before public release.
-   Graceful handling of disconnects, sleep and app backgrounding.
-   Clear permission explanations.
-   Accessible, understandable UI.
-   Modular architecture and documented protocol.

## 6. Out of scope for the first MVP

-   Remote access over the public internet.
-   Cloud accounts or user synchronization.
-   Windows and Android clients.
-   Guaranteed compatibility with every creative application.
-   A signed and notarized privileged driver.
-   Universal USB support.

## 7. Acceptance criteria

### Trackpad MVP

1.  Both applications launch on supported physical devices.
2.  User can connect the iPad to the Mac on a reachable local network.
3.  Connection state is visible on both devices.
4.  iPad movement changes the Mac pointer position.
5.  Tap generates a left click.
6.  Disconnect is handled without crashing either app.

### Sketchpad milestone

1.  Apple Pencil strokes appear on the iPad canvas.
2.  Completed or streamed strokes appear on the Mac canvas.
3.  Drawing remains intact after connection interruption or
    resynchronization.
4.  User can save and export the drawing.

### Public beta gate

-   Pairing and transport are authenticated and encrypted.
-   Input messages are validated and rate-limited.
-   Permission setup and privacy behaviour are documented.
-   Test matrix is completed on physical hardware.

------------------------------------------------------------------------

# Technical Architecture

## 1. Overview

TouchBridge consists of two native applications and shared Swift
modules.

``` text
┌──────────────────────────────┐
│          iPad App             │
│                              │
│  SwiftUI application shell   │
│  ├─ Trackpad input           │
│  ├─ Gesture recognition      │
│  ├─ PencilKit sketchpad      │
│  └─ Connection manager       │
└──────────────┬───────────────┘
               │
       Shared message protocol
       Wi-Fi transport initially
       USB transport investigated
               │
┌──────────────▼───────────────┐
│          Mac App              │
│                              │
│  SwiftUI / AppKit shell      │
│  ├─ Connection listener      │
│  ├─ Input event handler      │
│  ├─ Mac drawing surface      │
│  ├─ Permission manager       │
│  └─ Settings / diagnostics   │
└──────────────────────────────┘
```

## 2. Platform responsibilities

### iPad application

-   SwiftUI for navigation, settings and mode selection.
-   UIKit for touch handling and gesture recognition.
-   PencilKit for the dedicated sketchpad.
-   Network.framework for transport.
-   Local persistence for user preferences and unsent drawing state.

### Mac companion

-   SwiftUI for settings and status.
-   AppKit for macOS-specific application behaviour.
-   Network.framework for accepting connections.
-   Core Graphics for standard pointer and mouse events.
-   Accessibility permission handling for input event posting.
-   PencilKit or a custom renderer for the synchronized sketchpad.

### Shared modules

-   Shared protocol models.
-   Transport abstractions.
-   Input and drawing data models.
-   Validation and versioning.
-   Security and pairing abstractions.

## 3. Proposed repository layout

``` text
TouchBridge/
├── Apps/
│   ├── TouchBridge-iPad/
│   │   ├── App/
│   │   ├── Features/
│   │   │   ├── Trackpad/
│   │   │   ├── Sketchpad/
│   │   │   ├── DrawingTablet/
│   │   │   └── Settings/
│   │   └── Resources/
│   └── TouchBridge-Mac/
│       ├── App/
│       ├── Features/
│       │   ├── Connection/
│       │   ├── Input/
│       │   ├── Sketchpad/
│       │   ├── Permissions/
│       │   └── Settings/
│       └── Resources/
├── Packages/
│   ├── SharedProtocol/
│   ├── Transport/
│   ├── InputCore/
│   ├── DrawingCore/
│   └── SecurityCore/
├── Tests/
│   ├── UnitTests/
│   ├── IntegrationTests/
│   └── HardwareTestPlans/
├── Documentation/
├── Scripts/
├── README.md
├── CONTRIBUTING.md
├── SECURITY.md
└── LICENSE
```

This is a logical structure. For the first Xcode prototype, it is
acceptable to begin with one Xcode project containing two app targets
and shared source files. Extract Swift packages when the shared code
stabilizes.

## 4. Architectural boundaries

### Input pipeline

Touch capture → gesture recognition → normalized input model → transport
→ Mac validation → macOS event adapter.

### Drawing pipeline

Pencil capture → stroke model → transport → Mac stroke renderer →
save/export.

### Transport pipeline

Discovery / pairing → authenticated session → framed messages →
validation → feature handler.

Keep feature logic independent of the transport. Trackpad and drawing
code should not directly depend on a specific Wi-Fi or USB
implementation.

## 5. Suggested framework use

  Framework                Use
  ------------------------ -------------------------------------------------
  SwiftUI                  Cross-platform UI structure
  UIKit                    iPad touch handling and Pencil interaction
  PencilKit                Native sketchpad capture and drawing data
  AppKit                   Mac application integration
  Network.framework        TCP connections, listeners and discovery
  Core Graphics            Standard macOS mouse and keyboard event posting
  ApplicationServices      Accessibility trust checks
  Foundation               Codable, data and concurrency primitives
  XCTest / Swift Testing   Automated tests

Use only platform-appropriate frameworks in each target. Do not assume
every PencilKit API behaves identically across iPadOS and macOS; verify
availability and API support against the deployment SDK.

## 6. Mac input integration

The first trackpad implementation should use standard macOS pointer
events through Core Graphics. The Mac user must explicitly grant the
necessary Accessibility permission.

This provides pointer movement and mouse-button behaviour. It does not
create a professional tablet device and does not guarantee pressure or
tilt delivery to third-party creative applications.

Keep the event posting implementation behind an adapter protocol so a
future input mechanism can be evaluated without changing the trackpad
feature.

## 7. Drawing architecture

Use PencilKit for the dedicated sketchpad.

Two synchronization strategies are possible:

1.  **Snapshot synchronization:** send a serialized drawing at defined
    intervals or after a stroke completes. Easier to implement and
    recover.
2.  **Incremental stroke synchronization:** transmit stroke identifiers
    and sampled points while drawing. Better for low-latency live
    preview, but requires ordering, buffering and recovery.

Recommended approach: - Begin with completed-stroke or debounced
snapshot synchronization. - Add incremental stroke streaming after the
basic canvas is stable. - Preserve a canonical drawing representation so
the Mac can recover after reconnecting.

## 8. Concurrency and performance

-   Keep UI updates on the main actor.
-   Keep network receive/send work off the main thread where
    appropriate.
-   Avoid blocking the UI with encoding or large drawing transfers.
-   Coalesce pointer movement when the sender is producing events faster
    than the network can deliver them.
-   Do not coalesce clicks or other discrete actions.
-   Batch drawing samples where practical.
-   Measure latency on real devices before optimizing.

## 9. Deployment targets

Proposed initial minimums: - iPadOS 17.0. - macOS 14.0.

These are project choices and should be revisited if a required API or
user-device support policy changes.

------------------------------------------------------------------------

# Xcode Project Setup

## 1. Development machine

Initial target environment: - Apple Silicon Mac. - Latest stable macOS
supported by the installed Xcode. - Latest stable Xcode compatible with
that macOS. - Physical USB-C iPad. - Apple Pencil compatible with that
iPad. - Git.

Use the latest stable Xcode release available for the installed macOS.
Do not assume a particular Xcode version based only on the macOS
version.

## 2. Install and verify Xcode

1.  Install Xcode from the Mac App Store or Apple's developer downloads.
2.  Launch Xcode and allow additional components to install.
3.  Accept the Xcode license.
4.  Install command-line tools if prompted.

Verify in Terminal:

``` bash
xcode-select --install
xcodebuild -version
swift --version
```

Select the Xcode developer directory if needed:

``` bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

Adjust the path if Xcode is installed elsewhere.

## 3. Create the iPad target

In Xcode: 1. File → New → Project. 2. Select iOS → App. 3. Product name:
`TouchBridge`. 4. Interface: SwiftUI. 5. Language: Swift. 6. Select a
unique organization identifier, for example `org.example`. 7. Use a
unique bundle identifier, for example `org.example.TouchBridge`.

## 4. Add the Mac target

1.  Select the project in the Project Navigator.
2.  File → New → Target.
3.  Select macOS → App.
4.  Product name: `TouchBridgeMac`.
5.  Interface: SwiftUI.
6.  Language: Swift.
7.  Use a unique bundle identifier, for example
    `org.example.TouchBridgeMac`.

Use a native macOS target, not Mac Catalyst, for the companion app.

## 5. Deployment targets

Suggested starting deployment targets: - iPadOS 17.0. - macOS 14.0.

Confirm API availability in Xcode as features are implemented.

## 6. Signing and device setup

-   Enable Automatically Manage Signing.
-   Select a development team if available.
-   Connect and unlock the iPad.
-   Accept the Trust This Computer prompt if shown.
-   Open Window → Devices and Simulators.
-   Confirm that Xcode recognizes the iPad.
-   Enable Developer Mode on the iPad if Xcode requires it.

A free Apple Account can be used for local development signing, subject
to Apple's current provisioning restrictions. Paid membership is not
required merely to begin coding.

## 7. Xcode groups and target membership

Create groups for: - Shared - iPad - Mac - Documentation - Tests

Shared protocol files must be included in both app targets or, later,
placed in a Swift package referenced by both targets.

Platform-specific files must belong only to their relevant target. Avoid
compiling UIKit-only code into the Mac target or AppKit-only code into
the iPad target.

## 8. Frameworks

Add frameworks only where needed: - iPad: SwiftUI, UIKit, PencilKit,
Network, Foundation. - Mac: SwiftUI, AppKit, Network, CoreGraphics,
ApplicationServices, Foundation. - Shared package: Foundation initially.

Most Apple SDK frameworks are imported directly in Swift source; they do
not need third-party package installation.

## 9. Local network privacy

Add a local network usage description to each app target that initiates
local network access:

`NSLocalNetworkUsageDescription`

Suggested user-facing description:

"TouchBridge connects to your Mac on your local network to send trackpad
and drawing input."

When Bonjour discovery is added, declare the exact Bonjour service type
in `NSBonjourServices`. The service type must match the one advertised
and browsed by the application.

## 10. Build and run order

1.  Build the Mac target.
2.  Build the iPad target for simulator to catch basic compile errors.
3.  Run the Mac app on the Mac.
4.  Run the iPad app on the physical iPad.
5.  Test network permission prompts.
6.  Test the connection on the same reachable local network.
7.  Test cursor input only after the Mac permission flow is understood.

## 11. Suggested first repository setup

``` bash
git init
git add .
git commit -m "Initial TouchBridge project structure"
git branch -M main
git remote add origin https://github.com/USERNAME/TouchBridge.git
git push -u origin main
```

Replace `USERNAME` with the actual GitHub account name.

## 12. Git ignore

At minimum, ignore: - `.DS_Store` - `DerivedData/` - `build/` -
`xcuserdata/` - `*.xcuserstate` - local signing credentials and secrets

Never commit private keys, provisioning credentials, passwords or
production pairing secrets.

------------------------------------------------------------------------

# Connectivity and Protocol Design

## 1. Transport strategy

### Wi-Fi first

Use Network.framework for local networking.

Initial development may use: - Mac: NWListener. - iPad: NWConnection. -
TCP transport. - A configurable development port.

Manual IP entry is acceptable for the first prototype. Bonjour discovery
should be implemented after the connection lifecycle is reliable.

### USB later

USB-C describes the connector, not a guaranteed generic app-to-app data
transport.

Investigate: - Supported wired IP networking configurations. -
Apple-supported accessory or device communication mechanisms where
applicable. - Whether the desired iPad and macOS versions expose a
supported route. - Behaviour on actual hardware, including power, trust
and network routing.

Do not promise direct USB communication until a working, supportable
design is demonstrated.

## 2. Connection lifecycle

Proposed states: - Disconnected - Discovering - Pairing - Connecting -
Connected - Reconnecting - Failed

Both apps should show the current state and provide a clear way to
disconnect.

Handle: - Wi-Fi loss. - Mac sleep and wake. - iPad app backgrounding. -
Peer application termination. - Duplicate connection attempts. - Stale
sessions.

## 3. Discovery

Use Bonjour service discovery through Network.framework.

The Mac advertises a project-specific service type. The iPad browses for
that service and displays available paired Macs.

Choose and document a stable service name and service type before public
beta. Register the exact service type in the iPad app's Bonjour privacy
configuration where required.

## 4. Pairing and security

Before public distribution: - Require explicit user-approved pairing. -
Authenticate the Mac and iPad. - Use TLS for transport. - Store device
credentials in Keychain. - Provide a way to revoke a paired device. -
Prevent replay and stale-session messages. - Validate all message fields
and payload sizes. - Rate-limit high-frequency input. - Reject unknown
protocol versions safely.

The early unauthenticated TCP prototype is for trusted-network
development only.

## 5. Protocol envelope

Every message should have: - Protocol version. - Session identifier. -
Sequence number. - Timestamp or monotonic event time. - Message type. -
Payload.

Example conceptual model:

``` text
MessageEnvelope
├── version
├── sessionID
├── sequence
├── timestamp
├── type
└── payload
```

Use Codable for the initial implementation. A binary encoding can be
evaluated later if profiling demonstrates a need.

## 6. Message categories

### Trackpad

-   Pointer movement.
-   Button down/up or click.
-   Scroll delta.
-   Gesture command.
-   Keyboard shortcut command, if explicitly enabled.

### Drawing

-   Stroke started.
-   Stroke samples.
-   Stroke completed.
-   Eraser or tool change.
-   Drawing snapshot.
-   Drawing acknowledgement.

### Session

-   Pairing.
-   Heartbeat.
-   Capability negotiation.
-   Configuration.
-   Disconnect.

## 7. Delivery semantics

  -----------------------------------------------------------------------
  Message                             Delivery requirement
  ----------------------------------- -----------------------------------
  Pointer movement                    Latest-value oriented; old movement
                                      may be coalesced

  Click / button state                Reliable and ordered

  Scroll                              Ordered

  Pencil samples                      Ordered within a stroke

  Drawing snapshot                    Reliable

  Pairing / configuration             Reliable

  Heartbeat                           Best effort
  -----------------------------------------------------------------------

Do not treat all messages identically. Pointer movement can be
coalesced, but a button-up event must never be silently dropped because
that could leave a mouse button logically held.

## 8. Coordinate model

Trackpad: - Send relative movement deltas. - Apply configurable
sensitivity on the Mac or in a clearly defined shared layer. - Account
for display scaling and pointer acceleration behaviour. - Test multiple
displays and display arrangements.

Drawing: - Use normalized canvas coordinates or a clearly defined canvas
coordinate system. - Include stroke identifier and point ordering. -
Preserve pressure and tilt values when available. - Include tool
metadata where supported.

## 9. Performance

Initial engineering targets, to be validated: - Pointer response: target
under 30 ms on a good local connection. - Drawing preview: target under
50 ms. - No visible pointer stutter during normal use. - No missing or
reordered drawing samples under normal conditions.

Measure on hardware. Do not claim these targets are achieved until
tested.

------------------------------------------------------------------------

# Feature Implementation Plan

## Phase 0 --- Project foundation

Deliver: - Xcode project with iPad and native Mac targets. - Shared
protocol module or shared source group. - Git repository and license. -
Build and run instructions. - Basic app shells.

Exit criteria: - Both apps compile and launch on their target platforms.

## Phase 1 --- Trackpad MVP

### Mac

-   Start a local listener.
-   Accept one iPad connection initially.
-   Decode and validate input messages.
-   Provide a pointer event adapter.
-   Request Accessibility permission with an explanation.
-   Show server and connection state.

### iPad

-   Connect to a manually entered Mac IP.
-   Display connection state.
-   Capture one-finger movement.
-   Send relative pointer deltas.
-   Send tap/click messages.
-   Provide disconnect.

### Acceptance tests

-   Connect on the same reachable Wi-Fi network.
-   Move the pointer in all directions.
-   Tap to click.
-   Disconnect and reconnect.
-   Verify the app remains responsive.

## Phase 2 --- Trackpad refinement

-   Two-finger scrolling.
-   Right-click.
-   Drag and button state handling.
-   Sensitivity and acceleration settings.
-   Gesture configuration.
-   Multi-display testing.
-   Input coalescing and queue limits.
-   Reconnection handling.

## Phase 3 --- Dedicated sketchpad

### iPad

-   PencilKit canvas.
-   Apple Pencil input.
-   Tool selection and eraser.
-   Undo / redo.
-   Drawing state persistence.

### Mac

-   Receive drawing data.
-   Render the drawing.
-   Save and export.
-   Recover from interrupted transfer.

Begin with completed-stroke or debounced snapshot synchronization. Move
to incremental point streaming after the basic path works.

## Phase 4 --- Automatic discovery and security

-   Bonjour advertisement and browsing.
-   Device pairing UX.
-   TLS.
-   Keychain credential storage.
-   Session authentication.
-   Replay protection.
-   Input validation and rate limiting.
-   Security documentation.

This phase must be completed before a public beta that accepts
connections on user networks.

## Phase 5 --- System-wide drawing research

Build a separate technical proof of concept.

Investigate: - What macOS input APIs expose. - How target creative apps
recognize tablet input. - Whether pressure and tilt can be delivered to
those apps. - Virtual HID / DriverKit feasibility. - Required Apple
entitlements and distribution constraints. - Compatibility across macOS
versions.

Exit criteria: - Demonstrated behaviour in named target applications. -
Documented limitations. - Entitlement and distribution feasibility
established.

Do not claim universal tablet compatibility based on a mouse-event
prototype.

## Phase 6 --- Wired transport research

Investigate supported wired IP or accessory paths. Validate on actual
USB-C iPad and Apple Silicon Mac hardware.

Document: - Required cable and adapters. - Supported OS versions. - User
setup steps. - Whether simultaneous charging is possible. - Reliability
and throughput. - Any platform restrictions.

## Phase 7 --- Public beta

-   Accessibility and local network permission guidance.
-   Privacy review.
-   Security review.
-   Crash and reconnection testing.
-   Release notes.
-   Installation guide.
-   Known limitations.
-   Contribution guidelines.

------------------------------------------------------------------------

# Development Roadmap

The following is a planning estimate for an early usable release. Actual
timing depends on developer experience, device availability, Apple
platform restrictions and test results.

  Sprint   Focus                     Main deliverable
  -------- ------------------------- ----------------------------------------------
  1        Project foundation        Both targets build and launch
  2        Local networking          iPad connects to Mac
  3        Pointer MVP               Cursor movement and click
  4        Trackpad refinement       Scroll, right-click, drag and sensitivity
  5        Drawing foundation        PencilKit canvas on iPad
  6        Drawing synchronization   Mac receives and displays drawing
  7        Discovery and security    Bonjour, pairing and TLS
  8        Stabilization             Reconnection, performance and hardware tests
  9+       Advanced research         System-wide tablet and wired transport

## Suggested 12-week target

### Weeks 1--2

-   Xcode setup.
-   Two app targets.
-   Shared models.
-   Basic local networking.

### Weeks 3--4

-   Pointer movement.
-   Click.
-   Scroll and drag.
-   Connection diagnostics.

### Weeks 5--6

-   PencilKit canvas.
-   Drawing persistence.
-   Mac drawing receiver.

### Weeks 7--8

-   Drawing synchronization improvements.
-   Bonjour discovery.
-   Pairing and TLS.

### Weeks 9--10

-   Performance testing.
-   Multiple display testing.
-   App lifecycle and reconnection.

### Weeks 11--12

-   Documentation.
-   Security review.
-   Public alpha preparation.

System-wide pressure-sensitive drawing and USB transport are not
guaranteed within this 12-week target. Treat them as separate research
tracks.

## Release stages

### Internal prototype

-   Manual IP connection.
-   Trackpad movement and click.
-   Basic sketchpad.

### Developer preview

-   Scroll and gesture improvements.
-   Drawing synchronization.
-   Diagnostics.

### Public alpha

-   Authenticated pairing.
-   TLS.
-   Bonjour discovery.
-   Installation and privacy documentation.

### Public beta

-   Hardware compatibility matrix.
-   Security review.
-   Recovery and performance tests.
-   Documented limitations.

### Stable release

-   Release criteria met.
-   Supported OS versions declared.
-   Known issues published.
-   Reproducible release process.

------------------------------------------------------------------------

# Security and Privacy

## 1. Principles

-   Local-first operation.
-   No cloud account required for core features.
-   No collection of screen contents by default.
-   No analytics or telemetry by default.
-   Explicit device pairing.
-   Encrypted network communication.
-   Minimal macOS permissions.
-   Clear user control over connection and disconnection.

## 2. macOS permissions

### Accessibility

May be required to post standard pointer and keyboard events through
macOS accessibility-controlled mechanisms.

Explain why the permission is needed and request it only when the user
enables the feature.

### Local Network

Required for local device communication and discovery. Provide a clear
usage description.

### Screen Recording

Not required for basic trackpad control or a dedicated sketchpad.
Request only if a future screen capture or remote-display feature
genuinely needs it.

### Input Monitoring

Not required merely to send pointer events. Request only if a future
feature needs to observe system-wide input and the design justifies it.

### DriverKit

A virtual HID or driver-based feature may require specific entitlements
and approval. Do not assume the entitlement is available.

## 3. Network security

The initial development prototype may use plain TCP only on a trusted
test network. It must not be treated as production-ready.

Before public beta: - Use TLS. - Authenticate both peers. - Pair
explicitly. - Store secrets in Keychain. - Rotate or revoke pairing
credentials. - Validate protocol versions. - Limit message sizes. -
Rate-limit input. - Protect against replay and stale sessions. - Handle
malformed payloads safely.

## 4. Data minimization

Transmit only what is required for the active feature: - Pointer deltas
and button actions for trackpad mode. - Stroke data for sketchpad
mode. - Explicit shortcut commands when enabled.

Do not transmit screen images, clipboard content or unrelated system
data by default.

## 5. Threat model

Consider: - Untrusted devices on the same Wi-Fi network. - Malformed
messages. - Replayed input messages. - Unauthorized pointer control. -
Excessive message rates. - Compromised pairing credentials. - Accidental
exposure of a development listener.

The Mac companion should reject unpaired peers and expose a clear
emergency disconnect.

## 6. Public release gate

Do not ship a network listener that accepts unauthenticated input from
arbitrary local devices. Complete pairing, TLS, validation and security
testing first.

------------------------------------------------------------------------

# Testing and Release Checklist

## 1. Test environments

Test on: - Apple Silicon Mac. - Physical USB-C iPad. - Compatible Apple
Pencil. - At least one normal home or office Wi-Fi network. - A network
with client isolation or guest mode, to verify failure messaging.

Record exact device models and OS versions in test results.

## 2. Trackpad test cases

-   Connect successfully.
-   Move pointer up, down, left and right.
-   Move pointer slowly and quickly.
-   Tap to click.
-   Right-click gesture.
-   Two-finger scrolling.
-   Drag and release.
-   Disconnect during movement.
-   Reconnect after Wi-Fi interruption.
-   Mac sleep and wake.
-   iPad app background and foreground.
-   Test multiple Mac displays and different scaling configurations.

## 3. Drawing test cases

-   Pencil draws on iPad canvas.
-   Finger behaviour matches drawing policy.
-   Pressure changes are preserved where available.
-   Tilt data is captured where supported.
-   Eraser works.
-   Undo and redo work.
-   Mac receives drawing.
-   Drawing remains correct after reconnect.
-   Large drawings do not freeze the UI.
-   Exported files open correctly.

## 4. Security tests

-   Unpaired peer is rejected.
-   Invalid protocol version is rejected safely.
-   Malformed message does not crash the app.
-   Oversized payload is rejected.
-   Replayed or stale session messages are rejected.
-   Revoked device cannot reconnect.
-   TLS certificate or peer authentication failure is handled.
-   Disconnect immediately stops accepting input from that session.

## 5. Performance measurements

Record: - Pointer input-to-display latency. - Drawing input-to-preview
latency. - Message rate. - CPU usage. - Memory use during long
sessions. - Reconnection time. - Data loss or reordering.

Proposed initial targets: - Pointer response below 30 ms on a good local
network. - Drawing preview below 50 ms. - No lost completed strokes
during normal operation.

These are targets, not claims of current performance.

## 6. Release checklist

### Product

-   [ ] App names, icons and version numbers set.
-   [ ] Supported OS versions documented.
-   [ ] Known limitations documented.
-   [ ] Permission explanations reviewed.

### Engineering

-   [ ] Both targets build in Release configuration.
-   [ ] Unit tests pass.
-   [ ] Integration tests pass.
-   [ ] Physical-device tests completed.
-   [ ] Reconnection behaviour verified.
-   [ ] No development secrets committed.

### Security

-   [ ] TLS enabled.
-   [ ] Pairing and authentication enabled.
-   [ ] Input validation implemented.
-   [ ] Rate limits implemented.
-   [ ] Security contact and reporting process published.

### Open source

-   [ ] License included.
-   [ ] README complete.
-   [ ] CONTRIBUTING guide included.
-   [ ] Code of Conduct included.
-   [ ] Security policy included.
-   [ ] Release notes prepared.

------------------------------------------------------------------------

# Architecture Decision Records

## ADR-001: Native Swift applications

**Decision:** Use SwiftUI with UIKit on iPad and AppKit on Mac.

**Reason:** The product depends on native touch, Pencil and macOS
integration. A cross-platform UI framework would not remove the need for
platform-specific code.

## ADR-002: Wi-Fi first

**Decision:** Implement local Wi-Fi transport before wired connectivity.

**Reason:** Network.framework provides a practical native path for local
communication. USB-C does not guarantee a generic app-to-app data
channel.

## ADR-003: Dedicated sketchpad before system-wide tablet mode

**Decision:** Deliver a PencilKit-based synchronized canvas before
pursuing virtual tablet input.

**Reason:** A dedicated canvas is feasible without a privileged system
driver. Professional system-wide pressure and tilt support has
additional macOS integration and entitlement risks.

## ADR-004: Shared protocol boundary

**Decision:** Keep message models and transport contracts separate from
UI and feature implementations.

**Reason:** This allows Wi-Fi and a future wired transport to use the
same feature protocol.

## ADR-005: No external dependencies for MVP

**Decision:** Use Apple frameworks and Swift Package Manager only for
internal modules initially.

**Reason:** Reduces dependency risk and simplifies open-source
onboarding.

## ADR-006: Apache License 2.0 proposal

**Decision:** Use Apache License 2.0 unless project maintainers choose
another license before the first public release.

**Reason:** Permissive reuse with an express patent grant. Confirm the
final licensing choice and include the complete license text before
publishing.
