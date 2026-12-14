import Foundation
import XCTest
@testable import AgentHostProtocolClient

final class URLSessionWebSocketTransportTests: XCTestCase {
    func testRejectsUnsupportedSchemeWithoutCrashing() async throws {
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }

        let transport = URLSessionWebSocketTransport(
            url: URL(string: "http://example.com/rpc")!,
            session: session
        )

        do {
            try await transport.send(.text("{}"))
            XCTFail("expected unsupported scheme error")
        } catch let error as TransportError {
            guard case .protocol(let message) = error else {
                XCTFail("expected TransportError.protocol, got \(error)")
                return
            }
            XCTAssertTrue(message.contains("Unsupported WebSocket scheme"))
        }

        do {
            _ = try await transport.recv()
            XCTFail("expected unsupported scheme error on recv")
        } catch let error as TransportError {
            guard case .protocol(let message) = error else {
                XCTFail("expected TransportError.protocol, got \(error)")
                return
            }
            XCTAssertTrue(message.contains("Unsupported WebSocket scheme"))
        }
    }

    func testRoundTripsTextBinaryAndParsedFramesWithCustomHeaders() async throws {
        let server = try await LoopbackWebSocketServer.start()
        let session = URLSession(configuration: .ephemeral)
        defer {
            session.invalidateAndCancel()
            Task { await server.stop() }
        }

        let transport = URLSessionWebSocketTransport(
            url: await server.url(path: "/rpc"),
            headers: ["Authorization": "Bearer urlsession-token"],
            session: session
        )

        try await transport.send(.text("hello-text"))
        let headers = try await withTimeout { try await server.handshakeHeaders() }
        XCTAssertEqual(headers["authorization"], "Bearer urlsession-token")

        let textFrame = try await withTimeout { try await server.nextFrame() }
        XCTAssertEqual(textFrame.opcode, 0x1)
        XCTAssertEqual(String(data: textFrame.payload, encoding: .utf8), "hello-text")

        let binaryPayload = Data([0x01, 0x02, 0x03, 0x04])
        try await transport.send(.binary(binaryPayload))
        let binaryFrame = try await withTimeout { try await server.nextFrame() }
        XCTAssertEqual(binaryFrame.opcode, 0x2)
        XCTAssertEqual(binaryFrame.payload, binaryPayload)

        try await transport.send(.parsed(.notification(method: "ping", params: nil)))
        let parsedFrame = try await withTimeout { try await server.nextFrame() }
        XCTAssertEqual(parsedFrame.opcode, 0x1)
        let decoded = try TransportMessage.binary(parsedFrame.payload).intoParsed()
        guard case .notification(let method, _) = decoded else {
            XCTFail("expected parsed notification frame, got \(decoded)")
            return
        }
        XCTAssertEqual(method, "ping")

        try await server.sendText("server-hello")
        let inboundText = try await withTimeout { try await transport.recv() }
        guard case .text(let s) = inboundText else {
            XCTFail("expected text message, got \(String(describing: inboundText))")
            return
        }
        XCTAssertEqual(s, "server-hello")

        try await server.sendBinary(Data([0xAA, 0xBB]))
        let inboundBinary = try await withTimeout { try await transport.recv() }
        guard case .binary(let b) = inboundBinary else {
            XCTFail("expected binary message, got \(String(describing: inboundBinary))")
            return
        }
        XCTAssertEqual(b, Data([0xAA, 0xBB]))

        try await transport.close()
    }

    func testCleanPeerCloseReturnsNilAndMarksTransportClosed() async throws {
        let server = try await LoopbackWebSocketServer.start()
        let session = URLSession(configuration: .ephemeral)
        defer {
            session.invalidateAndCancel()
            Task { await server.stop() }
        }

        let transport = URLSessionWebSocketTransport(
            url: await server.url(path: "/rpc"),
            session: session
        )

        try await transport.send(.text("ping"))
        _ = try await withTimeout { try await server.nextFrame() }

        try await server.sendClose(code: 1000)

        let closedFrame = try await withTimeout { try await transport.recv() }
        XCTAssertNil(closedFrame, "clean 1000 close must return nil")

        // Subsequent recv() stays cleanly closed and send() reports TransportError.closed.
        let secondRecv = try await withTimeout { try await transport.recv() }
        XCTAssertNil(secondRecv)

        do {
            try await transport.send(.text("after-close"))
            XCTFail("expected TransportError.closed after peer clean close")
        } catch let error as TransportError {
            XCTAssertEqual(error, .closed)
        }
    }

    func testAbnormalPeerCloseThrowsTransportIOError() async throws {
        let server = try await LoopbackWebSocketServer.start()
        let session = URLSession(configuration: .ephemeral)
        defer {
            session.invalidateAndCancel()
            Task { await server.stop() }
        }

        let transport = URLSessionWebSocketTransport(
            url: await server.url(path: "/rpc"),
            session: session
        )

        try await transport.send(.text("ping"))
        _ = try await withTimeout { try await server.nextFrame() }

        try await server.sendClose(code: 1011)

        do {
            _ = try await withTimeout { try await transport.recv() }
            XCTFail("expected abnormal 1011 close to throw TransportError.io")
        } catch let error as TransportError {
            guard case .io = error else {
                XCTFail("expected TransportError.io, got \(error)")
                return
            }
        }

        try await transport.close()
    }

    func testLocalCloseIsIdempotentAndRecvAfterCloseReturnsNil() async throws {
        let server = try await LoopbackWebSocketServer.start()
        let session = URLSession(configuration: .ephemeral)
        defer {
            session.invalidateAndCancel()
            Task { await server.stop() }
        }

        let transport = URLSessionWebSocketTransport(
            url: await server.url(path: "/rpc"),
            session: session
        )

        try await transport.close()
        try await transport.close()

        let recvAfterClose = try await withTimeout { try await transport.recv() }
        XCTAssertNil(recvAfterClose)

        do {
            try await transport.send(.text("after-local-close"))
            XCTFail("expected TransportError.closed after local close")
        } catch let error as TransportError {
            XCTAssertEqual(error, .closed)
        }
    }
}
