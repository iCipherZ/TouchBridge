# Architecture Decision Records

## ADR-001: Native Swift applications

**Decision:** Use SwiftUI with UIKit on iPad and AppKit on Mac.

**Reason:** The product depends on native touch, Pencil and macOS integration. A cross-platform UI framework would not remove the need for platform-specific code.

## ADR-002: Nearby Multipeer before USB

**Decision:** Use MultipeerConnectivity (Bluetooth + peer-to-peer Wi‑Fi) for seamless discovery and transport before investigating wired USB IP.

**Reason:** Manual LAN IP entry is fragile and not smooth. Multipeer gives automatic nearby pairing without typing addresses. USB-C does not provide a generic app-to-app data channel by itself; wired IP remains a separate research track.

## ADR-003: Dedicated sketchpad before system-wide tablet mode

**Decision:** Deliver a PencilKit-based synchronized canvas before pursuing virtual tablet input.

**Reason:** A dedicated canvas is feasible without a privileged system driver. Professional system-wide pressure and tilt support has additional macOS integration and entitlement risks.

## ADR-004: Shared protocol boundary

**Decision:** Keep message models and transport contracts separate from UI and feature implementations.

**Reason:** This allows Wi-Fi and a future wired transport to use the same feature protocol.

## ADR-005: No external dependencies for MVP

**Decision:** Use Apple frameworks and Swift Package Manager only for internal modules initially.

**Reason:** Reduces dependency risk and simplifies open-source onboarding.

## ADR-006: Apache License 2.0 proposal

**Decision:** Use Apache License 2.0 unless project maintainers choose another license before the first public release.

**Reason:** Permissive reuse with an express patent grant. Confirm the final licensing choice and include the complete license text before publishing.
