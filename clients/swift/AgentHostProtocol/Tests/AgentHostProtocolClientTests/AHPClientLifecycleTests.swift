import Foundation
import XCTest
import AgentHostProtocol
@testable import AgentHostProtocolClient

final class AHPClientLifecycleTests: XCTestCase {
    func testStreamsCreatedAfterShutdownFinishImmediately() async throws {
        let (clientSide, _) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()
        await client.shutdown()

        let events = await client.events
        let states = await client.stateChanges
        let sub = await client.attachSubscription("ahp-session:/s1")

        for await _ in events {}
        for await _ in states {}
        for await _ in sub {}

        let count = await client._listenerCount(forUri: "ahp-session:/s1")
        XCTAssertEqual(count, 0)
    }

    func testConnectThrowsAfterTransportDropOnSingleShotClient() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        let states = await client.stateChanges

        try await client.connect()
        try await serverSide.close()

        // Wait for the receive loop to observe the close and transition to .disconnected.
        for await state in states {
            if state == .disconnected { break }
        }

        do {
            try await client.connect()
            XCTFail("expected single-shot AHPClient.connect() to throw after disconnect")
        } catch let error as AHPClientError {
            guard case .shutdown = error else {
                XCTFail("expected AHPClientError.shutdown, got \(error)")
                return
            }
        }

        await client.shutdown()
    }

    func testBooleanAndFloatJsonRpcIdsDoNotMatchIntegerRequest() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        // Launch a ping request (which gets id = 1).
        let pingTask = Task {
            try await client.ping()
        }

        // Wait until the server receives the ping request so we know id = 1 is pending.
        let reqMsg = try await serverSide.recv()
        XCTAssertNotNil(reqMsg)

        // Send a malformed response with boolean id: true (which bridges to NSNumber(1) on Apple)
        // and a float id: 1.5; neither may resolve or reject request id = 1.
        try await serverSide.send(.text("{\"jsonrpc\":\"2.0\",\"id\":true,\"error\":{\"code\":-32000,\"message\":\"bool id\"}}"))
        try await serverSide.send(.text("{\"jsonrpc\":\"2.0\",\"id\":1.5,\"error\":{\"code\":-32000,\"message\":\"float id\"}}"))

        // Now send the real success response for integer id = 1.
        try await serverSide.send(.text("{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":null}"))

        try await pingTask.value
        await client.shutdown()
    }

    func testConcurrentShutdownWaitsForTransportCloseAndTeardown() async throws {
        let transport = SlowCloseTransport()
        let client = AHPClient(transport: transport)
        let states = await client.stateChanges
        try await client.connect()

        let first = Task { await client.shutdown() }
        await transport.waitUntilClosing()

        let secondFinished = LockedFlag()
        let second = Task {
            await client.shutdown()
            secondFinished.set()
        }

        // Yield briefly to confirm the second shutdown() does not return early
        // while transport.close() is still in progress.
        try await Task.sleep(for: .milliseconds(20))
        XCTAssertFalse(secondFinished.get())

        transport.finishClose()
        await first.value
        await second.value

        XCTAssertTrue(secondFinished.get())
        let state = await client.connectionState
        XCTAssertEqual(state, .disconnected)
        for await _ in states {}
    }
}

private final class LockedFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false

    func set() {
        lock.lock(); defer { lock.unlock() }
        value = true
    }

    func get() -> Bool {
        lock.lock(); defer { lock.unlock() }
        return value
    }
}

private actor SlowCloseTransport: AHPTransport {
    private var closeStarted = false
    private var closeStartWaiter: CheckedContinuation<Void, Never>?
    private var closeGate: CheckedContinuation<Void, Never>?
    private var recvWaiter: CheckedContinuation<TransportMessage?, Error>?
    private var closed = false

    func send(_ message: TransportMessage) async throws {}

    func recv() async throws -> TransportMessage? {
        if closed { return nil }
        return try await withCheckedThrowingContinuation { cont in
            recvWaiter = cont
        }
    }

    func close() async throws {
        closeStarted = true
        closeStartWaiter?.resume()
        closeStartWaiter = nil
        await withCheckedContinuation { cont in
            closeGate = cont
        }
        closed = true
        recvWaiter?.resume(returning: nil)
        recvWaiter = nil
    }

    func waitUntilClosing() async {
        if closeStarted { return }
        await withCheckedContinuation { cont in
            closeStartWaiter = cont
        }
    }

    nonisolated func finishClose() {
        Task { await self.resumeCloseGate() }
    }

    private func resumeCloseGate() {
        closeGate?.resume()
        closeGate = nil
    }
}
