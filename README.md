# TouchBridge
## Open-source iPad Trackpad and Drawing Tablet for macOS

**Project status:** Phase 3 sketchpad sync (Multipeer trackpad + PencilKit canvas)  
**Working name:** TouchBridge  
**License:** Apache License 2.0  
**Platforms:** iPadOS + macOS  
**Connectivity goals:** Wi-Fi first; USB investigated as a later transport

TouchBridge aims to turn an iPad into a configurable input surface for a Mac. It combines four related experiences:

1. **Trackpad mode** — use iPad touch gestures to control the Mac pointer, click and scroll.
2. **Sketchpad mode** — draw on an iPad canvas and synchronize the drawing to a Mac companion app.
3. **Drawing-tablet mode** — investigate input integration that lets creative applications receive tablet-like input system-wide.
4. **Control-surface mode** — provide configurable shortcuts and productivity controls.

The first release should prioritize a dependable Wi-Fi trackpad and a dedicated synchronized sketchpad. System-wide pressure-sensitive tablet support and wired USB transport are advanced investigations, not assumptions.

## Product principles

- Native Apple-platform implementation.
- Local-first operation; no cloud service required.
- Explicit device pairing and encrypted communication before public distribution.
- Separate input, drawing and transport modules.
- Useful functionality without requiring a privileged driver.
- Open documentation and reproducible development steps.

## Documentation

- [Product requirements](docs/PRODUCT_REQUIREMENTS.md)
- [Technical architecture](docs/ARCHITECTURE.md)
- [Xcode project setup](docs/XCODE_SETUP.md)
- [Connectivity and protocol](docs/CONNECTIVITY_PROTOCOL.md)
- [Feature implementation plan](docs/IMPLEMENTATION_PLAN.md)
- [Development roadmap](docs/ROADMAP.md)
- [Security and privacy](docs/SECURITY_PRIVACY.md)
- [Testing and release checklist](docs/TESTING_RELEASE.md)
- [Architecture decision records](docs/DECISIONS.md)

## Initial scope

### First usable milestone
- Mac companion app starts a local network service.
- iPad app connects to the Mac.
- iPad touch movement controls the Mac pointer.
- Tap and click are supported.
- Basic scrolling is added after pointer movement and click are stable.
- Mac displays connection state and provides a clear disconnect control.

### Next milestone
- Apple Pencil drawing in a dedicated iPad canvas.
- Stroke data is synchronized to a Mac canvas.
- Save and export drawing files.

### Later investigations
- Automatic Bonjour discovery.
- Secure pairing and TLS.
- USB / wired IP transport.
- System-wide tablet input with pressure and tilt.
- Custom gestures and productivity controls.

## Important limitations

A normal macOS mouse event is not equivalent to a professional graphics-tablet event. Sending pointer movement and clicks does not guarantee that applications such as Photoshop, Illustrator or Blender receive native tablet pressure, tilt or stylus identity.

Likewise, a USB-C connector does not automatically provide a generic application-level USB data channel between iPadOS and macOS. Wired support must be tested against a documented and supported transport method.

Do not advertise system-wide pressure-sensitive tablet support or universal USB support until it has been demonstrated on real hardware.

## Development status

Phase 1.5 delivers a nearby trackpad prototype:

- Mac advertises over **MultipeerConnectivity** (Bluetooth + peer-to-peer Wi‑Fi).
- iPad auto-discovers the Mac and connects — no IP typing.
- Pointer deltas use **unreliable** sends for lower latency; clicks stay reliable.
- Mac posts Core Graphics pointer events (requires **Accessibility** permission).

A USB cable does **not** provide a generic app-to-app data channel by itself. Keep Bluetooth on; the cable can still charge. Wired IP transport remains a later investigation.

## Try the trackpad

1. Run **TouchBridge Mac** (`/Applications/TouchBridgeMac.app` or Xcode). Enable it in **Accessibility**.
2. Confirm it shows **Waiting for nearby iPad**.
3. Run **TouchBridge** on the iPad (Bluetooth on). Allow Local Network if asked.
4. It should find the Mac automatically; otherwise tap the Mac in the list.
5. Drag on the trackpad / use **Test nudge**.

## Build

Requires Xcode with iOS and macOS SDKs, plus [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```bash
# Recreate the Xcode project from project.yml (safe to re-run after editing sources)
xcodegen generate

# Mac companion
xcodebuild -scheme TouchBridgeMac -destination 'platform=macOS' -configuration Debug build

# iPad app (simulator; use a device destination when a physical iPad is attached)
xcodebuild -scheme TouchBridge -destination 'generic/platform=iOS Simulator' -configuration Debug build
```

Open `TouchBridge.xcodeproj` in Xcode to run interactively. Automatically Manage Signing is enabled; select a Development Team in Xcode if you need to run on a physical iPad.

Repository layout: `Shared/` (protocol + framing), `iPad/` (client + trackpad), `Mac/` (server + pointer adapter), `docs/`, `Tests/`, `project.yml`, `LICENSE`.
