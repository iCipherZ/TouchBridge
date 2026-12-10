import Foundation

/// Length-prefixed JSON framing for TCP streams.
/// Frame layout: 4-byte big-endian UInt32 payload length + UTF-8 JSON bytes.
enum MessageFraming {
    static let headerSize = 4
    /// Cap individual messages to keep a runaway peer from exhausting memory.
    static let maxMessageSize = 64 * 1024

    static func encodeFrame(payload: Data) throws -> Data {
        guard payload.count <= maxMessageSize else {
            throw ProtocolError.messageTooLarge(payload.count)
        }
        var length = UInt32(payload.count).bigEndian
        var frame = Data(bytes: &length, count: headerSize)
        frame.append(payload)
        return frame
    }

    static func encodeEnvelope(_ envelope: TouchBridgeEnvelope) throws -> Data {
        try encodeFrame(payload: ProtocolCodec.encodeEnvelope(envelope))
    }
}

/// Incremental parser for length-prefixed frames arriving over a stream.
final class MessageFrameParser: @unchecked Sendable {
    private var buffer = Data()
    private let lock = NSLock()

    func append(_ data: Data) -> [Data] {
        lock.lock()
        defer { lock.unlock() }

        buffer.append(data)
        var frames: [Data] = []

        while true {
            guard buffer.count >= MessageFraming.headerSize else { break }

            let length: UInt32 = buffer.withUnsafeBytes { raw in
                raw.load(as: UInt32.self).bigEndian
            }

            guard length <= MessageFraming.maxMessageSize else {
                buffer.removeAll(keepingCapacity: false)
                break
            }

            let total = MessageFraming.headerSize + Int(length)
            guard buffer.count >= total else { break }

            let payload = buffer.subdata(in: MessageFraming.headerSize..<total)
            buffer.removeSubrange(0..<total)
            frames.append(payload)
        }

        return frames
    }

    func reset() {
        lock.lock()
        defer { lock.unlock() }
        buffer.removeAll(keepingCapacity: false)
    }
}
