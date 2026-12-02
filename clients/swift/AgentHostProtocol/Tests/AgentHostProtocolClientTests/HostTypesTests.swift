// HostTypesTests — unit tests for `HostConfig`, `HostState`, `HostId`,
// `HostError`, and `AHPClientError`.

import XCTest
@testable import AgentHostProtocol
@testable import AgentHostProtocolClient

final class HostTypesTests: XCTestCase {

    func testHostIdStringLiteralHashableAndDescription() {
        let fromInit = HostId("local-host")
        let fromLiteral: HostId = "local-host"
        let different: HostId = "remote-host"

        XCTAssertEqual(fromInit, fromLiteral)
        XCTAssertNotEqual(fromInit, different)
        XCTAssertEqual(fromInit.value, "local-host")
        XCTAssertEqual(fromInit.description, "local-host")

        let set: Set<HostId> = [fromInit, fromLiteral, different]
        XCTAssertEqual(set.count, 2)
    }

    func testHostConfigDefaultsAndFluentBuildersDoNotMutateOriginal() {
        let base = HostConfig(id: "h1", label: "Host 1") { _ in
            throw TransportError.closed
        }

        XCTAssertEqual(base.id, "h1")
        XCTAssertEqual(base.label, "Host 1")
        XCTAssertNil(base.clientId)
        XCTAssertEqual(base.initialSubscriptions, [RootResourceURI])
        XCTAssertEqual(base.reconnectPolicy, .exponential)
        XCTAssertTrue(base.refreshSessionSummariesOnConnect)
        XCTAssertTrue(base.fanOutReconnectReplayActions)

        let customClientConfig = AHPClientConfig(requestTimeout: .seconds(42))
        let customized = base
            .withClientId("custom-client-id")
            .withInitialSubscriptions([RootResourceURI, "ahp-session:///s1"])
            .withClientConfig(customClientConfig)
            .withReconnectPolicy(.disabled)
            .withSessionSummaryRefreshOnConnect(false)
            .withReconnectReplayFanOut(false)

        // Original remains unchanged (value semantics).
        XCTAssertNil(base.clientId)
        XCTAssertEqual(base.initialSubscriptions, [RootResourceURI])
        XCTAssertEqual(base.reconnectPolicy, .exponential)
        XCTAssertTrue(base.refreshSessionSummariesOnConnect)
        XCTAssertTrue(base.fanOutReconnectReplayActions)

        // Customized copy reflects all builder overrides.
        XCTAssertEqual(customized.clientId, "custom-client-id")
        XCTAssertEqual(customized.initialSubscriptions, [RootResourceURI, "ahp-session:///s1"])
        XCTAssertEqual(customized.clientConfig.requestTimeout, .seconds(42))
        XCTAssertEqual(customized.reconnectPolicy, .disabled)
        XCTAssertFalse(customized.refreshSessionSummariesOnConnect)
        XCTAssertFalse(customized.fanOutReconnectReplayActions)
    }

    func testHostStatePredicatesAndEquatable() {
        let states: [(HostState, Bool, Bool)] = [
            (.disconnected, false, false),
            (.connecting, false, false),
            (.connected, true, false),
            (.reconnecting(attempt: 2), false, false),
            (.failed(reason: "exhausted"), false, true),
        ]

        for (state, expectedConnected, expectedFailed) in states {
            XCTAssertEqual(state.isConnected, expectedConnected)
            XCTAssertEqual(state.isFailed, expectedFailed)
        }

        XCTAssertEqual(HostState.reconnecting(attempt: 3), .reconnecting(attempt: 3))
        XCTAssertNotEqual(HostState.reconnecting(attempt: 3), .reconnecting(attempt: 4))
        XCTAssertEqual(HostState.failed(reason: "a"), .failed(reason: "a"))
        XCTAssertNotEqual(HostState.failed(reason: "a"), .failed(reason: "b"))
    }

    func testAHPClientErrorDescriptions() {
        XCTAssertEqual(
            AHPClientError.transport(.closed).errorDescription,
            "transport error: closed"
        )
        XCTAssertEqual(
            AHPClientError.rpc(code: -32601, message: "Method not found", data: nil).errorDescription,
            "JSON-RPC error -32601: Method not found"
        )
        XCTAssertEqual(
            AHPClientError.decoding("bad payload").errorDescription,
            "failed to decode: bad payload"
        )
        XCTAssertEqual(
            AHPClientError.shutdown.errorDescription,
            "client was shut down"
        )
        XCTAssertEqual(
            AHPClientError.requestTimeout.errorDescription,
            "request timed out"
        )
    }

    func testHostErrorDescriptions() {
        XCTAssertEqual(
            HostError.unknownHost("h1").errorDescription,
            "no host registered with id h1"
        )
        XCTAssertEqual(
            HostError.hostReconnected(host: "h1", handleGeneration: 1, currentGeneration: 2).errorDescription,
            "host h1 reconnected (generation 1 -> 2); request a fresh client handle"
        )
        XCTAssertEqual(
            HostError.hostShutDown("h1").errorDescription,
            "host h1 runtime is no longer active"
        )
        XCTAssertEqual(
            HostError.duplicateHost("h1").errorDescription,
            "host h1 is already registered; remove it first"
        )
        XCTAssertEqual(
            HostError.client(.requestTimeout).errorDescription,
            AHPClientError.requestTimeout.errorDescription
        )
    }
}
