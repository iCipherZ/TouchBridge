import Foundation

/// Shared transport constants and message protocol for Phase 1+.

enum TouchBridgeProtocolVersion {
    static let current = "0.3.0"

    /// Older builds may still advertise 0.1.0 / 0.2.0; accept compatible 0.x messages.
    static let compatible: Set<String> = ["0.1.0", "0.2.0", "0.3.0"]

    static func isCompatible(_ version: String) -> Bool {
        if compatible.contains(version) { return true }
        // Forward-compatible within the 0.x line.
        return version.split(separator: ".").first == "0"
    }
}

enum TouchBridgeDefaults {
    /// Legacy TCP port (advanced Wi‑Fi IP fallback).
    static let port: UInt16 = 47382

    /// MultipeerConnectivity service type (1–15 characters). Uses Bluetooth + peer-to-peer Wi‑Fi.
    static let multipeerServiceType = "touchbridge"

    /// Bonjour service key for Info.plist `NSBonjourServices`.
    static let bonjourService = "_touchbridge._tcp"

    /// Multipeer `sendData` practical limit; larger drawings use `sendResource`.
    static let maxInlineMessageBytes = 48_000

    /// Resource name prefix for PKDrawing file transfers.
    static let drawingResourcePrefix = "touchbridge.drawing."
}

enum ConnectionLifecycleState: String, Codable, Sendable, CaseIterable {
    case disconnected
    case discovering
    case pairing
    case connecting
    case connected
    case reconnecting
    case failed
}

enum TouchBridgeMessageKind: String, Codable, Sendable {
    case handshake
    case handshakeAck
    case pointerDelta
    case pointerClick
    case scroll
    case disconnect
    case heartbeat
    case drawingSnapshot
    case drawingClear
    case drawingAck
    /// Peer switched UI mode (trackpad vs sketchpad).
    case activeMode
    /// Mac asks iPad to push the current drawing snapshot.
    case drawingRequest
}

enum TouchBridgeAppMode: String, Codable, Sendable, CaseIterable {
    case trackpad
    case sketchpad
}

struct ActiveModePayload: Codable, Sendable, Equatable {
    var mode: TouchBridgeAppMode

    init(mode: TouchBridgeAppMode) {
        self.mode = mode
    }
}

struct TouchBridgeEnvelope: Codable, Sendable, Equatable {
    var version: String
    var sessionID: String
    var sequence: UInt64
    var timestamp: TimeInterval
    var kind: TouchBridgeMessageKind
    var payload: Data?

    init(
        version: String = TouchBridgeProtocolVersion.current,
        sessionID: String,
        sequence: UInt64,
        timestamp: TimeInterval = Date().timeIntervalSince1970,
        kind: TouchBridgeMessageKind,
        payload: Data? = nil
    ) {
        self.version = version
        self.sessionID = sessionID
        self.sequence = sequence
        self.timestamp = timestamp
        self.kind = kind
        self.payload = payload
    }
}

struct HandshakePayload: Codable, Sendable, Equatable {
    var role: String
    var deviceName: String

    init(role: String, deviceName: String) {
        self.role = role
        self.deviceName = deviceName
    }
}

struct PointerDeltaPayload: Codable, Sendable, Equatable {
    var dx: Double
    var dy: Double

    init(dx: Double, dy: Double) {
        self.dx = dx
        self.dy = dy
    }
}

struct PointerClickPayload: Codable, Sendable, Equatable {
    enum Button: String, Codable, Sendable {
        case left
        case right
    }

    var button: Button
    var isDown: Bool

    init(button: Button = .left, isDown: Bool) {
        self.button = button
        self.isDown = isDown
    }

    /// Convenience for a discrete tap (down + up handled as a click pulse).
    static var leftClick: PointerClickPayload {
        PointerClickPayload(button: .left, isDown: true)
    }
}

struct ScrollPayload: Codable, Sendable, Equatable {
    var dx: Double
    var dy: Double

    init(dx: Double, dy: Double) {
        self.dx = dx
        self.dy = dy
    }
}

/// Serialized `PKDrawing.dataRepresentation()` plus a monotonic revision for sync ordering.
struct DrawingSnapshotPayload: Codable, Sendable, Equatable {
    var revision: UInt64
    var drawingData: Data
    var strokeCount: Int

    init(revision: UInt64, drawingData: Data, strokeCount: Int) {
        self.revision = revision
        self.drawingData = drawingData
        self.strokeCount = strokeCount
    }
}

struct DrawingAckPayload: Codable, Sendable, Equatable {
    var revision: UInt64
    var saved: Bool

    init(revision: UInt64, saved: Bool) {
        self.revision = revision
        self.saved = saved
    }
}

protocol TouchBridgeSession: AnyObject {
    var isConnected: Bool { get }
    func send(_ envelope: TouchBridgeEnvelope) async throws
    func disconnect() async
}

enum ProtocolCodec {
    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        return encoder
    }()

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return decoder
    }()

    static func encodePayload<T: Encodable>(_ value: T) throws -> Data {
        try encoder.encode(value)
    }

    static func decodePayload<T: Decodable>(_ type: T.Type, from data: Data?) throws -> T {
        guard let data else {
            throw ProtocolError.missingPayload
        }
        return try decoder.decode(type, from: data)
    }

    static func encodeEnvelope(_ envelope: TouchBridgeEnvelope) throws -> Data {
        try encoder.encode(envelope)
    }

    static func decodeEnvelope(from data: Data) throws -> TouchBridgeEnvelope {
        try decoder.decode(TouchBridgeEnvelope.self, from: data)
    }
}

enum ProtocolError: Error, LocalizedError {
    case missingPayload
    case unsupportedVersion(String)
    case messageTooLarge(Int)
    case malformedFrame

    var errorDescription: String? {
        switch self {
        case .missingPayload:
            return "Message payload was missing."
        case .unsupportedVersion(let version):
            return "Unsupported protocol version: \(version)."
        case .messageTooLarge(let size):
            return "Message exceeds size limit (\(size) bytes)."
        case .malformedFrame:
            return "Malformed length-prefixed frame."
        }
    }
}
