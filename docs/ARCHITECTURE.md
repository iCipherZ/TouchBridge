# Technical Architecture

## 1. Overview

TouchBridge consists of two native applications and shared Swift modules.

```text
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
- SwiftUI for navigation, settings and mode selection.
- UIKit for touch handling and gesture recognition.
- PencilKit for the dedicated sketchpad.
- Network.framework for transport.
- Local persistence for user preferences and unsent drawing state.

### Mac companion
- SwiftUI for settings and status.
- AppKit for macOS-specific application behaviour.
- Network.framework for accepting connections.
- Core Graphics for standard pointer and mouse events.
- Accessibility permission handling for input event posting.
- PencilKit or a custom renderer for the synchronized sketchpad.

### Shared modules
- Shared protocol models.
- Transport abstractions.
- Input and drawing data models.
- Validation and versioning.
- Security and pairing abstractions.

## 3. Proposed repository layout

```text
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

This is a logical structure. For the first Xcode prototype, it is acceptable to begin with one Xcode project containing two app targets and shared source files. Extract Swift packages when the shared code stabilizes.

## 4. Architectural boundaries

### Input pipeline
Touch capture → gesture recognition → normalized input model → transport → Mac validation → macOS event adapter.

### Drawing pipeline
Pencil capture → stroke model → transport → Mac stroke renderer → save/export.

### Transport pipeline
Discovery / pairing → authenticated session → framed messages → validation → feature handler.

Keep feature logic independent of the transport. Trackpad and drawing code should not directly depend on a specific Wi-Fi or USB implementation.

## 5. Suggested framework use

| Framework | Use |
|---|---|
| SwiftUI | Cross-platform UI structure |
| UIKit | iPad touch handling and Pencil interaction |
| PencilKit | Native sketchpad capture and drawing data |
| AppKit | Mac application integration |
| Network.framework | TCP connections, listeners and discovery |
| Core Graphics | Standard macOS mouse and keyboard event posting |
| ApplicationServices | Accessibility trust checks |
| Foundation | Codable, data and concurrency primitives |
| XCTest / Swift Testing | Automated tests |

Use only platform-appropriate frameworks in each target. Do not assume every PencilKit API behaves identically across iPadOS and macOS; verify availability and API support against the deployment SDK.

## 6. Mac input integration

The first trackpad implementation should use standard macOS pointer events through Core Graphics. The Mac user must explicitly grant the necessary Accessibility permission.

This provides pointer movement and mouse-button behaviour. It does not create a professional tablet device and does not guarantee pressure or tilt delivery to third-party creative applications.

Keep the event posting implementation behind an adapter protocol so a future input mechanism can be evaluated without changing the trackpad feature.

## 7. Drawing architecture

Use PencilKit for the dedicated sketchpad.

Two synchronization strategies are possible:

1. **Snapshot synchronization:** send a serialized drawing at defined intervals or after a stroke completes. Easier to implement and recover.
2. **Incremental stroke synchronization:** transmit stroke identifiers and sampled points while drawing. Better for low-latency live preview, but requires ordering, buffering and recovery.

Recommended approach:
- Begin with completed-stroke or debounced snapshot synchronization.
- Add incremental stroke streaming after the basic canvas is stable.
- Preserve a canonical drawing representation so the Mac can recover after reconnecting.

## 8. Concurrency and performance

- Keep UI updates on the main actor.
- Keep network receive/send work off the main thread where appropriate.
- Avoid blocking the UI with encoding or large drawing transfers.
- Coalesce pointer movement when the sender is producing events faster than the network can deliver them.
- Do not coalesce clicks or other discrete actions.
- Batch drawing samples where practical.
- Measure latency on real devices before optimizing.

## 9. Deployment targets

Proposed initial minimums:
- iPadOS 17.0.
- macOS 14.0.

These are project choices and should be revisited if a required API or user-device support policy changes.
