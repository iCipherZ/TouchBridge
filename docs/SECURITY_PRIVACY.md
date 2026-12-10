# Security and Privacy

## 1. Principles

- Local-first operation.
- No cloud account required for core features.
- No collection of screen contents by default.
- No analytics or telemetry by default.
- Explicit device pairing.
- Encrypted network communication.
- Minimal macOS permissions.
- Clear user control over connection and disconnection.

## 2. macOS permissions

### Accessibility
May be required to post standard pointer and keyboard events through macOS accessibility-controlled mechanisms.

Explain why the permission is needed and request it only when the user enables the feature.

### Local Network
Required for local device communication and discovery. Provide a clear usage description.

### Screen Recording
Not required for basic trackpad control or a dedicated sketchpad. Request only if a future screen capture or remote-display feature genuinely needs it.

### Input Monitoring
Not required merely to send pointer events. Request only if a future feature needs to observe system-wide input and the design justifies it.

### DriverKit
A virtual HID or driver-based feature may require specific entitlements and approval. Do not assume the entitlement is available.

## 3. Network security

The initial development prototype may use plain TCP only on a trusted test network. It must not be treated as production-ready.

Before public beta:
- Use TLS.
- Authenticate both peers.
- Pair explicitly.
- Store secrets in Keychain.
- Rotate or revoke pairing credentials.
- Validate protocol versions.
- Limit message sizes.
- Rate-limit input.
- Protect against replay and stale sessions.
- Handle malformed payloads safely.

## 4. Data minimization

Transmit only what is required for the active feature:
- Pointer deltas and button actions for trackpad mode.
- Stroke data for sketchpad mode.
- Explicit shortcut commands when enabled.

Do not transmit screen images, clipboard content or unrelated system data by default.

## 5. Threat model

Consider:
- Untrusted devices on the same Wi-Fi network.
- Malformed messages.
- Replayed input messages.
- Unauthorized pointer control.
- Excessive message rates.
- Compromised pairing credentials.
- Accidental exposure of a development listener.

The Mac companion should reject unpaired peers and expose a clear emergency disconnect.

## 6. Public release gate

Do not ship a network listener that accepts unauthenticated input from arbitrary local devices. Complete pairing, TLS, validation and security testing first.
