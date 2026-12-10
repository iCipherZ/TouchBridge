import CoreGraphics
import SwiftUI

struct ContentView: View {
    @StateObject private var server = MacServer()
    @State private var testMoveNote: String?
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            connectionTab
                .tabItem { Label("Connection", systemImage: "antenna.radiowaves.left.and.right") }
                .tag(0)

            sketchpadTab
                .tabItem { Label("Sketchpad", systemImage: "pencil.tip.crop.circle") }
                .tag(1)
        }
        .frame(minWidth: 720, minHeight: 520)
        .onAppear {
            server.refreshAccessibilityStatus()
            if case .stopped = server.state {
                server.start()
            }
            server.setActiveMode(selectedTab == 1 ? .sketchpad : .trackpad)
        }
        .onChange(of: selectedTab) { _, tab in
            server.setActiveMode(tab == 1 ? .sketchpad : .trackpad)
        }
        .onReceive(Timer.publish(every: 2, on: .main, in: .common).autoconnect()) { _ in
            server.refreshAccessibilityStatus()
        }
    }

    private var connectionTab: some View {
        VStack(alignment: .leading, spacing: 20) {
            header
            statusCard
            accessibilityCard
            controls

            if let error = server.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .textSelection(.enabled)
            }

            if let testMoveNote {
                Text(testMoveNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text("Nearby Multipeer (Bluetooth / peer Wi‑Fi). Open Sketchpad on both devices for live mirror. Protocol \(TouchBridgeProtocolVersion.current).")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(24)
    }

    private var sketchpadTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Synced sketchpad")
                        .font(.title2.weight(.semibold))
                    Text(server.drawingSyncNote)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if server.bothOnSketchpad {
                        Text("Live mirror on")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.green)
                    } else if server.peerOnSketchpad {
                        Text("iPad is on Sketchpad")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
                Spacer()
                Button("Request sync") {
                    server.requestDrawingSnapshot()
                }
                .buttonStyle(.bordered)
                .disabled(!server.isConnected)
                Button("Reveal in Finder") {
                    server.revealSavedDrawings()
                }
                .buttonStyle(.bordered)
                Button("Clear mirror") {
                    server.clearMirroredDrawing()
                }
                .buttonStyle(.bordered)
            }

            SketchpadCanvasView(drawingData: server.latestDrawingData)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(server.bothOnSketchpad ? Color.green.opacity(0.55) : Color.secondary.opacity(0.35), lineWidth: 1.5)
                )

            HStack {
                Text("Revision \(server.latestDrawingRevision)")
                Text("·")
                Text("\(server.latestStrokeCount) stroke(s)")
                if let path = server.lastSavedPath {
                    Text("·")
                    Text((path as NSString).lastPathComponent)
                        .textSelection(.enabled)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(20)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("TouchBridge Mac")
                .font(.largeTitle)
                .fontWeight(.semibold)
            Text("Trackpad + sketchpad — protocol \(TouchBridgeProtocolVersion.current)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            labeledRow("Status", value: serverStateText)
            labeledRow("Lifecycle", value: server.lifecycle.rawValue.capitalized)
            labeledRow("Transport", value: server.transportLabel)
            labeledRow("Events received", value: "\(server.receivedEventCount)")
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
    }

    private var accessibilityCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: server.accessibilityTrusted ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                    .foregroundStyle(server.accessibilityTrusted ? .green : .orange)
                Text(server.accessibilityTrusted ? "Accessibility granted" : "Accessibility not trusted yet")
                    .fontWeight(.medium)
            }
            Text(AccessibilityPermission.explanation)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                Button("Grant in System Settings") {
                    AccessibilityPermission.openSystemSettings()
                }
                .buttonStyle(.borderedProminent)

                Button("Test cursor move") {
                    let before = CGEvent(source: nil)?.location ?? .zero
                    server.testPointerNudge()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        let after = CGEvent(source: nil)?.location ?? .zero
                        let moved = hypot(after.x - before.x, after.y - before.y) > 5
                        server.refreshAccessibilityStatus()
                        testMoveNote = moved
                            ? "Cursor moved — input posting works."
                            : "Cursor did not move. Re-enable TouchBridgeMac in Accessibility, then quit & reopen this app."
                    }
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
    }

    private var controls: some View {
        HStack(spacing: 12) {
            switch server.state {
            case .stopped, .failed:
                Button("Start Advertising") {
                    server.refreshAccessibilityStatus()
                    server.start()
                }
                .buttonStyle(.borderedProminent)
            case .advertising:
                Button("Stop") {
                    server.stop()
                }
            case .connected:
                Button("Disconnect iPad") {
                    server.disconnectPeer()
                }
                .buttonStyle(.borderedProminent)
                Button("Stop") {
                    server.stop()
                }
            }
        }
    }

    private var serverStateText: String {
        switch server.state {
        case .stopped:
            return "Stopped"
        case .advertising:
            return "Waiting for nearby iPad"
        case .connected(let peer):
            return "Connected to \(peer)"
        case .failed(let message):
            return "Failed — \(message)"
        }
    }

    private func labeledRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
                .textSelection(.enabled)
        }
        .font(.body)
    }
}

#Preview {
    ContentView()
}
