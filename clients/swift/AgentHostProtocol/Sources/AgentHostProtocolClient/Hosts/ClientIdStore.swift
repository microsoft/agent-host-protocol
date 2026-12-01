// ClientIdStore — pluggable persistence for stable per-host `clientId`s.

import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#endif

/// Persistence hook for stable `clientId`s per host.
///
/// On `MultiHostClient.add(_:)`, the multi-host client looks up `hostId`
/// in this store. If the store returns a value, that id is reused — letting
/// the server treat successive launches as the same client (which the AHP
/// `reconnect` flow needs to replay missed actions). If the store returns
/// `nil`, the multi-host client generates a fresh UUID and stores it.
///
/// The default `InMemoryClientIdStore` is **session-stable only** — it does
/// not survive process restarts. Production multi-host apps should plug a
/// keychain/file-backed implementation in so reconnects keep working across
/// launches.
public protocol ClientIdStore: AnyObject, Sendable {
    /// Look up the previously stored `clientId` for `hostId`, if any.
    func load(_ hostId: HostId) async -> String?

    /// Persist `clientId` for `hostId`. Implementations should overwrite any
    /// previous value.
    func store(_ hostId: HostId, clientId: String) async
}

/// In-process `ClientIdStore` backed by an actor-protected dictionary.
///
/// Keeps assigned ids in memory. Survives reconnects within the same process
/// but **not** restarts. Fine for tests, ephemeral CLIs, and as a starting
/// point — production apps should provide a persistent implementation
/// (filesystem, keychain, secure enclave, …).
public final class InMemoryClientIdStore: ClientIdStore {
    private let storage: Storage

    public init() {
        self.storage = Storage()
    }

    public func load(_ hostId: HostId) async -> String? {
        await storage.load(hostId)
    }

    public func store(_ hostId: HostId, clientId: String) async {
        await storage.store(hostId, clientId: clientId)
    }

    private actor Storage {
        private var entries: [HostId: String] = [:]

        func load(_ hostId: HostId) -> String? { entries[hostId] }

        func store(_ hostId: HostId, clientId: String) {
            entries[hostId] = clientId
        }
    }
}

/// Filesystem-backed `ClientIdStore` that survives process restarts.
///
/// Stores one file per host id under a configurable directory; writes go
/// through a unique sibling temporary file created with owner-read/write
/// permissions (`0o600`) on POSIX platforms before any bytes are written,
/// then atomically renamed into place so the persisted ids are never
/// world-readable. Per-store mutations are serialised through an internal
/// actor so concurrent `load`/`store` calls from different hosts don't race
/// on the directory's contents.
///
/// **iOS Keychain note:** for the highest-security profile on Apple
/// platforms, wrap a Keychain-backed implementation of `ClientIdStore`
/// in your app (the SDK doesn't ship one to keep this product
/// dependency-free across SwiftPM-supported platforms). `FileClientIdStore`
/// is a reasonable default for desktops, command-line tools, and
/// development builds; it provides persistence without coupling
/// `AgentHostProtocolClient` to `Security.framework`.
///
/// The directory is created on first write if it doesn't already exist.
/// Filenames are derived from each host id via a percent-encoding helper
/// so arbitrary `HostId` strings (including `:`, `/`, etc.) map to safe
/// filesystem paths.
public final class FileClientIdStore: ClientIdStore {
    private let storage: Storage

    /// Build a store rooted at `directory`. The directory will be created
    /// when needed; the caller is responsible for picking a location that
    /// the process can write to (e.g. `Application Support` on Apple
    /// platforms, `XDG_DATA_HOME` / `~/.local/share` on Linux).
    public convenience init(directory: URL) {
        self.init(directory: directory, tempFileReadyForWrite: nil)
    }

    internal init(
        directory: URL,
        tempFileReadyForWrite: (@Sendable (URL) -> Void)?
    ) {
        self.storage = Storage(
            directory: directory,
            tempFileReadyForWrite: tempFileReadyForWrite
        )
    }

    public func load(_ hostId: HostId) async -> String? {
        await storage.load(hostId)
    }

    public func store(_ hostId: HostId, clientId: String) async {
        await storage.store(hostId, clientId: clientId)
    }

    private actor Storage {
        private let directory: URL
        private let fm = FileManager.default
        private let tempFileReadyForWrite: (@Sendable (URL) -> Void)?

        init(
            directory: URL,
            tempFileReadyForWrite: (@Sendable (URL) -> Void)? = nil
        ) {
            self.directory = directory
            self.tempFileReadyForWrite = tempFileReadyForWrite
        }

        func load(_ hostId: HostId) -> String? {
            let url = fileURL(for: hostId)
            guard let data = try? Data(contentsOf: url),
                  let text = String(data: data, encoding: .utf8)
            else {
                return nil
            }
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }

        func store(_ hostId: HostId, clientId: String) {
            ensureDirectory()
            let url = fileURL(for: hostId)
            guard let data = clientId.data(using: .utf8) else { return }
            do {
                try atomicWrite(data, to: url)
            } catch {
                #if DEBUG
                print("[FileClientIdStore] failed to persist id for \(hostId): \(error)")
                #endif
            }
        }

        private func atomicWrite(_ data: Data, to url: URL) throws {
            #if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
            let tempURL = directory.appendingPathComponent(".\(UUID().uuidString).tmp")
            let fd = open(tempURL.path, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, mode_t(0o600))
            guard fd >= 0 else {
                throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
            }

            var closed = false
            do {
                tempFileReadyForWrite?(tempURL)
                try data.withUnsafeBytes { rawBuffer in
                    guard let base = rawBuffer.baseAddress else { return }
                    var written = 0
                    while written < rawBuffer.count {
                        let n = write(fd, base.advanced(by: written), rawBuffer.count - written)
                        if n < 0 {
                            if errno == EINTR { continue }
                            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
                        }
                        written += n
                    }
                }
                if close(fd) != 0 {
                    closed = true
                    throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
                }
                closed = true
                if rename(tempURL.path, url.path) != 0 {
                    throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
                }
            } catch {
                if !closed {
                    _ = close(fd)
                }
                _ = unlink(tempURL.path)
                throw error
            }
            #else
            try data.write(to: url, options: [.atomic])
            try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
            #endif
        }

        private func ensureDirectory() {
            if !fm.fileExists(atPath: directory.path) {
                try? fm.createDirectory(
                    at: directory,
                    withIntermediateDirectories: true,
                    attributes: [.posixPermissions: 0o700]
                )
                // Best-effort restrict the directory too in case umask or
                // intermediate creation left broader permissions.
                try? fm.setAttributes(
                    [.posixPermissions: 0o700],
                    ofItemAtPath: directory.path
                )
            }
        }

        private func fileURL(for hostId: HostId) -> URL {
            let safe = Self.encode(hostId)
            return directory.appendingPathComponent("\(safe).clientid")
        }

        /// Percent-encode characters that aren't safe in filesystem
        /// paths, including the URL path separator and any control
        /// characters. The reverse direction isn't needed because we
        /// only read files we wrote, by the same key.
        static func encode(_ hostId: HostId) -> String {
            var allowed = CharacterSet.alphanumerics
            allowed.insert(charactersIn: "-._~")
            return hostId.value.addingPercentEncoding(withAllowedCharacters: allowed) ?? hostId.value
        }
    }
}
