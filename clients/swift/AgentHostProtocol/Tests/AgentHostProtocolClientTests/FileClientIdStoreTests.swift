// FileClientIdStoreTests — round-trip, restart simulation, and per-host
// isolation tests for the filesystem-backed `ClientIdStore`.

import XCTest
@testable import AgentHostProtocolClient

final class FileClientIdStoreTests: XCTestCase {

    private var tempDir: URL!

    override func setUp() async throws {
        try await super.setUp()
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ahp-file-client-id-store-tests")
            .appendingPathComponent(UUID().uuidString)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: tempDir)
        try await super.tearDown()
    }

    func testLoadReturnsNilForUnknownHost() async throws {
        let store = FileClientIdStore(directory: tempDir)
        let value = await store.load("never-stored")
        XCTAssertNil(value)
    }

    func testStoreAndLoadRoundTrips() async throws {
        let store = FileClientIdStore(directory: tempDir)
        await store.store("alpha", clientId: "abc-123")
        let value = await store.load("alpha")
        XCTAssertEqual(value, "abc-123")
    }

    func testSurvivesAcrossInstances() async throws {
        let writer = FileClientIdStore(directory: tempDir)
        await writer.store("h1", clientId: "preserved-id")

        // Simulate a "restart" by constructing a fresh store rooted at
        // the same directory.
        let reader = FileClientIdStore(directory: tempDir)
        let value = await reader.load("h1")
        XCTAssertEqual(value, "preserved-id")
    }

    func testStoresAreKeyedPerHost() async throws {
        let store = FileClientIdStore(directory: tempDir)
        await store.store("a", clientId: "id-a")
        await store.store("b", clientId: "id-b")

        let a = await store.load("a")
        let b = await store.load("b")
        XCTAssertEqual(a, "id-a")
        XCTAssertEqual(b, "id-b")
    }

    func testStoreOverwrites() async throws {
        let store = FileClientIdStore(directory: tempDir)
        await store.store("h", clientId: "first")
        await store.store("h", clientId: "second")

        let value = await store.load("h")
        XCTAssertEqual(value, "second")
    }

    func testHostIdWithUrlUnsafeCharactersIsPersisted() async throws {
        let store = FileClientIdStore(directory: tempDir)
        let trickyId: HostId = "copilot://tunnel/foo bar?baz=1"
        await store.store(trickyId, clientId: "tricky-id")
        let value = await store.load(trickyId)
        XCTAssertEqual(value, "tricky-id")
    }

    func testConcurrentStoresDoNotCorrupt() async throws {
        let store = FileClientIdStore(directory: tempDir)
        await withTaskGroup(of: Void.self) { group in
            for i in 0..<32 {
                group.addTask {
                    await store.store(HostId("h-\(i)"), clientId: "id-\(i)")
                }
            }
        }

        for i in 0..<32 {
            let value = await store.load(HostId("h-\(i)"))
            XCTAssertEqual(value, "id-\(i)", "lost write for host h-\(i)")
        }
    }

    func testFileIsRestrictedToOwnerWhenPossible() async throws {
        // Smoke test for the perm-restriction code path on POSIX
        // platforms. We don't assert on non-POSIX file systems where
        // this is a no-op.
        let store = FileClientIdStore(directory: tempDir)
        await store.store("h", clientId: "value")

        let url = tempDir.appendingPathComponent("h.clientid")
        if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
           let perms = attrs[.posixPermissions] as? NSNumber {
            // 0o600 = 384
            XCTAssertEqual(perms.intValue & 0o777, 0o600,
                           "expected owner-only permissions on the persisted file")
        }
    }

    #if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
    func testTempFileHasOwnerOnlyPermissionsBeforeWritingBytesAndLeavesNoTempFiles() async throws {
        let observed = ObservedTempFiles()
        let store = FileClientIdStore(directory: tempDir) { tempURL in
            let perms = (try? FileManager.default.attributesOfItem(atPath: tempURL.path)[.posixPermissions] as? NSNumber)?.intValue
            let size = (try? FileManager.default.attributesOfItem(atPath: tempURL.path)[.size] as? NSNumber)?.intValue
            observed.record(perms: perms, size: size)
        }

        await store.store("h", clientId: "first-secret-id")
        await store.store("h", clientId: "second-secret-id")

        let snapshots = observed.snapshots()
        XCTAssertEqual(snapshots.count, 2)
        for snapshot in snapshots {
            XCTAssertEqual(snapshot.perms.map { $0 & 0o777 }, 0o600)
            XCTAssertEqual(snapshot.size, 0, "temp file must be restricted before writing bytes")
        }

        let dirAttrs = try FileManager.default.attributesOfItem(atPath: tempDir.path)
        let dirPerms = try XCTUnwrap(dirAttrs[.posixPermissions] as? NSNumber)
        XCTAssertEqual(dirPerms.intValue & 0o777, 0o700)

        let entries = try FileManager.default.contentsOfDirectory(atPath: tempDir.path)
        XCTAssertEqual(entries, ["h.clientid"])
        let loaded = await store.load("h")
        XCTAssertEqual(loaded, "second-secret-id")
    }
    #endif
}

#if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
private final class ObservedTempFiles: @unchecked Sendable {
    struct Snapshot: Sendable {
        let perms: Int?
        let size: Int?
    }

    private let lock = NSLock()
    private var items: [Snapshot] = []

    func record(perms: Int?, size: Int?) {
        lock.lock()
        defer { lock.unlock() }
        items.append(Snapshot(perms: perms, size: size))
    }

    func snapshots() -> [Snapshot] {
        lock.lock()
        defer { lock.unlock() }
        return items
    }
}
#endif
