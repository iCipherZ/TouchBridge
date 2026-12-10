# Product Requirements

## 1. Product vision

TouchBridge is an open-source native iPad and Mac application pair. The iPad provides touch, Pencil and optional shortcut controls; the Mac companion interprets the received input and integrates with macOS.

## 2. Target users

- Mac users who want an additional wireless trackpad.
- Designers and illustrators who want to use an iPad as a drawing surface.
- Developers and power users who want configurable gesture and shortcut controls.
- Open-source contributors interested in Apple-platform input and device communication.

## 3. Supported modes

### 3.1 Trackpad mode — MVP

Required:
- Relative pointer movement.
- Single tap / left click.
- Two-finger scrolling.
- Right-click gesture.
- Drag interaction.
- Pointer sensitivity setting.
- Visible connection state.
- Disconnect and reconnect controls.

Later:
- Three-finger gestures.
- Configurable gesture-to-shortcut mappings.
- Pinch and other configurable gestures.
- Multiple display mapping and pointer-boundary handling.

### 3.2 Dedicated sketchpad — second milestone

Required:
- PencilKit-based canvas on iPad.
- Apple Pencil drawing.
- Eraser and basic tool selection.
- Undo and redo.
- Stroke synchronization to Mac.
- Drawing preview on Mac.
- Save and export.

Later:
- Layers, advanced brushes, custom palettes and project files.
- Canvas size and resolution settings.
- Export to common image and document formats.

### 3.3 System-wide drawing-tablet mode — research milestone

Goal:
- Draw directly in third-party Mac applications.
- Preserve pressure, tilt, stylus identity and other tablet attributes where supported.

Constraints:
- Core Graphics mouse events provide pointer-style input, not a full professional tablet protocol.
- A virtual HID or other system-level integration may require Apple entitlements, driver support and careful compatibility work.
- DriverKit entitlement availability must be verified with Apple; do not assume approval.
- This feature must remain a separately scoped proof of concept until feasibility is proven.

### 3.4 Control-surface mode — later milestone

- Configurable shortcut buttons.
- Media and system controls where supported.
- Application-specific layouts.
- Custom profiles.

## 4. Connectivity requirements

### Wi-Fi
- Primary transport for MVP.
- Local-network operation.
- Manual IP connection can be used for the first prototype.
- Bonjour discovery should replace manual IP entry in a later milestone.
- Reconnection and connection-state handling are required before release.

### USB / wired
- A desired product capability, not an MVP commitment.
- Investigate supported wired IP networking and any applicable Apple-supported accessory or device communication paths.
- Validate on physical iPad and Mac hardware.
- Do not describe USB-C alone as proof that direct arbitrary USB communication is available.

## 5. Non-functional requirements

- Responsive pointer control on a normal local network.
- Smooth drawing preview.
- No cloud dependency for core features.
- Secure pairing and encrypted transport before public release.
- Graceful handling of disconnects, sleep and app backgrounding.
- Clear permission explanations.
- Accessible, understandable UI.
- Modular architecture and documented protocol.

## 6. Out of scope for the first MVP

- Remote access over the public internet.
- Cloud accounts or user synchronization.
- Windows and Android clients.
- Guaranteed compatibility with every creative application.
- A signed and notarized privileged driver.
- Universal USB support.

## 7. Acceptance criteria

### Trackpad MVP
1. Both applications launch on supported physical devices.
2. User can connect the iPad to the Mac on a reachable local network.
3. Connection state is visible on both devices.
4. iPad movement changes the Mac pointer position.
5. Tap generates a left click.
6. Disconnect is handled without crashing either app.

### Sketchpad milestone
1. Apple Pencil strokes appear on the iPad canvas.
2. Completed or streamed strokes appear on the Mac canvas.
3. Drawing remains intact after connection interruption or resynchronization.
4. User can save and export the drawing.

### Public beta gate
- Pairing and transport are authenticated and encrypted.
- Input messages are validated and rate-limited.
- Permission setup and privacy behaviour are documented.
- Test matrix is completed on physical hardware.
