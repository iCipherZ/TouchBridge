# Connectivity and Protocol Design

## 1. Transport strategy

### Wi-Fi first
Use Network.framework for local networking.

Initial development may use:
- Mac: NWListener.
- iPad: NWConnection.
- TCP transport.
- A configurable development port.

Manual IP entry is acceptable for the first prototype. Bonjour discovery should be implemented after the connection lifecycle is reliable.

### USB later
USB-C describes the connector, not a guaranteed generic app-to-app data transport.

Investigate:
- Supported wired IP networking configurations.
- Apple-supported accessory or device communication mechanisms where applicable.
- Whether the desired iPad and macOS versions expose a supported route.
- Behaviour on actual hardware, including power, trust and network routing.

Do not promise direct USB communication until a working, supportable design is demonstrated.

## 2. Connection lifecycle

Proposed states:
- Disconnected
- Discovering
- Pairing
- Connecting
- Connected
- Reconnecting
- Failed

Both apps should show the current state and provide a clear way to disconnect.

Handle:
- Wi-Fi loss.
- Mac sleep and wake.
- iPad app backgrounding.
- Peer application termination.
- Duplicate connection attempts.
- Stale sessions.

## 3. Discovery

Use Bonjour service discovery through Network.framework.

The Mac advertises a project-specific service type. The iPad browses for that service and displays available paired Macs.

Choose and document a stable service name and service type before public beta. Register the exact service type in the iPad app's Bonjour privacy configuration where required.

## 4. Pairing and security

Before public distribution:
- Require explicit user-approved pairing.
- Authenticate the Mac and iPad.
- Use TLS for transport.
- Store device credentials in Keychain.
- Provide a way to revoke a paired device.
- Prevent replay and stale-session messages.
- Validate all message fields and payload sizes.
- Rate-limit high-frequency input.
- Reject unknown protocol versions safely.

The early unauthenticated TCP prototype is for trusted-network development only.

## 5. Protocol envelope

Every message should have:
- Protocol version.
- Session identifier.
- Sequence number.
- Timestamp or monotonic event time.
- Message type.
- Payload.

Example conceptual model:

```text
MessageEnvelope
├── version
├── sessionID
├── sequence
├── timestamp
├── type
└── payload
```

Use Codable for the initial implementation. A binary encoding can be evaluated later if profiling demonstrates a need.

## 6. Message categories

### Trackpad
- Pointer movement.
- Button down/up or click.
- Scroll delta.
- Gesture command.
- Keyboard shortcut command, if explicitly enabled.

### Drawing
- Stroke started.
- Stroke samples.
- Stroke completed.
- Eraser or tool change.
- Drawing snapshot.
- Drawing acknowledgement.

### Session
- Pairing.
- Heartbeat.
- Capability negotiation.
- Configuration.
- Disconnect.

## 7. Delivery semantics

| Message | Delivery requirement |
|---|---|
| Pointer movement | Latest-value oriented; old movement may be coalesced |
| Click / button state | Reliable and ordered |
| Scroll | Ordered |
| Pencil samples | Ordered within a stroke |
| Drawing snapshot | Reliable |
| Pairing / configuration | Reliable |
| Heartbeat | Best effort |

Do not treat all messages identically. Pointer movement can be coalesced, but a button-up event must never be silently dropped because that could leave a mouse button logically held.

## 8. Coordinate model

Trackpad:
- Send relative movement deltas.
- Apply configurable sensitivity on the Mac or in a clearly defined shared layer.
- Account for display scaling and pointer acceleration behaviour.
- Test multiple displays and display arrangements.

Drawing:
- Use normalized canvas coordinates or a clearly defined canvas coordinate system.
- Include stroke identifier and point ordering.
- Preserve pressure and tilt values when available.
- Include tool metadata where supported.

## 9. Performance

Initial engineering targets, to be validated:
- Pointer response: target under 30 ms on a good local connection.
- Drawing preview: target under 50 ms.
- No visible pointer stutter during normal use.
- No missing or reordered drawing samples under normal conditions.

Measure on hardware. Do not claim these targets are achieved until tested.
