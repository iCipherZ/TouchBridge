import Foundation
import MultipeerConnectivity
import UIKit

/// iPad client: browses for nearby Macs over MultipeerConnectivity and streams trackpad input.
@MainActor
final class iPadClient: NSObject, ObservableObject {
    struct DiscoveredPeer: Identifiable, Equatable {
        let id: String
        let displayName: String
        let peerID: MCPeerID
    }

    @Published private(set) var lifecycle: ConnectionLifecycleState = .disconnected
    @Published private(set) var statusText: String = "Disconnected"
    @Published private(set) var lastError: String?
    @Published private(set) var discoveredPeers: [DiscoveredPeer] = []
    @Published private(set) var transportLabel: String = "Nearby (Bluetooth / peer Wi‑Fi)"
    @Published private(set) var lastDrawingAckRevision: UInt64?
    @Published private(set) var lastSendNote: String?
    @Published private(set) var peerOnSketchpad: Bool = false
    @Published private(set) var peerWantsDrawing: Bool = false
    @Published private(set) var localMode: TouchBridgeAppMode = .trackpad
    @Published var isBrowsing: Bool = false

    private let peerID: MCPeerID
    private var session: MCSession?
    private var browser: MCNearbyServiceBrowser?
    private var sessionID = UUID().uuidString
    private var sequence: UInt64 = 0

    /// Coalesce high-rate touch samples; flush ASAP without waiting on ACKs.
    private var pendingDX: Double = 0
    private var pendingDY: Double = 0
    private var flushScheduled = false

    var isConnected: Bool {
        lifecycle == .connected
    }

    override init() {
        let name = UIDevice.current.name
        self.peerID = MCPeerID(displayName: String(name.prefix(63)))
        super.init()
    }

    /// Start browsing and auto-invite the first nearby Mac (or a chosen peer).
    func startBrowsing(autoConnect: Bool = true) {
        stopBrowsing(keepSession: true)
        lastError = nil
        discoveredPeers = []

        let session = MCSession(peer: peerID, securityIdentity: nil, encryptionPreference: .required)
        session.delegate = self
        self.session = session

        let browser = MCNearbyServiceBrowser(peer: peerID, serviceType: TouchBridgeDefaults.multipeerServiceType)
        browser.delegate = self
        self.browser = browser
        browser.startBrowsingForPeers()

        isBrowsing = true
        lifecycle = .discovering
        statusText = "Looking for Mac nearby…"
        transportLabel = "Nearby (Bluetooth / peer Wi‑Fi)"

        if autoConnect {
            // Auto-invite happens in browser foundPeer when list gains first Mac.
        }
    }

    func stopBrowsing(keepSession: Bool = false) {
        browser?.stopBrowsingForPeers()
        browser = nil
        isBrowsing = false
        if !keepSession {
            session?.disconnect()
            session = nil
        }
    }

    func connect(to peer: DiscoveredPeer) {
        guard let browser, let session else {
            startBrowsing(autoConnect: false)
            // Retry shortly after browser is up.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                self?.connect(to: peer)
            }
            return
        }
        lifecycle = .connecting
        statusText = "Connecting to \(peer.displayName)…"
        browser.invitePeer(peer.peerID, to: session, withContext: nil, timeout: 12)
    }

    func disconnect(sendNotice: Bool = true) {
        if sendNotice, lifecycle == .connected {
            sendEnvelope(nextEnvelope(kind: .disconnect), reliable: true)
        }
        stopBrowsing(keepSession: false)
        pendingDX = 0
        pendingDY = 0
        flushScheduled = false
        discoveredPeers = []
        lifecycle = .disconnected
        statusText = "Disconnected"
    }

    // MARK: - Trackpad API

    func sendPointerDelta(dx: Double, dy: Double) {
        guard isConnected else { return }
        pendingDX += dx
        pendingDY += dy
        scheduleFlush()
    }

    func sendLeftClick() {
        guard isConnected else { return }
        flushPendingDeltaNow()
        let payload = try? ProtocolCodec.encodePayload(PointerClickPayload.leftClick)
        sendEnvelope(nextEnvelope(kind: .pointerClick, payload: payload), reliable: true)
    }

    func sendTestNudge() {
        sendPointerDelta(dx: 80, dy: -40)
        flushPendingDeltaNow()
    }

    // MARK: - Drawing sync

    @discardableResult
    func sendDrawingSnapshot(revision: UInt64, drawingData: Data, strokeCount: Int) -> Bool {
        guard isConnected, let session, !session.connectedPeers.isEmpty else {
            lastSendNote = "Not connected — cannot sync drawing"
            lastError = lastSendNote
            return false
        }

        // Prefer Multipeer resource transfer — inline sendData fails above ~64KB.
        do {
            let fileName = "\(TouchBridgeDefaults.drawingResourcePrefix)r\(revision).s\(strokeCount).pkdrawing"
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
            try drawingData.write(to: url, options: .atomic)

            var started = 0
            for peer in session.connectedPeers {
                session.sendResource(at: url, withName: fileName, toPeer: peer) { [weak self] error in
                    Task { @MainActor in
                        if let error {
                            self?.lastError = "Drawing sync failed: \(error.localizedDescription)"
                            self?.lastSendNote = self?.lastError
                        } else {
                            self?.lastSendNote = "Drawing r\(revision) delivered (\(drawingData.count) bytes)"
                        }
                        try? FileManager.default.removeItem(at: url)
                    }
                }
                started += 1
            }
            lastSendNote = "Sending drawing r\(revision)…"
            return started > 0
        } catch {
            lastError = error.localizedDescription
            lastSendNote = lastError
            return false
        }
    }

    func sendDrawingClear() {
        guard isConnected else { return }
        sendEnvelope(nextEnvelope(kind: .drawingClear), reliable: true)
    }

    func setActiveMode(_ mode: TouchBridgeAppMode) {
        localMode = mode
        guard isConnected else { return }
        let payload = try? ProtocolCodec.encodePayload(ActiveModePayload(mode: mode))
        sendEnvelope(nextEnvelope(kind: .activeMode, payload: payload), reliable: true)
    }

    func clearDrawingRequest() {
        peerWantsDrawing = false
    }

    // MARK: - Send path (low-latency)

    private func scheduleFlush() {
        guard !flushScheduled else { return }
        flushScheduled = true
        // Next run-loop turn coalesces bursts without waiting for network ACK.
        DispatchQueue.main.async { [weak self] in
            self?.flushScheduled = false
            self?.flushPendingDeltaNow()
        }
    }

    private func flushPendingDeltaNow() {
        let dx = pendingDX
        let dy = pendingDY
        guard dx != 0 || dy != 0 else { return }
        pendingDX = 0
        pendingDY = 0
        let payload = try? ProtocolCodec.encodePayload(PointerDeltaPayload(dx: dx, dy: dy))
        sendEnvelope(nextEnvelope(kind: .pointerDelta, payload: payload), reliable: false)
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
            guard data.count <= TouchBridgeDefaults.maxInlineMessageBytes else {
                lastError = "Message too large for Multipeer sendData (\(data.count) bytes)"
                lastSendNote = lastError
                return
            }
            try session.send(
                data,
                toPeers: session.connectedPeers,
                with: reliable ? .reliable : .unreliable
            )
        } catch {
            lastError = error.localizedDescription
            lastSendNote = lastError
        }
    }

    private func sendHandshake() {
        sessionID = UUID().uuidString
        sequence = 0
        let payload = try? ProtocolCodec.encodePayload(
            HandshakePayload(role: "ipad", deviceName: UIDevice.current.name)
        )
        sendEnvelope(nextEnvelope(kind: .handshake, payload: payload), reliable: true)
    }

    private func handleEnvelopeData(_ data: Data) {
        do {
            let envelope = try ProtocolCodec.decodeEnvelope(from: data)
            guard TouchBridgeProtocolVersion.isCompatible(envelope.version) else {
                lastError = "Unsupported Mac protocol \(envelope.version)"
                return
            }
            switch envelope.kind {
            case .handshakeAck:
                if let payload = try? ProtocolCodec.decodePayload(HandshakePayload.self, from: envelope.payload) {
                    statusText = "Connected to \(payload.deviceName)"
                } else {
                    statusText = "Connected"
                }
                lifecycle = .connected
                // Re-announce current UI mode after handshake.
                setActiveMode(localMode)
            case .drawingAck:
                if let ack = try? ProtocolCodec.decodePayload(DrawingAckPayload.self, from: envelope.payload) {
                    lastDrawingAckRevision = ack.revision
                    if ack.saved {
                        statusText = "Connected · drawing saved on Mac (r\(ack.revision))"
                    }
                }
            case .activeMode:
                if let mode = try? ProtocolCodec.decodePayload(ActiveModePayload.self, from: envelope.payload) {
                    peerOnSketchpad = mode.mode == .sketchpad
                }
            case .drawingRequest:
                peerWantsDrawing = true
            case .disconnect:
                peerOnSketchpad = false
                peerWantsDrawing = false
                disconnect(sendNotice: false)
            default:
                break
            }
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func upsertPeer(_ peerID: MCPeerID) {
        let id = peerID.displayName
        if !discoveredPeers.contains(where: { $0.id == id }) {
            discoveredPeers.append(DiscoveredPeer(id: id, displayName: peerID.displayName, peerID: peerID))
        }
    }

    private func removePeer(_ peerID: MCPeerID) {
        discoveredPeers.removeAll { $0.peerID == peerID }
    }
}

// MARK: - Browser

extension iPadClient: MCNearbyServiceBrowserDelegate {
    nonisolated func browser(
        _ browser: MCNearbyServiceBrowser,
        foundPeer peerID: MCPeerID,
        withDiscoveryInfo info: [String: String]?
    ) {
        Task { @MainActor in
            // Prefer peers that advertise role=mac when info is present.
            if let role = info?["role"], role != "mac" { return }
            let wasEmpty = self.discoveredPeers.isEmpty
            self.upsertPeer(peerID)
            self.statusText = "Found \(self.discoveredPeers.count) Mac(s) nearby"
            // Auto-connect to the first discovered Mac for a seamless flow.
            if wasEmpty, let first = self.discoveredPeers.first, self.lifecycle == .discovering {
                self.connect(to: first)
            }
        }
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        Task { @MainActor in
            self.removePeer(peerID)
            if self.discoveredPeers.isEmpty, self.lifecycle == .discovering {
                self.statusText = "Looking for Mac nearby…"
            }
        }
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
        Task { @MainActor in
            self.lastError = error.localizedDescription
            self.lifecycle = .failed
            self.statusText = "Browse failed"
            self.isBrowsing = false
        }
    }
}

// MARK: - Session

extension iPadClient: MCSessionDelegate {
    nonisolated func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        Task { @MainActor in
            switch state {
            case .connected:
                self.lifecycle = .connected
                self.statusText = "Connected to \(peerID.displayName)"
                self.browser?.stopBrowsingForPeers()
                self.isBrowsing = false
                self.sendHandshake()
            case .connecting:
                self.lifecycle = .connecting
                self.statusText = "Connecting to \(peerID.displayName)…"
            case .notConnected:
                if session.connectedPeers.isEmpty {
                    self.peerOnSketchpad = false
                    self.peerWantsDrawing = false
                    self.lifecycle = .disconnected
                    self.statusText = "Disconnected"
                    // Resume browsing so reconnect is seamless.
                    if self.browser == nil {
                        self.startBrowsing(autoConnect: true)
                    } else {
                        self.browser?.startBrowsingForPeers()
                        self.isBrowsing = true
                        self.lifecycle = .discovering
                        self.statusText = "Looking for Mac nearby…"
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
    ) {}

    nonisolated func session(
        _ session: MCSession,
        didFinishReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        at localURL: URL?,
        withError error: Error?
    ) {}
}
