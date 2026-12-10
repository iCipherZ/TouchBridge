import Foundation
import MultipeerConnectivity
import PencilKit

/// Mac companion: advertises over MultipeerConnectivity (Bluetooth + peer Wi‑Fi) and applies trackpad input.
@MainActor
final class MacServer: NSObject, ObservableObject {
    enum ServerState: Equatable {
        case stopped
        case advertising
        case connected(peer: String)
        case failed(String)
    }

    @Published private(set) var state: ServerState = .stopped
    @Published private(set) var lifecycle: ConnectionLifecycleState = .disconnected
    @Published private(set) var lastError: String?
    @Published private(set) var accessibilityTrusted: Bool = AccessibilityPermission.isTrusted
    @Published private(set) var receivedEventCount: UInt64 = 0
    @Published private(set) var transportLabel: String = "Nearby (Bluetooth / peer Wi‑Fi)"
    @Published private(set) var latestDrawingData: Data?
    @Published private(set) var latestDrawingRevision: UInt64 = 0
    @Published private(set) var latestStrokeCount: Int = 0
    @Published private(set) var lastSavedPath: String?
    @Published private(set) var drawingSyncNote: String = "No drawing yet"
    @Published private(set) var peerOnSketchpad: Bool = false
    @Published private(set) var localMode: TouchBridgeAppMode = .trackpad

    private let pointer: PointerEventPosting
    private let peerID: MCPeerID
    private var session: MCSession?
    private var advertiser: MCNearbyServiceAdvertiser?
    private var sessionID = UUID().uuidString
    private var sequence: UInt64 = 0
    private var connectedPeerName: String?
    private var saveTask: Task<Void, Never>?

    var bothOnSketchpad: Bool {
        localMode == .sketchpad && peerOnSketchpad && isConnected
    }

    var isConnected: Bool {
        if case .connected = state { return true }
        return lifecycle == .connected
    }

    init(pointer: PointerEventPosting = CGPointerEventAdapter()) {
        let name = Host.current().localizedName ?? "Mac"
        self.peerID = MCPeerID(displayName: String(name.prefix(63)))
        self.pointer = pointer
        super.init()
    }

    func refreshAccessibilityStatus() {
        accessibilityTrusted = AccessibilityPermission.isTrusted
    }

    func requestAccessibility() {
        AccessibilityPermission.openSystemSettings()
        refreshAccessibilityStatus()
    }

    func testPointerNudge() {
        pointer.moveBy(dx: 120, dy: -80)
        pointer.moveBy(dx: -60, dy: 40)
        refreshAccessibilityStatus()
    }

    func start() {
        guard advertiser == nil else { return }
        lastError = nil
        sessionID = UUID().uuidString
        sequence = 0

        let session = MCSession(peer: peerID, securityIdentity: nil, encryptionPreference: .required)
        session.delegate = self
        self.session = session

        let advertiser = MCNearbyServiceAdvertiser(
            peer: peerID,
            discoveryInfo: [
                "role": "mac",
                "proto": TouchBridgeProtocolVersion.current
            ],
            serviceType: TouchBridgeDefaults.multipeerServiceType
        )
        advertiser.delegate = self
        self.advertiser = advertiser
        advertiser.startAdvertisingPeer()

        lifecycle = .discovering
        state = .advertising
        transportLabel = "Nearby (Bluetooth / peer Wi‑Fi)"
    }

    func stop() {
        advertiser?.stopAdvertisingPeer()
        advertiser = nil
        session?.disconnect()
        session = nil
        connectedPeerName = nil
        lifecycle = .disconnected
        state = .stopped
    }

    func disconnectPeer() {
        sendEnvelope(nextEnvelope(kind: .disconnect), reliable: true)
        session?.connectedPeers.forEach { peer in
            session?.cancelConnectPeer(peer)
        }
        // Keep advertising for the next iPad.
        connectedPeerName = nil
        lifecycle = .discovering
        state = .advertising
        if session == nil {
            start()
        }
    }

    // MARK: - Protocol

    private func handleEnvelopeData(_ data: Data) {
        do {
            let envelope = try ProtocolCodec.decodeEnvelope(from: data)
            guard TouchBridgeProtocolVersion.isCompatible(envelope.version) else {
                throw ProtocolError.unsupportedVersion(envelope.version)
            }
            if envelope.version != TouchBridgeProtocolVersion.current {
                // Keep working with older iPad builds; nudge once in the UI.
                if lastError?.contains("protocol") != true {
                    lastError = "iPad app is outdated (v\(envelope.version)). Trackpad works; reinstall iPad app for sketch sync."
                }
            }
            receivedEventCount &+= 1
            dispatch(envelope)
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func dispatch(_ envelope: TouchBridgeEnvelope) {
        switch envelope.kind {
        case .handshake:
            if let payload = try? ProtocolCodec.decodePayload(HandshakePayload.self, from: envelope.payload) {
                connectedPeerName = payload.deviceName
                state = .connected(peer: payload.deviceName)
            }
            lifecycle = .connected
            sendHandshakeAck()

        case .pointerDelta:
            if let payload = try? ProtocolCodec.decodePayload(PointerDeltaPayload.self, from: envelope.payload) {
                pointer.moveBy(dx: payload.dx, dy: payload.dy)
            }

        case .pointerClick:
            if let payload = try? ProtocolCodec.decodePayload(PointerClickPayload.self, from: envelope.payload) {
                if payload.isDown {
                    pointer.click(button: payload.button)
                } else {
                    pointer.setButton(payload.button, isDown: false)
                }
            }

        case .scroll:
            break

        case .drawingSnapshot:
            if let payload = try? ProtocolCodec.decodePayload(DrawingSnapshotPayload.self, from: envelope.payload) {
                applyDrawingSnapshot(payload)
            }

        case .drawingClear:
            latestDrawingData = nil
            latestDrawingRevision = 0
            latestStrokeCount = 0
            drawingSyncNote = "Canvas cleared"
            sendDrawingAck(revision: 0, saved: false)

        case .activeMode:
            if let mode = try? ProtocolCodec.decodePayload(ActiveModePayload.self, from: envelope.payload) {
                peerOnSketchpad = mode.mode == .sketchpad
                if bothOnSketchpad {
                    drawingSyncNote = "Both on Sketchpad — live sync"
                    requestDrawingSnapshot()
                } else if peerOnSketchpad, localMode != .sketchpad {
                    drawingSyncNote = "iPad is sketching — open Sketchpad tab to mirror"
                }
            }

        case .drawingRequest:
            // Mac is the receiver; ignore requests from iPad.
            break

        case .disconnect:
            connectedPeerName = nil
            peerOnSketchpad = false
            lifecycle = .discovering
            state = .advertising

        case .heartbeat, .handshakeAck, .drawingAck:
            break
        }
    }

    func setActiveMode(_ mode: TouchBridgeAppMode) {
        localMode = mode
        guard isConnected else {
            if mode == .sketchpad {
                drawingSyncNote = peerOnSketchpad
                    ? "iPad is sketching — waiting for data"
                    : "Open Sketchpad on iPad to sync"
            }
            return
        }
        let payload = try? ProtocolCodec.encodePayload(ActiveModePayload(mode: mode))
        sendEnvelope(nextEnvelope(kind: .activeMode, payload: payload), reliable: true)
        if mode == .sketchpad {
            if peerOnSketchpad {
                drawingSyncNote = "Both on Sketchpad — live sync"
            } else {
                drawingSyncNote = "Waiting for iPad Sketchpad…"
            }
            requestDrawingSnapshot()
        }
    }

    func requestDrawingSnapshot() {
        guard isConnected else { return }
        sendEnvelope(nextEnvelope(kind: .drawingRequest), reliable: true)
    }

    private func applyDrawingSnapshot(_ payload: DrawingSnapshotPayload) {
        guard payload.revision >= latestDrawingRevision else { return }
        latestDrawingData = payload.drawingData
        latestDrawingRevision = payload.revision
        latestStrokeCount = payload.strokeCount
        drawingSyncNote = "Received r\(payload.revision) · \(payload.strokeCount) stroke(s)"
        scheduleSave(revision: payload.revision, data: payload.drawingData)
    }

    private func scheduleSave(revision: UInt64, data: Data) {
        saveTask?.cancel()
        saveTask = Task {
            try? await Task.sleep(nanoseconds: 600_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                do {
                    let drawing = try PKDrawing(data: data)
                    let url = try DrawingStore.save(drawing: drawing, revision: revision)
                    self.lastSavedPath = url.path
                    self.drawingSyncNote = "Saved r\(revision) · \(url.lastPathComponent)"
                    self.sendDrawingAck(revision: revision, saved: true)
                } catch {
                    self.lastError = error.localizedDescription
                    self.drawingSyncNote = "Save failed: \(error.localizedDescription)"
                    self.sendDrawingAck(revision: revision, saved: false)
                }
            }
        }
    }

    private func sendDrawingAck(revision: UInt64, saved: Bool) {
        let payload = try? ProtocolCodec.encodePayload(DrawingAckPayload(revision: revision, saved: saved))
        sendEnvelope(nextEnvelope(kind: .drawingAck, payload: payload), reliable: true)
    }

    func revealSavedDrawings() {
        DrawingStore.revealInFinder()
    }

    func clearMirroredDrawing() {
        latestDrawingData = nil
        latestDrawingRevision = 0
        latestStrokeCount = 0
        drawingSyncNote = "Canvas cleared"
    }

    private func nextEnvelope(kind: TouchBridgeMessageKind, payload: Data? = nil) -> TouchBridgeEnvelope {
        sequence &+= 1
        return TouchBridgeEnvelope(
            sessionID: sessionID,
            sequence: sequence,
            kind: kind,
            payload: payload
        )
    }

    private func sendEnvelope(_ envelope: TouchBridgeEnvelope, reliable: Bool) {
        guard let session, !session.connectedPeers.isEmpty else { return }
        do {
            let data = try ProtocolCodec.encodeEnvelope(envelope)
            try session.send(
                data,
                toPeers: session.connectedPeers,
                with: reliable ? .reliable : .unreliable
            )
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func sendHandshakeAck() {
        let payload = try? ProtocolCodec.encodePayload(
            HandshakePayload(role: "mac", deviceName: Host.current().localizedName ?? "Mac")
        )
        sendEnvelope(nextEnvelope(kind: .handshakeAck, payload: payload), reliable: true)
    }
}

// MARK: - MCNearbyServiceAdvertiserDelegate

extension MacServer: MCNearbyServiceAdvertiserDelegate {
    nonisolated func advertiser(
        _ advertiser: MCNearbyServiceAdvertiser,
        didReceiveInvitationFromPeer peerID: MCPeerID,
        withContext context: Data?,
        invitationHandler: @escaping (Bool, MCSession?) -> Void
    ) {
        Task { @MainActor in
            // Accept the first iPad; single-peer Phase 1 behaviour.
            invitationHandler(true, self.session)
            self.lifecycle = .connecting
        }
    }

    nonisolated func advertiser(
        _ advertiser: MCNearbyServiceAdvertiser,
        didNotStartAdvertisingPeer error: Error
    ) {
        Task { @MainActor in
            self.lastError = error.localizedDescription
            self.lifecycle = .failed
            self.state = .failed(error.localizedDescription)
        }
    }
}

// MARK: - MCSessionDelegate

extension MacServer: MCSessionDelegate {
    nonisolated func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        Task { @MainActor in
            switch state {
            case .connected:
                self.lifecycle = .connected
                self.state = .connected(peer: peerID.displayName)
                self.connectedPeerName = peerID.displayName
                self.drawingSyncNote = "iPad linked — waiting for sketch data"
                self.sendHandshakeAck()
                self.setActiveMode(self.localMode)
            case .connecting:
                self.lifecycle = .connecting
            case .notConnected:
                if self.session?.connectedPeers.isEmpty ?? true {
                    self.connectedPeerName = nil
                    self.peerOnSketchpad = false
                    if self.advertiser != nil {
                        self.lifecycle = .discovering
                        self.state = .advertising
                        self.drawingSyncNote = "Waiting for iPad…"
                    } else {
                        self.lifecycle = .disconnected
                        self.state = .stopped
                    }
                }
            @unknown default:
                break
            }
        }
    }

    nonisolated func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        Task { @MainActor in
            self.handleEnvelopeData(data)
        }
    }

    nonisolated func session(
        _ session: MCSession,
        didReceive stream: InputStream,
        withName streamName: String,
        fromPeer peerID: MCPeerID
    ) {}

    nonisolated func session(
        _ session: MCSession,
        didStartReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        with progress: Progress
    ) {
        Task { @MainActor in
            if resourceName.hasPrefix(TouchBridgeDefaults.drawingResourcePrefix) {
                self.drawingSyncNote = "Receiving drawing…"
            }
        }
    }

    nonisolated func session(
        _ session: MCSession,
        didFinishReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        at localURL: URL?,
        withError error: Error?
    ) {
        Task { @MainActor in
            if let error {
                self.lastError = error.localizedDescription
                self.drawingSyncNote = "Receive failed: \(error.localizedDescription)"
                return
            }
            guard resourceName.hasPrefix(TouchBridgeDefaults.drawingResourcePrefix),
                  let localURL,
                  let data = try? Data(contentsOf: localURL) else { return }

            let parts = resourceName
                .replacingOccurrences(of: TouchBridgeDefaults.drawingResourcePrefix, with: "")
                .replacingOccurrences(of: ".pkdrawing", with: "")
                .split(separator: ".")
            var revision: UInt64 = self.latestDrawingRevision &+ 1
            var strokes = 0
            for part in parts {
                if part.hasPrefix("r"), let value = UInt64(part.dropFirst()) {
                    revision = value
                } else if part.hasPrefix("s"), let value = Int(part.dropFirst()) {
                    strokes = value
                }
            }

            self.receivedEventCount &+= 1
            self.applyDrawingSnapshot(
                DrawingSnapshotPayload(revision: revision, drawingData: data, strokeCount: strokes)
            )
            try? FileManager.default.removeItem(at: localURL)
        }
    }
}
