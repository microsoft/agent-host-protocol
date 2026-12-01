// AHPTransportTests — unit tests for JsonRpcMessage and TransportMessage coding.

import XCTest
@testable import AgentHostProtocol
@testable import AgentHostProtocolClient

final class AHPTransportTests: XCTestCase {

    func testJsonRpcSuccessResponseWithNullResultDecodesAndRoundTrips() throws {
        let json = #"{"jsonrpc":"2.0","id":7,"result":null}"#
        let parsed = try TransportMessage.text(json).intoParsed()

        guard case .successResponse(let id, let result) = parsed else {
            return XCTFail("Expected .successResponse, got \(parsed)")
        }
        XCTAssertEqual(id, 7)
        XCTAssertTrue(result.value is NSNull)

        let reencoded = try TransportMessage.encode(parsed)
        guard case .text(let wire) = reencoded else {
            return XCTFail("Expected .text frame")
        }
        let roundTripped = try TransportMessage.text(wire).intoParsed()
        guard case .successResponse(let id2, let result2) = roundTripped else {
            return XCTFail("Expected .successResponse after round-trip, got \(roundTripped)")
        }
        XCTAssertEqual(id2, 7)
        XCTAssertTrue(result2.value is NSNull)
    }

    func testJsonRpcSuccessResponseWithNullErrorAndPresentResultDecodesAsSuccess() throws {
        let json = #"{"jsonrpc":"2.0","id":9,"result":{"ok":true},"error":null}"#
        let parsed = try TransportMessage.text(json).intoParsed()

        guard case .successResponse(let id, let result) = parsed else {
            return XCTFail("Expected .successResponse, got \(parsed)")
        }
        XCTAssertEqual(id, 9)
        let dict = result.value as? [String: Any]
        XCTAssertEqual(dict?["ok"] as? Bool, true)
    }

    func testJsonRpcResponseMissingBothResultAndErrorThrows() {
        let missingBoth = #"{"jsonrpc":"2.0","id":11}"#
        XCTAssertThrowsError(try TransportMessage.text(missingBoth).intoParsed()) { error in
            guard case TransportError.protocol = error else {
                return XCTFail("Expected TransportError.protocol, got \(error)")
            }
        }

        let nullErrorOnly = #"{"jsonrpc":"2.0","id":12,"error":null}"#
        XCTAssertThrowsError(try TransportMessage.text(nullErrorOnly).intoParsed()) { error in
            guard case TransportError.protocol = error else {
                return XCTFail("Expected TransportError.protocol, got \(error)")
            }
        }
    }

    func testTransportMessageBinaryFrameDecodesNullResultResponse() throws {
        let data = Data(#"{"jsonrpc":"2.0","id":15,"result":null}"#.utf8)
        let parsed = try TransportMessage.binary(data).intoParsed()

        guard case .successResponse(let id, let result) = parsed else {
            return XCTFail("Expected .successResponse, got \(parsed)")
        }
        XCTAssertEqual(id, 15)
        XCTAssertTrue(result.value is NSNull)
    }
}
