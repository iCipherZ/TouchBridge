# Testing and Release Checklist

## 1. Test environments

Test on:
- Apple Silicon Mac.
- Physical USB-C iPad.
- Compatible Apple Pencil.
- At least one normal home or office Wi-Fi network.
- A network with client isolation or guest mode, to verify failure messaging.

Record exact device models and OS versions in test results.

## 2. Trackpad test cases

- Connect successfully.
- Move pointer up, down, left and right.
- Move pointer slowly and quickly.
- Tap to click.
- Right-click gesture.
- Two-finger scrolling.
- Drag and release.
- Disconnect during movement.
- Reconnect after Wi-Fi interruption.
- Mac sleep and wake.
- iPad app background and foreground.
- Test multiple Mac displays and different scaling configurations.

## 3. Drawing test cases

- Pencil draws on iPad canvas.
- Finger behaviour matches drawing policy.
- Pressure changes are preserved where available.
- Tilt data is captured where supported.
- Eraser works.
- Undo and redo work.
- Mac receives drawing.
- Drawing remains correct after reconnect.
- Large drawings do not freeze the UI.
- Exported files open correctly.

## 4. Security tests

- Unpaired peer is rejected.
- Invalid protocol version is rejected safely.
- Malformed message does not crash the app.
- Oversized payload is rejected.
- Replayed or stale session messages are rejected.
- Revoked device cannot reconnect.
- TLS certificate or peer authentication failure is handled.
- Disconnect immediately stops accepting input from that session.

## 5. Performance measurements

Record:
- Pointer input-to-display latency.
- Drawing input-to-preview latency.
- Message rate.
- CPU usage.
- Memory use during long sessions.
- Reconnection time.
- Data loss or reordering.

Proposed initial targets:
- Pointer response below 30 ms on a good local network.
- Drawing preview below 50 ms.
- No lost completed strokes during normal operation.

These are targets, not claims of current performance.

## 6. Release checklist

### Product
- [ ] App names, icons and version numbers set.
- [ ] Supported OS versions documented.
- [ ] Known limitations documented.
- [ ] Permission explanations reviewed.

### Engineering
- [ ] Both targets build in Release configuration.
- [ ] Unit tests pass.
- [ ] Integration tests pass.
- [ ] Physical-device tests completed.
- [ ] Reconnection behaviour verified.
- [ ] No development secrets committed.

### Security
- [ ] TLS enabled.
- [ ] Pairing and authentication enabled.
- [ ] Input validation implemented.
- [ ] Rate limits implemented.
- [ ] Security contact and reporting process published.

### Open source
- [ ] License included.
- [ ] README complete.
- [ ] CONTRIBUTING guide included.
- [ ] Code of Conduct included.
- [ ] Security policy included.
- [ ] Release notes prepared.
