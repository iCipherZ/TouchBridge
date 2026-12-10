import SwiftUI

struct ContentView: View {
    @StateObject private var client = iPadClient()
    @State private var selectedTab = 0
    @State private var isTrackpadFullscreen = false
    @State private var isSketchFullscreen = false

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                trackpadRoot
            }
            .tabItem { Label("Trackpad", systemImage: "hand.draw") }
            .tag(0)

            NavigationStack {
                sketchRoot
            }
            .tabItem { Label("Sketchpad", systemImage: "pencil.tip.crop.circle") }
            .tag(1)
        }
        .onChange(of: selectedTab) { _, tab in
            client.setActiveMode(tab == 1 ? .sketchpad : .trackpad)
        }
        .task {
            client.setActiveMode(selectedTab == 1 ? .sketchpad : .trackpad)
            if !client.isConnected, !client.isBrowsing {
                client.startBrowsing(autoConnect: true)
            }
        }
        // True edge-to-edge overlays that escape TabView / Navigation chrome.
        .fullScreenCover(isPresented: $isTrackpadFullscreen) {
            TrackpadFullscreenView(client: client) {
                isTrackpadFullscreen = false
            }
        }
        .fullScreenCover(isPresented: $isSketchFullscreen) {
            SketchpadScreen(
                client: client,
                isActive: true,
                isFullscreen: true,
                onExitFullscreen: {
                    isSketchFullscreen = false
                }
            )
        }
    }

    // MARK: - Trackpad

    private var trackpadRoot: some View {
        connectionAndTrackpad
            .padding()
            .navigationTitle("TouchBridge")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isTrackpadFullscreen = true
                    } label: {
                        Label("Fullscreen", systemImage: "arrow.up.left.and.arrow.down.right")
                    }
                }
            }
    }

    // MARK: - Sketchpad

    private var sketchRoot: some View {
        VStack(spacing: 12) {
            connectionBanner
            SketchpadScreen(
                client: client,
                isActive: selectedTab == 1 && !isSketchFullscreen,
                isFullscreen: false,
                onEnterFullscreen: {
                    isSketchFullscreen = true
                }
            )
        }
        .padding()
        .navigationTitle("Sketchpad")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isSketchFullscreen = true
                } label: {
                    Label("Fullscreen", systemImage: "arrow.up.left.and.arrow.down.right")
                }
            }
        }
    }

    private var connectionBanner: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(statusColor)
                .frame(width: 8, height: 8)
            Text(client.statusText)
                .font(.subheadline)
            Spacer()
            if !client.isConnected {
                Button("Find Mac") {
                    client.startBrowsing(autoConnect: true)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))
    }

    private var connectionAndTrackpad: some View {
        VStack(spacing: 16) {
            connectionPanel
            trackpadPanel
        }
    }

    private var connectionPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Nearby Mac")
                .font(.headline)

            HStack(spacing: 12) {
                statusBadge
                Spacer()
                if client.isConnected {
                    Button("Test nudge") {
                        client.sendTestNudge()
                    }
                    .buttonStyle(.bordered)
                    Button("Disconnect") {
                        client.disconnect()
                    }
                    .buttonStyle(.bordered)
                } else if client.isBrowsing || client.lifecycle == .connecting {
                    Button("Stop") {
                        client.disconnect()
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button("Find Mac") {
                        client.startBrowsing(autoConnect: true)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }

            if !client.discoveredPeers.isEmpty, !client.isConnected {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Tap a Mac to connect")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ForEach(client.discoveredPeers) { peer in
                        Button {
                            client.connect(to: peer)
                        } label: {
                            HStack {
                                Image(systemName: "desktopcomputer")
                                Text(peer.displayName)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if let error = client.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            Text("\(client.transportLabel) · protocol \(TouchBridgeProtocolVersion.current)")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
    }

    private var trackpadPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Trackpad")
                    .font(.headline)
                Spacer()
                Button {
                    isTrackpadFullscreen = true
                } label: {
                    Label("Fullscreen", systemImage: "arrow.up.left.and.arrow.down.right")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            Text(client.isConnected
                 ? "Move one finger to control the Mac pointer. Tap to click."
                 : "Find a nearby Mac to enable the trackpad.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            TrackpadSurfaceView(
                isEnabled: client.isConnected,
                onDelta: { dx, dy in
                    client.sendPointerDelta(dx: Double(dx), dy: Double(dy))
                },
                onTap: {
                    client.sendLeftClick()
                }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .allowsHitTesting(client.isConnected)
            .overlay {
                if !client.isConnected {
                    Text("Not connected")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                        .allowsHitTesting(false)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var statusBadge: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(statusColor)
                .frame(width: 10, height: 10)
            Text(client.statusText)
                .font(.subheadline)
                .fontWeight(.medium)
        }
    }

    private var statusColor: Color {
        switch client.lifecycle {
        case .connected:
            return .green
        case .connecting, .discovering, .reconnecting:
            return .orange
        case .failed:
            return .red
        default:
            return .secondary
        }
    }
}

/// Edge-to-edge trackpad — only a small exit control overlays the surface.
private struct TrackpadFullscreenView: View {
    @ObservedObject var client: iPadClient
    var onExit: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            TrackpadSurfaceView(
                isEnabled: client.isConnected,
                cornerRadius: 0,
                showsBorder: false,
                onDelta: { dx, dy in
                    client.sendPointerDelta(dx: Double(dx), dy: Double(dy))
                },
                onTap: {
                    client.sendLeftClick()
                }
            )
            .ignoresSafeArea()
            .allowsHitTesting(client.isConnected)

            if !client.isConnected {
                Text("Not connected")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                    .allowsHitTesting(false)
            }

            Button(action: onExit) {
                Image(systemName: "xmark")
                    .font(.body.weight(.bold))
                    .foregroundStyle(.primary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .background(.ultraThinMaterial, in: Circle())
            .padding(.top, 12)
            .padding(.trailing, 12)
            .accessibilityLabel("Exit fullscreen")
        }
        .background(Color(uiColor: .systemBackground))
        .ignoresSafeArea()
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
    }
}

#Preview {
    ContentView()
}
