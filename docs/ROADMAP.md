# Development Roadmap

The following is a planning estimate for an early usable release. Actual timing depends on developer experience, device availability, Apple platform restrictions and test results.

| Sprint | Focus | Main deliverable |
|---|---|---|
| 1 | Project foundation | Both targets build and launch |
| 2 | Local networking | iPad connects to Mac |
| 3 | Pointer MVP | Cursor movement and click |
| 4 | Trackpad refinement | Scroll, right-click, drag and sensitivity |
| 5 | Drawing foundation | PencilKit canvas on iPad |
| 6 | Drawing synchronization | Mac receives and displays drawing |
| 7 | Discovery and security | Bonjour, pairing and TLS |
| 8 | Stabilization | Reconnection, performance and hardware tests |
| 9+ | Advanced research | System-wide tablet and wired transport |

## Suggested 12-week target

### Weeks 1–2
- Xcode setup.
- Two app targets.
- Shared models.
- Basic local networking.

### Weeks 3–4
- Pointer movement.
- Click.
- Scroll and drag.
- Connection diagnostics.

### Weeks 5–6
- PencilKit canvas.
- Drawing persistence.
- Mac drawing receiver.

### Weeks 7–8
- Drawing synchronization improvements.
- Bonjour discovery.
- Pairing and TLS.

### Weeks 9–10
- Performance testing.
- Multiple display testing.
- App lifecycle and reconnection.

### Weeks 11–12
- Documentation.
- Security review.
- Public alpha preparation.

System-wide pressure-sensitive drawing and USB transport are not guaranteed within this 12-week target. Treat them as separate research tracks.

## Release stages

### Internal prototype
- Manual IP connection.
- Trackpad movement and click.
- Basic sketchpad.

### Developer preview
- Scroll and gesture improvements.
- Drawing synchronization.
- Diagnostics.

### Public alpha
- Authenticated pairing.
- TLS.
- Bonjour discovery.
- Installation and privacy documentation.

### Public beta
- Hardware compatibility matrix.
- Security review.
- Recovery and performance tests.
- Documented limitations.

### Stable release
- Release criteria met.
- Supported OS versions declared.
- Known issues published.
- Reproducible release process.
