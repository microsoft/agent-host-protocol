import CryptoKit
import Foundation
import Network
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
        let server = try await URLSessionLoopbackServer.start()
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
        let headers = try await withURLSessionTestTimeout { try await server.handshakeHeaders() }
        XCTAssertEqual(headers["authorization"], "Bearer urlsession-token")

        let textFrame = try await withURLSessionTestTimeout { try await server.nextFrame() }
        XCTAssertEqual(textFrame.opcode, 0x1)
        XCTAssertEqual(String(data: textFrame.payload, encoding: .utf8), "hello-text")

        let binaryPayload = Data([0x01, 0x02, 0x03, 0x04])
        try await transport.send(.binary(binaryPayload))
        let binaryFrame = try await withURLSessionTestTimeout { try await server.nextFrame() }
        XCTAssertEqual(binaryFrame.opcode, 0x2)
        XCTAssertEqual(binaryFrame.payload, binaryPayload)

        try await transport.send(.parsed(.notification(method: "ping", params: nil)))
        let parsedFrame = try await withURLSessionTestTimeout { try await server.nextFrame() }
        XCTAssertEqual(parsedFrame.opcode, 0x1)
        let decoded = try TransportMessage.binary(parsedFrame.payload).intoParsed()
        guard case .notification(let method, _) = decoded else {
            XCTFail("expected parsed notification frame, got \(decoded)")
            return
        }
        XCTAssertEqual(method, "ping")

        try await server.sendText("server-hello")
        let inboundText = try await withURLSessionTestTimeout { try await transport.recv() }
        guard case .text(let s) = inboundText else {
            XCTFail("expected text message, got \(String(describing: inboundText))")
            return
        }
        XCTAssertEqual(s, "server-hello")

        try await server.sendBinary(Data([0xAA, 0xBB]))
        let inboundBinary = try await withURLSessionTestTimeout { try await transport.recv() }
        guard case .binary(let b) = inboundBinary else {
            XCTFail("expected binary message, got \(String(describing: inboundBinary))")
            return
        }
        XCTAssertEqual(b, Data([0xAA, 0xBB]))

        try await transport.close()
    }

    func testCleanPeerCloseReturnsNilAndMarksTransportClosed() async throws {
        let server = try await URLSessionLoopbackServer.start()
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
        _ = try await withURLSessionTestTimeout { try await server.nextFrame() }

        try await server.sendClose(code: 1000)

        let closedFrame = try await withURLSessionTestTimeout { try await transport.recv() }
        XCTAssertNil(closedFrame, "clean 1000 close must return nil")

        // Subsequent recv() stays cleanly closed and send() reports TransportError.closed.
        let secondRecv = try await withURLSessionTestTimeout { try await transport.recv() }
        XCTAssertNil(secondRecv)

        do {
            try await transport.send(.text("after-close"))
            XCTFail("expected TransportError.closed after peer clean close")
        } catch let error as TransportError {
            XCTAssertEqual(error, .closed)
        }
    }

    func testAbnormalPeerCloseThrowsTransportIOError() async throws {
        let server = try await URLSessionLoopbackServer.start()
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
        _ = try await withURLSessionTestTimeout { try await server.nextFrame() }

        try await server.sendClose(code: 1011)

        do {
            _ = try await withURLSessionTestTimeout { try await transport.recv() }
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
        let server = try await URLSessionLoopbackServer.start()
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

        let recvAfterClose = try await withURLSessionTestTimeout { try await transport.recv() }
        XCTAssertNil(recvAfterClose)

        do {
            try await transport.send(.text("after-local-close"))
            XCTFail("expected TransportError.closed after local close")
        } catch let error as TransportError {
            XCTAssertEqual(error, .closed)
        }
    }
}

private enum URLSessionTestTimeoutError: Error {
    case timedOut
}

private func withURLSessionTestTimeout<T>(
    nanoseconds: UInt64 = 3_000_000_000,
    operation: @escaping @Sendable () async throws -> T
) async throws -> T {
    try await withThrowingTaskGroup(of: T.self) { group in
        group.addTask { try await operation() }
        group.addTask {
            try await Task.sleep(nanoseconds: nanoseconds)
            throw URLSessionTestTimeoutError.timedOut
        }
        let result = try await group.next()!
        group.cancelAll()
        return result
    }
}

private struct ReceivedWSFrame: Sendable {
    let opcode: UInt8
    let payload: Data
}

private actor URLSessionLoopbackServer {
    private static let headerDelimiter = Data([13, 10, 13, 10])
    private static let handshakeGUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"

    private let listener: NWListener
    private let queue = DispatchQueue(label: "AgentHostProtocolClientTests.URLSessionLoopbackServer")

    private var connection: NWConnection?
    private var readBuffer = Data()
    private var handshakeHeaderValues: [String: String]?
    private var handshakeContinuation: CheckedContinuation<[String: String], Error>?
    private var frames: [ReceivedWSFrame] = []
    private var frameContinuation: CheckedContinuation<ReceivedWSFrame, Error>?

    static func start() async throws -> URLSessionLoopbackServer {
        let listener = try NWListener(using: .tcp, on: .any)
        let server = URLSessionLoopbackServer(listener: listener)
        try await server.startListening()
        return server
    }

    private init(listener: NWListener) {
        self.listener = listener
    }

    func url(path: String = "/") -> URL {
        let port = listener.port?.rawValue ?? 0
        return URL(string: "ws://127.0.0.1:\(port)\(path)")!
    }

    func handshakeHeaders() async throws -> [String: String] {
        if let handshakeHeaderValues { return handshakeHeaderValues }
        return try await withCheckedThrowingContinuation { continuation in
            handshakeContinuation = continuation
        }
    }

    func nextFrame() async throws -> ReceivedWSFrame {
        if !frames.isEmpty {
            return frames.removeFirst()
        }
        return try await withCheckedThrowingContinuation { continuation in
            frameContinuation = continuation
        }
    }

    func sendText(_ text: String) async throws {
        guard let connection else { throw TransportError.closed }
        try await sendRaw(makeServerFrame(opcode: 0x1, payload: Data(text.utf8)), on: connection)
    }

    func sendBinary(_ data: Data) async throws {
        guard let connection else { throw TransportError.closed }
        try await sendRaw(makeServerFrame(opcode: 0x2, payload: data), on: connection)
    }

    func sendClose(code: UInt16) async throws {
        guard let connection else { throw TransportError.closed }
        var payload = Data()
        payload.append(UInt8((code >> 8) & 0xFF))
        payload.append(UInt8(code & 0xFF))
        try await sendRaw(makeServerFrame(opcode: 0x8, payload: payload), on: connection)
    }

    func stop() {
        connection?.cancel()
        listener.cancel()
        resumePending(with: TransportError.closed)
    }

    private func startListening() async throws {
        let ready = URLSessionOneShot<Void>()
        listener.stateUpdateHandler = { state in
            switch state {
            case .ready:
                ready.resume(returning: ())
            case .failed(let error):
                ready.resume(throwing: error)
            default:
                break
            }
        }
        listener.newConnectionHandler = { [weak self] connection in
            Task { await self?.accept(connection) }
        }
        listener.start(queue: queue)
        try await ready.value()
    }

    private func accept(_ connection: NWConnection) async {
        self.connection = connection
        connection.start(queue: queue)
        do {
            try await performHandshake(on: connection)
            while true {
                guard let frame = try await readFrame(on: connection) else { return }
                switch frame.opcode {
                case 0x1, 0x2:
                    recordFrame(frame)
                case 0x8:
                    try? await sendRaw(makeServerFrame(opcode: 0x8, payload: Data()), on: connection)
                    return
                case 0x9:
                    try await sendRaw(makeServerFrame(opcode: 0xA, payload: frame.payload), on: connection)
                default:
                    break
                }
            }
        } catch {
            resumePending(with: error)
        }
    }

    private func performHandshake(on connection: NWConnection) async throws {
        let headerData = try await readHeaderBlock(on: connection)
        guard let headerText = String(data: headerData, encoding: .utf8) else {
            throw TransportError.protocol("invalid handshake header")
        }
        let lines = headerText
            .split(separator: "\r\n", omittingEmptySubsequences: false)
            .map(String.init)
        var headers: [String: String] = [:]
        for line in lines.dropFirst() where !line.isEmpty {
            guard let delimiter = line.firstIndex(of: ":") else { continue }
            let name = String(line[..<delimiter]).trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let value = String(line[line.index(after: delimiter)...]).trimmingCharacters(in: .whitespacesAndNewlines)
            headers[name] = value
        }
        guard let secKey = headers["sec-websocket-key"] else {
            throw TransportError.protocol("missing Sec-WebSocket-Key")
        }
        let digest = Insecure.SHA1.hash(data: Data((secKey + Self.handshakeGUID).utf8))
        let accept = Data(digest).base64EncodedString()
        let response = [
            "HTTP/1.1 101 Switching Protocols",
            "Upgrade: websocket",
            "Connection: Upgrade",
            "Sec-WebSocket-Accept: \(accept)",
            "",
            "",
        ].joined(separator: "\r\n")
        try await sendRaw(Data(response.utf8), on: connection)
        handshakeHeaderValues = headers
        handshakeContinuation?.resume(returning: headers)
        handshakeContinuation = nil
    }

    private func readHeaderBlock(on connection: NWConnection) async throws -> Data {
        while true {
            if let range = readBuffer.range(of: Self.headerDelimiter) {
                let headerEnd = range.upperBound
                let headerData = readBuffer[..<headerEnd]
                readBuffer.removeSubrange(..<headerEnd)
                return Data(headerData)
            }
            let chunk = try await receiveRaw(on: connection)
            if chunk.isEmpty { throw TransportError.closed }
            readBuffer.append(chunk)
        }
    }

    private func readFrame(on connection: NWConnection) async throws -> ReceivedWSFrame? {
        while true {
            if let frame = parseFrameFromBuffer() { return frame }
            let chunk = try await receiveRaw(on: connection)
            if chunk.isEmpty { return nil }
            readBuffer.append(chunk)
        }
    }

    private func parseFrameFromBuffer() -> ReceivedWSFrame? {
        guard readBuffer.count >= 2 else { return nil }
        let b0 = readBuffer[0]
        let b1 = readBuffer[1]
        let opcode = b0 & 0x0F
        let masked = (b1 & 0x80) != 0
        var index = 2
        var length = UInt64(b1 & 0x7F)
        if length == 126 {
            guard readBuffer.count >= index + 2 else { return nil }
            length = (UInt64(readBuffer[index]) << 8) | UInt64(readBuffer[index + 1])
            index += 2
        } else if length == 127 {
            guard readBuffer.count >= index + 8 else { return nil }
            length = 0
            for i in 0..<8 {
                length = (length << 8) | UInt64(readBuffer[index + i])
            }
            index += 8
        }
        var maskKey: [UInt8] = []
        if masked {
            guard readBuffer.count >= index + 4 else { return nil }
            maskKey = Array(readBuffer[index..<(index + 4)])
            index += 4
        }
        let payloadLen = Int(length)
        guard readBuffer.count >= index + payloadLen else { return nil }
        var payload = Data(readBuffer[index..<(index + payloadLen)])
        readBuffer.removeSubrange(0..<(index + payloadLen))
        if masked {
            for i in 0..<payload.count {
                payload[i] ^= maskKey[i % 4]
            }
        }
        return ReceivedWSFrame(opcode: opcode, payload: payload)
    }

    private func makeServerFrame(opcode: UInt8, payload: Data) -> Data {
        var frame = Data([0x80 | opcode])
        if payload.count < 126 {
            frame.append(UInt8(payload.count))
        } else if payload.count <= Int(UInt16.max) {
            frame.append(126)
            frame.append(UInt8((payload.count >> 8) & 0xFF))
            frame.append(UInt8(payload.count & 0xFF))
        } else {
            frame.append(127)
            let count = UInt64(payload.count)
            for shift in stride(from: 56, through: 0, by: -8) {
                frame.append(UInt8((count >> shift) & 0xFF))
            }
        }
        frame.append(payload)
        return frame
    }

    private func recordFrame(_ frame: ReceivedWSFrame) {
        if let continuation = frameContinuation {
            frameContinuation = nil
            continuation.resume(returning: frame)
        } else {
            frames.append(frame)
        }
    }

    private func resumePending(with error: Error) {
        if let continuation = handshakeContinuation {
            handshakeContinuation = nil
            continuation.resume(throwing: error)
        }
        if let continuation = frameContinuation {
            frameContinuation = nil
            continuation.resume(throwing: error)
        }
    }

    private func sendRaw(_ data: Data, on connection: NWConnection) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            connection.send(content: data, completion: .contentProcessed { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: ())
                }
            })
        }
    }

    private func receiveRaw(on connection: NWConnection) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { content, _, isComplete, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if let content, !content.isEmpty {
                    continuation.resume(returning: content)
                } else if isComplete {
                    continuation.resume(returning: Data())
                } else {
                    continuation.resume(returning: Data())
                }
            }
        }
    }
}

private final class URLSessionOneShot<T: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var result: Result<T, Error>?
    private var continuation: CheckedContinuation<T, Error>?

    func value() async throws -> T {
        try await withCheckedThrowingContinuation { cont in
            lock.lock()
            if let result {
                lock.unlock()
                cont.resume(with: result)
            } else {
                continuation = cont
                lock.unlock()
            }
        }
    }

    func resume(returning value: T) {
        lock.lock()
        guard result == nil else { lock.unlock(); return }
        result = .success(value)
        let cont = continuation
        continuation = nil
        lock.unlock()
        cont?.resume(returning: value)
    }

    func resume(throwing error: Error) {
        lock.lock()
        guard result == nil else { lock.unlock(); return }
        result = .failure(error)
        let cont = continuation
        continuation = nil
        lock.unlock()
        cont?.resume(throwing: error)
    }
}
