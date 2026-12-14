import Foundation
import XCTest
@testable import AgentHostProtocolClient

final class NWConnectionWebSocketTransportTests: XCTestCase {
    func testNativeTransportPerformsHandshakeAndRoundTripsText() async throws {
        let server = try await LoopbackWebSocketServer.start()
        let transport = NWConnectionWebSocketTransport(
            url: await server.url(path: "/rpc?transport=nw"),
            headers: ["Authorization": "Bearer test-token"],
            connectTimeoutNanoseconds: 2_000_000_000
        )

        try await transport.send(.text("client-message"))

        let headers = try await withTimeout { try await server.handshakeHeaders() }
        XCTAssertEqual(headers["authorization"], "Bearer test-token")

        let received = try await withTimeout { try await server.nextText() }
        XCTAssertEqual(received, "client-message")

        try await server.sendText("server-message")
        let response = try await withTimeout { try await transport.recv() }
        XCTAssertEqual(stringPayload(of: response), "server-message")

        try await transport.close()
        await server.stop()
    }

    func testNativeTransportRejectsUnsupportedScheme() async throws {
        let transport = NWConnectionWebSocketTransport(
            url: URL(string: "http://example.com/rpc")!,
            connectTimeoutNanoseconds: 1
        )

        do {
            try await transport.send(.text("{}"))
            XCTFail("expected unsupported scheme error")
        } catch let error as TransportError {
            guard case .protocol(let message) = error else {
                XCTFail("expected protocol error, got \(error)")
                return
            }
            XCTAssertTrue(message.contains("Unsupported WebSocket scheme"))
        }
    }
}

private func stringPayload(of message: TransportMessage?) -> String? {
    guard let message else { return nil }
    switch message {
    case .text(let text): return text
    case .binary(let data): return String(data: data, encoding: .utf8)
    case .parsed: return nil
    }
}
