import XCTest
@testable import TouchBridgeMac

final class ProtocolStubTests: XCTestCase {
    func testProtocolVersionIsSet() {
        XCTAssertFalse(TouchBridgeProtocolVersion.current.isEmpty)
    }

    func testEnvelopeRoundTrip() throws {
        let payload = try ProtocolCodec.encodePayload(PointerClickPayload.leftClick)
        let envelope = TouchBridgeEnvelope(
            sessionID: "mac-session",
            sequence: 3,
            kind: .pointerClick,
            payload: payload
        )
        let data = try ProtocolCodec.encodeEnvelope(envelope)
        let decoded = try ProtocolCodec.decodeEnvelope(from: data)
        XCTAssertEqual(decoded.kind, .pointerClick)

        let click = try ProtocolCodec.decodePayload(PointerClickPayload.self, from: decoded.payload)
        XCTAssertEqual(click.button, .left)
        XCTAssertTrue(click.isDown)
    }

    func testMessageFramingRoundTrip() throws {
        let envelope = TouchBridgeEnvelope(sessionID: "s", sequence: 1, kind: .handshakeAck)
        let frame = try MessageFraming.encodeEnvelope(envelope)
        let parser = MessageFrameParser()
        let payloads = parser.append(frame)
        XCTAssertEqual(payloads.count, 1)
        let decoded = try ProtocolCodec.decodeEnvelope(from: payloads[0])
        XCTAssertEqual(decoded.kind, .handshakeAck)
    }

    func testDefaultPort() {
        XCTAssertEqual(TouchBridgeDefaults.port, 47382)
    }
}
