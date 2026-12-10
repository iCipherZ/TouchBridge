# Xcode Project Setup

## 1. Development machine

Initial target environment:
- Apple Silicon Mac.
- Latest stable macOS supported by the installed Xcode.
- Latest stable Xcode compatible with that macOS.
- Physical USB-C iPad.
- Apple Pencil compatible with that iPad.
- Git.

Use the latest stable Xcode release available for the installed macOS. Do not assume a particular Xcode version based only on the macOS version.

## 2. Install and verify Xcode

1. Install Xcode from the Mac App Store or Apple's developer downloads.
2. Launch Xcode and allow additional components to install.
3. Accept the Xcode license.
4. Install command-line tools if prompted.

Verify in Terminal:

```bash
xcode-select --install
xcodebuild -version
swift --version
```

Select the Xcode developer directory if needed:

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

Adjust the path if Xcode is installed elsewhere.

## 3. Preferred: regenerate with XcodeGen

This repository keeps the Xcode project reproducible via `project.yml`. From the repo root:

```bash
brew install xcodegen   # once
xcodegen generate
```

That creates `TouchBridge.xcodeproj` with:
- iPadOS app target `TouchBridge` — bundle ID `com.touchbridge.TouchBridge`, deployment iPadOS 17.0, SwiftUI.
- Native macOS app target `TouchBridgeMac` — bundle ID `com.touchbridge.TouchBridgeMac`, deployment macOS 14.0, SwiftUI (not Catalyst).
- Shared sources under `Shared/`, platform sources under `iPad/` and `Mac/`, tests under `Tests/`, docs under `docs/`.

## 4. Alternate: create targets in Xcode manually

If you are not using XcodeGen:

### iPad target
1. File → New → Project.
2. Select iOS → App.
3. Product name: `TouchBridge`.
4. Interface: SwiftUI.
5. Language: Swift.
6. Organization identifier: `com.touchbridge`.
7. Bundle identifier: `com.touchbridge.TouchBridge`.

### Mac target
1. Select the project in the Project Navigator.
2. File → New → Target.
3. Select macOS → App.
4. Product name: `TouchBridgeMac`.
5. Interface: SwiftUI.
6. Language: Swift.
7. Bundle identifier: `com.touchbridge.TouchBridgeMac`.

Use a native macOS target, not Mac Catalyst, for the companion app.

## 5. Deployment targets

Suggested starting deployment targets:
- iPadOS 17.0.
- macOS 14.0.

Confirm API availability in Xcode as features are implemented.

## 6. Signing and device setup

- Enable Automatically Manage Signing.
- Select a development team if available.
- Connect and unlock the iPad.
- Accept the Trust This Computer prompt if shown.
- Open Window → Devices and Simulators.
- Confirm that Xcode recognizes the iPad.
- Enable Developer Mode on the iPad if Xcode requires it.

A free Apple Account can be used for local development signing, subject to Apple's current provisioning restrictions. Paid membership is not required merely to begin coding.

## 7. Xcode groups and target membership

Create groups for:
- Shared
- iPad
- Mac
- Documentation
- Tests

Shared protocol files must be included in both app targets or, later, placed in a Swift package referenced by both targets.

Platform-specific files must belong only to their relevant target. Avoid compiling UIKit-only code into the Mac target or AppKit-only code into the iPad target.

## 8. Frameworks

Add frameworks only where needed:
- iPad: SwiftUI, UIKit, PencilKit, Network, Foundation.
- Mac: SwiftUI, AppKit, Network, CoreGraphics, ApplicationServices, Foundation.
- Shared package: Foundation initially.

Most Apple SDK frameworks are imported directly in Swift source; they do not need third-party package installation.

## 9. Local network privacy

Add a local network usage description to each app target that initiates local network access:

`NSLocalNetworkUsageDescription`

Suggested user-facing description:

“TouchBridge connects to your Mac on your local network to send trackpad and drawing input.”

When Bonjour discovery is added, declare the exact Bonjour service type in `NSBonjourServices`. The service type must match the one advertised and browsed by the application.

## 10. Build and run order

1. Build the Mac target.
2. Build the iPad target for simulator to catch basic compile errors.
3. Run the Mac app on the Mac.
4. Run the iPad app on the physical iPad.
5. Test network permission prompts.
6. Test the connection on the same reachable local network.
7. Test cursor input only after the Mac permission flow is understood.

## 11. Suggested first repository setup

Local-first is fine for Phase 0. When you are ready to publish:

```bash
git add .
git commit -m "Initial TouchBridge project structure"
git branch -M main
git remote add origin https://github.com/USERNAME/TouchBridge.git
git push -u origin main
```

Replace `USERNAME` with the actual GitHub account name. Do not add a remote until the owner is ready.

## 12. Git ignore

At minimum, ignore:
- `.DS_Store`
- `DerivedData/`
- `build/`
- `xcuserdata/`
- `*.xcuserstate`
- local signing credentials and secrets

Never commit private keys, provisioning credentials, passwords or production pairing secrets.
