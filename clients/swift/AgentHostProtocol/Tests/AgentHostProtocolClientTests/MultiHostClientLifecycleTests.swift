import XCTest
import AgentHostProtocol
@testable import AgentHostProtocolClient

final class MultiHostClientLifecycleTests: XCTestCase {
    func testEventsAndHostEventsAfterShutdownFinishImmediately() async {
        let multi = MultiHostClient()
        await multi.shutdown()

        let subStream = await multi.events()
        let hostStream = await multi.hostEvents()

        var subCount = 0
        for await _ in subStream {
            subCount += 1
        }
        var hostCount = 0
        for await _ in hostStream {
            hostCount += 1
        }

        XCTAssertEqual(subCount, 0)
        XCTAssertEqual(hostCount, 0)
    }

    func testHostSnapshotsAndSessionSummariesFinishOnImmediateRemove() async throws {
        let multi = MultiHostClient()
        let hostId = HostId("immediate-remove-host")
        let config = HostConfig(
            id: hostId,
            label: "Immediate Remove",
            transportFactory: makeFakeHostFactory(state: FakeHostState())
        ).withReconnectPolicy(.disabled)

        _ = try await multi.add(config)

        guard let snapshots = await multi.hostSnapshots(host: hostId),
              let summaries = await multi.sessionSummaries(host: hostId) else {
            XCTFail("expected snapshot and summary streams for registered host")
            await multi.shutdown()
            return
        }

        // Remove immediately without waiting for the internal watcher Task to
        // hop back into the actor; both streams must still observe removal and finish.
        try await multi.remove(hostId)

        for await _ in snapshots {}
        for await _ in summaries {}

        await multi.shutdown()
    }

    func testConcurrentShutdownWaitsForFullTeardown() async throws {
        let multi = MultiHostClient()
        let hostId = HostId("concurrent-shutdown-host")
        let config = HostConfig(
            id: hostId,
            label: "Concurrent Shutdown",
            transportFactory: makeFakeHostFactory(state: FakeHostState())
        ).withReconnectPolicy(.disabled)

        _ = try await multi.add(config)
        let events = await multi.hostEvents()

        await withTaskGroup(of: Void.self) { group in
            group.addTask { await multi.shutdown() }
            group.addTask { await multi.shutdown() }
        }

        // After both concurrent shutdown() calls return, event streams must already be finished.
        for await _ in events {}
        let remaining = await multi.hosts()
        XCTAssertTrue(remaining.isEmpty)
    }
}
