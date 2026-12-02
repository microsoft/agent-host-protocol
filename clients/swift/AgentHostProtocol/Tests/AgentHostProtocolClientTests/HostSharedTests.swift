// HostSharedTests — unit tests for `HostInternal.snapshot()` ordering and
// `HostShared` actor state helpers.

import XCTest
@testable import AgentHostProtocol
@testable import AgentHostProtocolClient

final class HostSharedTests: XCTestCase {

    private func makeInternal(
        sessionSummaries: [String: SessionSummary] = [:],
        subscriptions: [String] = []
    ) -> HostInternal {
        HostInternal(
            id: HostId("host-1"),
            label: "Host 1",
            clientId: "client-1",
            state: .disconnected,
            lastError: nil,
            lastConnectedAt: nil,
            protocolVersion: nil,
            serverSeq: 0,
            defaultDirectory: nil,
            automations: nil,
            rootState: RootState(agents: []),
            subscriptions: subscriptions,
            completionTriggerCharacters: [],
            sessionSummaries: sessionSummaries,
            generation: 0,
            currentClient: nil
        )
    }

    func testSnapshotSortsSessionSummariesByModifiedAtDescending() {
        let older = makeSummary("ahp-session:///older", "Older", modifiedAt: 1_000)
        let middle = makeSummary("ahp-session:///middle", "Middle", modifiedAt: 2_000)
        let newest = makeSummary("ahp-session:///newest", "Newest", modifiedAt: 3_000)

        let state = makeInternal(sessionSummaries: [
            older.resource: older,
            newest.resource: newest,
            middle.resource: middle,
        ])

        let handle = state.snapshot()
        XCTAssertEqual(
            handle.sessionSummaries.map(\.resource),
            [newest.resource, middle.resource, older.resource]
        )
    }

    func testSnapshotTieBreaksEqualModifiedAtByResourceAscending() {
        let uris = [
            "ahp-session:///delta",
            "ahp-session:///alpha",
            "ahp-session:///charlie",
            "ahp-session:///bravo",
        ]
        var dict: [String: SessionSummary] = [:]
        for uri in uris {
            dict[uri] = makeSummary(uri, uri, modifiedAt: 5_000)
        }
        let newer = makeSummary("ahp-session:///zebra", "Zebra", modifiedAt: 6_000)
        let older = makeSummary("ahp-session:///aardvark", "Aardvark", modifiedAt: 4_000)
        dict[newer.resource] = newer
        dict[older.resource] = older

        let state = makeInternal(sessionSummaries: dict)

        let expected = [
            "ahp-session:///zebra",
            "ahp-session:///alpha",
            "ahp-session:///bravo",
            "ahp-session:///charlie",
            "ahp-session:///delta",
            "ahp-session:///aardvark",
        ]

        // Repeated snapshots across fresh dictionaries with different insertion
        // orders must always yield the exact same deterministic order.
        for _ in 0..<20 {
            XCTAssertEqual(state.snapshot().sessionSummaries.map(\.resource), expected)
        }

        var reversedDict: [String: SessionSummary] = [:]
        for uri in uris.reversed() {
            reversedDict[uri] = makeSummary(uri, uri, modifiedAt: 5_000)
        }
        reversedDict[older.resource] = older
        reversedDict[newer.resource] = newer
        XCTAssertEqual(
            makeInternal(sessionSummaries: reversedDict).snapshot().sessionSummaries.map(\.resource),
            expected
        )
    }

    func testHostSharedSubscriptionAndMetadataHelpers() async {
        let shared = HostShared(makeInternal(subscriptions: ["ahp-root:///"]))

        await shared.appendSubscription("ahp-session:///a")
        await shared.appendSubscription("ahp-session:///a")
        await shared.appendSubscription("ahp-session:///b")

        let afterAppend = await shared.snapshot()
        XCTAssertEqual(
            afterAppend.subscriptions,
            ["ahp-root:///", "ahp-session:///a", "ahp-session:///b"]
        )

        await shared.removeSubscription("ahp-session:///a")
        let afterRemove = await shared.snapshot()
        XCTAssertEqual(
            afterRemove.subscriptions,
            ["ahp-root:///", "ahp-session:///b"]
        )

        await shared.update { state in
            state.generation = 7
            state.lastError = "network down"
        }

        let generation = await shared.generation()
        let lastError = await shared.lastError()
        let (id, label) = await shared.identity()
        XCTAssertEqual(generation, 7)
        XCTAssertEqual(lastError, "network down")
        XCTAssertEqual(id, HostId("host-1"))
        XCTAssertEqual(label, "Host 1")
    }
}
