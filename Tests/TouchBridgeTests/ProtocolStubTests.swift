import XCTest
@testable import TouchBridge

final class ProtocolStubTests: XCTestCase {
    func testProtocolVersionIsSet() {
        XCTAssertFalse(TouchBridgeProtocolVersion.current.isEmpty)
    }

    func testEnvelopeRoundTrip() throws {
        let payload = try ProtocolCodec.encodePayload(PointerDeltaPayload(dx: 3, dy: -2))
        let envelope = TouchBridgeEnvelope(
            sessionID: "test-session",
            sequence: 7,
            kind: .pointerDelta,
            payload: payload
        )
        let data = try ProtocolCodec.encodeEnvelope(envelope)
        let decoded = try ProtocolCodec.decodeEnvelope(from: data)
        XCTAssertEqual(decoded.kind, .pointerDelta)
        XCTAssertEqual(decoded.version, TouchBridgeProtocolVersion.current)
        XCTAssertEqual(decoded.sessionID, "test-session")
        XCTAssertEqual(decoded.sequence, 7)

        let delta = try ProtocolCodec.decodePayload(PointerDeltaPayload.self, from: decoded.payload)
        XCTAssertEqual(delta.dx, 3)
        XCTAssertEqual(delta.dy, -2)
    }

    func testMessageFramingRoundTrip() throws {
        let envelope = TouchBridgeEnvelope(sessionID: "s", sequence: 1, kind: .heartbeat)
        let frame = try MessageFraming.encodeEnvelope(envelope)
        XCTAssertGreaterThan(frame.count, MessageFraming.headerSize)

        let parser = MessageFrameParser()
        let payloads = parser.append(frame)
        XCTAssertEqual(payloads.count, 1)

        let decoded = try ProtocolCodec.decodeEnvelope(from: payloads[0])
        XCTAssertEqual(decoded.kind, .heartbeat)
    }

    func testFrameParserHandlesSplitChunks() throws {
        let envelope = TouchBridgeEnvelope(sessionID: "s", sequence: 2, kind: .disconnect)
        let frame = try MessageFraming.encodeEnvelope(envelope)
        let mid = frame.count / 2
        let parser = MessageFrameParser()

        XCTAssertTrue(parser.append(frame.subdata(in: 0..<mid)).isEmpty)
        let payloads = parser.append(frame.subdata(in: mid..<frame.count))
        XCTAssertEqual(payloads.count, 1)
        let decoded = try ProtocolCodec.decodeEnvelope(from: payloads[0])
        XCTAssertEqual(decoded.kind, .disconnect)
    }
}
