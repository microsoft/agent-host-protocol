import XCTest
import AgentHostProtocol
@testable import AgentHostProtocolClient

final class HostClientHandleTests: XCTestCase {
    private actor ServerSideBox {
        var serverSide: InMemoryTransport?
        var attempts: Int = 0

        func nextTransport() throws -> (InMemoryTransport, InMemoryTransport) {
            attempts += 1
            if attempts > 1 {
                throw TransportError.closed
            }
            let pair = InMemoryTransport.pair()
            serverSide = pair.1
            return pair
        }

        func closeServer() async {
            if let serverSide {
                try? await serverSide.close()
            }
        }
    }

    func testCheckAliveAndRequestThrowHostShutDownAfterRemove() async throws {
        let multi = MultiHostClient()
        let config = HostConfig(
            id: "local",
            label: "Local",
            transportFactory: makeFakeHostFactory(state: FakeHostState())
        )
        _ = try await multi.add(config)
        await waitForHostState(multi, id: "local") { $0.isConnected }

        let handleValue = await multi.client(for: "local")
        let handle = try XCTUnwrap(handleValue)
        try await handle.checkAlive()

        try await multi.remove("local")

        do {
            try await handle.checkAlive()
            XCTFail("expected HostError.hostShutDown from checkAlive after remove")
        } catch let error as HostError {
            if case .hostShutDown(let id) = error {
                XCTAssertEqual(id, "local")
            } else {
                XCTFail("expected HostError.hostShutDown, got \(error)")
            }
        }

        do {
            _ = try await handle.request(ListSessionsParams(channel: RootResourceURI))
            XCTFail("expected HostError.hostShutDown from request after remove")
        } catch let error as HostError {
            if case .hostShutDown(let id) = error {
                XCTAssertEqual(id, "local")
            } else {
                XCTFail("expected HostError.hostShutDown, got \(error)")
            }
        }

        await multi.shutdown()
    }

    func testCheckAliveThrowsHostShutDownAfterMultiHostShutdown() async throws {
        let multi = MultiHostClient()
        let config = HostConfig(
            id: "local",
            label: "Local",
            transportFactory: makeFakeHostFactory(state: FakeHostState())
        )
        _ = try await multi.add(config)
        await waitForHostState(multi, id: "local") { $0.isConnected }

        let handleValue = await multi.client(for: "local")
        let handle = try XCTUnwrap(handleValue)
        try await handle.checkAlive()

        await multi.shutdown()

        do {
            try await handle.checkAlive()
            XCTFail("expected HostError.hostShutDown after multi.shutdown()")
        } catch let error as HostError {
            if case .hostShutDown(let id) = error {
                XCTAssertEqual(id, "local")
            } else {
                XCTFail("expected HostError.hostShutDown, got \(error)")
            }
        }
    }

    func testCheckAliveThrowsHostShutDownWhileDisconnectedOnSameGeneration() async throws {
        let box = ServerSideBox()
        let multi = MultiHostClient()
        let config = HostConfig(
            id: "local",
            label: "Local",
            transportFactory: { _ in
                let (clientSide, serverSide) = try await box.nextTransport()
                _ = FakeHost.start(transport: serverSide, state: FakeHostState())
                return clientSide
            }
        ).withReconnectPolicy(.disabled)
        _ = try await multi.add(config)
        await waitForHostState(multi, id: "local") { $0.isConnected }

        let handleValue = await multi.client(for: "local")
        let handle = try XCTUnwrap(handleValue)
        let initialGeneration = handle.generation
        try await handle.checkAlive()

        await box.closeServer()
        await waitForHostState(multi, id: "local") { !$0.isConnected }

        let snap = await multi.host("local")
        XCTAssertEqual(snap?.generation, initialGeneration)

        do {
            try await handle.checkAlive()
            XCTFail("expected HostError.hostShutDown while disconnected on same generation")
        } catch let error as HostError {
            if case .hostShutDown(let id) = error {
                XCTAssertEqual(id, "local")
            } else {
                XCTFail("expected HostError.hostShutDown, got \(error)")
            }
        }

        await multi.shutdown()
    }

    func testCheckAliveStillThrowsHostReconnectedAfterReconnect() async throws {
        let multi = MultiHostClient()
        let config = HostConfig(
            id: "local",
            label: "Local",
            transportFactory: makeFakeHostFactory(state: FakeHostState())
        ).withReconnectPolicy(.immediateForever)
        _ = try await multi.add(config)
        await waitForHostState(multi, id: "local") { $0.isConnected }

        let handleValue = await multi.client(for: "local")
        let handle = try XCTUnwrap(handleValue)
        let initialGeneration = handle.generation

        try await multi.reconnect("local")
        await waitUntil {
            guard let snap = await multi.host("local") else { return false }
            return snap.generation > initialGeneration && snap.state.isConnected
        }

        do {
            try await handle.checkAlive()
            XCTFail("expected HostError.hostReconnected after reconnect")
        } catch let error as HostError {
            if case .hostReconnected(let id, let handleGen, let currentGen) = error {
                XCTAssertEqual(id, "local")
                XCTAssertEqual(handleGen, initialGeneration)
                XCTAssertGreaterThan(currentGen, initialGeneration)
            } else {
                XCTFail("expected HostError.hostReconnected, got \(error)")
            }
        }

        await multi.shutdown()
    }
}
