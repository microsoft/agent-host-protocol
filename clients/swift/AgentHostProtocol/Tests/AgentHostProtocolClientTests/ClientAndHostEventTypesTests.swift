// ClientAndHostEventTypesTests — unit tests for client/host event and snapshot value types.

import Foundation
import XCTest
import AgentHostProtocol
@testable import AgentHostProtocolClient

final class ClientAndHostEventTypesTests: XCTestCase {

    func testConnectionStateAndDispatchHandleEquatable() {
        XCTAssertEqual(ConnectionState.disconnected, .disconnected)
        XCTAssertEqual(ConnectionState.connecting, .connecting)
        XCTAssertEqual(ConnectionState.connected, .connected)
        XCTAssertNotEqual(ConnectionState.disconnected, .connected)
        XCTAssertNotEqual(ConnectionState.connecting, .connected)

        XCTAssertEqual(DispatchHandle(clientSeq: 7), DispatchHandle(clientSeq: 7))
        XCTAssertNotEqual(DispatchHandle(clientSeq: 7), DispatchHandle(clientSeq: 8))
        XCTAssertEqual(DispatchHandle(clientSeq: 42).clientSeq, 42)
    }

    func testClientEventAndHostSubscriptionEventPreserveMetadata() {
        struct SampleError: Error, Equatable {}

        let origin = ActionOrigin(clientId: "client-1", clientSeq: 9)
        let event = SubscriptionEvent.actionDecodingFailed(
            channel: "ahp-chat://c1",
            serverSeq: 12,
            origin: origin,
            rejectionReason: "bad payload",
            error: SampleError()
        )
        let clientEvent = ClientEvent(resource: "ahp-chat://c1", event: event)
        XCTAssertEqual(clientEvent.resource, "ahp-chat://c1")

        let hostId = HostId("primary")
        let hostEvent = HostSubscriptionEvent(hostId: hostId, resource: nil, event: event)
        XCTAssertEqual(hostEvent.hostId, hostId)
        XCTAssertNil(hostEvent.resource)

        if case let .actionDecodingFailed(channel, serverSeq, decodedOrigin, reason, error) = hostEvent.event {
            XCTAssertEqual(channel, "ahp-chat://c1")
            XCTAssertEqual(serverSeq, 12)
            XCTAssertEqual(decodedOrigin, origin)
            XCTAssertEqual(reason, "bad payload")
            XCTAssertEqual(error as? SampleError, SampleError())
        } else {
            XCTFail("Expected .actionDecodingFailed")
        }
    }

    func testHostedViewsAndHostHandleDefaults() {
        let hostId = HostId("local-host")
        let agent = AgentInfo(
            provider: "copilot",
            displayName: "Copilot",
            description: "Coding assistant",
            models: []
        )
        let summary = SessionSummary(
            provider: "copilot",
            title: "Refactor",
            status: SessionStatus(rawValue: 0),
            resource: "ahp-session://s1",
            createdAt: "2026-06-01T00:00:00Z",
            modifiedAt: "2026-06-01T01:00:00Z"
        )

        let hostedAgent = HostedAgent(hostId: hostId, hostLabel: "Local", agent: agent)
        XCTAssertEqual(hostedAgent.hostId, hostId)
        XCTAssertEqual(hostedAgent.hostLabel, "Local")
        XCTAssertEqual(hostedAgent.agent, agent)

        let hostedSummary = HostedSessionSummary(hostId: hostId, hostLabel: "Local", summary: summary)
        XCTAssertEqual(hostedSummary.hostId, hostId)
        XCTAssertEqual(hostedSummary.hostLabel, "Local")
        XCTAssertEqual(hostedSummary.summary, summary)

        let now = Date(timeIntervalSince1970: 1_700_000_000)
        // Omit `automations` to verify its default nil value.
        let handle = HostHandle(
            id: hostId,
            label: "Local",
            clientId: "cid-1",
            state: .connected,
            lastError: nil,
            lastConnectedAt: now,
            protocolVersion: "1.0.0",
            serverSeq: 5,
            defaultDirectory: "/workspace",
            agents: [agent],
            activeSessions: 1,
            terminals: nil,
            subscriptions: ["ahp-root://"],
            completionTriggerCharacters: ["/", "@"],
            sessionSummaries: [summary],
            generation: 2
        )

        XCTAssertEqual(handle.id, hostId)
        XCTAssertEqual(handle.label, "Local")
        XCTAssertEqual(handle.clientId, "cid-1")
        XCTAssertEqual(handle.state, .connected)
        XCTAssertNil(handle.lastError)
        XCTAssertEqual(handle.lastConnectedAt, now)
        XCTAssertEqual(handle.protocolVersion, "1.0.0")
        XCTAssertEqual(handle.serverSeq, 5)
        XCTAssertEqual(handle.defaultDirectory, "/workspace")
        XCTAssertNil(handle.automations)
        XCTAssertEqual(handle.agents, [agent])
        XCTAssertEqual(handle.activeSessions, 1)
        XCTAssertNil(handle.terminals)
        XCTAssertEqual(handle.subscriptions, ["ahp-root://"])
        XCTAssertEqual(handle.completionTriggerCharacters, ["/", "@"])
        XCTAssertEqual(handle.sessionSummaries, [summary])
        XCTAssertEqual(handle.generation, 2)
    }

    func testHostEventVariantsCarryAssociatedValues() {
        let hostId = HostId("edge-host")
        let reconnect = ReconnectResult.replay(
            ReconnectReplayResult(type: .replay, actions: [], missing: ["ahp-session://gone"])
        )
        let events: [HostEvent] = [
            .added(hostId),
            .stateChanged(hostId, .reconnecting(attempt: 2), lastError: "timeout"),
            .reconnectResult(hostId, reconnect),
            .connected(hostId, generation: 3),
            .removed(hostId),
        ]

        XCTAssertEqual(events.count, 5)
        if case let .added(id) = events[0] {
            XCTAssertEqual(id, hostId)
        } else {
            XCTFail("Expected .added")
        }
        if case let .stateChanged(id, state, lastError) = events[1] {
            XCTAssertEqual(id, hostId)
            XCTAssertEqual(state, .reconnecting(attempt: 2))
            XCTAssertEqual(lastError, "timeout")
        } else {
            XCTFail("Expected .stateChanged")
        }
        if case let .reconnectResult(id, result) = events[2] {
            XCTAssertEqual(id, hostId)
            XCTAssertEqual(result, reconnect)
        } else {
            XCTFail("Expected .reconnectResult")
        }
        if case let .connected(id, generation) = events[3] {
            XCTAssertEqual(id, hostId)
            XCTAssertEqual(generation, 3)
        } else {
            XCTFail("Expected .connected")
        }
        if case let .removed(id) = events[4] {
            XCTAssertEqual(id, hostId)
        } else {
            XCTFail("Expected .removed")
        }
    }
}
