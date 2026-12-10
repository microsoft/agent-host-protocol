// Generated from types/*.ts — do not edit

import Foundation

// MARK: - Command Enums

/// Discriminant for reconnect result types.
public enum ReconnectResultType: String, Codable, Sendable {
    case replay = "replay"
    case snapshot = "snapshot"
}

/// How a new chat uses its source chat and turn.
public enum ChatSourceKind: Codable, Sendable, Equatable {
    /// Copy source history through the referenced turn into the new chat.
    case fork
    /// Supply source context without copying it into the new chat's visible history.
    case sideChat
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "fork": self = .fork
        case "sideChat": self = .sideChat
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .fork: try container.encode("fork")
        case .sideChat: try container.encode("sideChat")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Destination kind for an atomic chat move.
public enum ChatMoveDestinationKind: Codable, Sendable, Equatable {
    /// Move the source chat subtree into an existing session.
    case session
    /// Move the source chat subtree into a newly allocated session.
    case newSession
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "session": self = .session
        case "newSession": self = .newSession
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .session: try container.encode("session")
        case .newSession: try container.encode("newSession")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Native filesystem path grammar used by a host environment.
public enum PathStyle: String, Codable, Sendable {
    case posix = "posix"
    case windows = "windows"
}

/// Encoding of fetched content data.
public enum ContentEncoding: String, Codable, Sendable {
    case base64 = "base64"
    case utf8 = "utf-8"
}

/// The kind of completion items being requested.
public enum CompletionItemKind: Codable, Sendable, Equatable {
    /// Completions for the text of a {@link Message} the user is composing.
    /// Each returned item carries an attachment that gets associated with the
    /// message when accepted.
    case userMessage
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "userMessage": self = .userMessage
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .userMessage: try container.encode("userMessage")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Discriminant for {@link ResourceResolveResult.type}.
public enum ResourceType: Codable, Sendable, Equatable {
    case file
    case directory
    case symlink
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "file": self = .file
        case "directory": self = .directory
        case "symlink": self = .symlink
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .file: try container.encode("file")
        case .directory: try container.encode("directory")
        case .symlink: try container.encode("symlink")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// How {@link ResourceWriteParams.data} is placed within the target file.
///
/// Each mode interprets {@link ResourceWriteParams.position} differently:
///
/// - `truncate` (default): rooted at the **start** of the file. The file is
/// truncated at `position` (0 by default) and `data` is written from that
/// offset, so the resulting file is `existing[0..position] + data`. With
/// `position` omitted this is a full overwrite.
/// - `append`: rooted at the **end** of the file. `position` counts bytes
/// backwards from EOF, so `position: 0` (the default) writes at EOF —
/// POSIX append — and `position: 5` inserts `data` 5 bytes before the
/// current EOF, shifting those trailing 5 bytes after the inserted region.
/// The server MUST evaluate the effective EOF and write atomically with
/// respect to other appenders so concurrent `append` writes do not
/// clobber each other.
/// - `insert`: rooted at the **start** of the file. `position` (0 by default)
/// is the byte offset at which `data` is spliced in; bytes at or after
/// `position` are shifted right by `data.length`. `insert` always grows
/// the file — use `truncate` to overwrite bytes in place.
public enum ResourceWriteMode: String, Codable, Sendable {
    case truncate = "truncate"
    case append = "append"
    case insert = "insert"
}

/// Identifies the consumer of an authentication token.
public enum AuthenticateTargetKind: Codable, Sendable, Equatable {
    case mcpServer
    /// A {@link ModelSourceAuthenticateTarget}.
    case modelSource
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "mcpServer": self = .mcpServer
        case "modelSource": self = .modelSource
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .mcpServer: try container.encode("mcpServer")
        case .modelSource: try container.encode("modelSource")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Severity of a finding reported by {@link ValidateAutomationParams | `validateAutomation`}.
public enum AutomationProblemSeverity: Codable, Sendable, Equatable {
    /// The host would reject the definition on create or update.
    case error
    /// The host would accept the definition, but the user should be informed.
    case warning
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "error": self = .error
        case "warning": self = .warning
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .error: try container.encode("error")
        case .warning: try container.encode("warning")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Whether the model may, must, or must not call a tool.
///
/// Stability: 1.0 - Early development.
public enum ModelToolMode: Codable, Sendable, Equatable {
    /// The model decides whether to call a tool.
    case auto
    /// The model MUST call a tool. Needs at least one tool. A host that can't
    /// make the model call a tool rejects this mode with `InvalidParams`, and
    /// never treats it as `auto`.
    case required
    /// The model doesn't call tools, even though `tools` describes them.
    case none
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "auto": self = .auto
        case "required": self = .required
        case "none": self = .none
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .auto: try container.encode("auto")
        case .required: try container.encode("required")
        case .none: try container.encode("none")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Discriminant for {@link ModelRequester}.
///
/// Stability: 1.0 - Early development.
public enum ModelRequesterKind: Codable, Sendable, Equatable {
    /// A feature of the client itself.
    case client
    /// An extension or plugin running in the client.
    case `extension`
    /// An MCP server the client runs, asking for sampling.
    case mcpServer
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "client": self = .client
        case "extension": self = .`extension`
        case "mcpServer": self = .mcpServer
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .client: try container.encode("client")
        case .`extension`: try container.encode("extension")
        case .mcpServer: try container.encode("mcpServer")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

// MARK: - Command Types

/// Copies source history through a completed turn into the new chat.
public struct ForkChatSource: Codable, Sendable, Equatable {
    /// Discriminant
    public var kind: ChatSourceKind { .fork }
    /// URI of the existing source chat.
    public var chat: URI
    /// Completed turn identifier in the source chat.
    ///
    /// Content through this turn is copied into the new chat's visible `turns`.
    public var turnId: String

    private enum CodingKeys: String, CodingKey {
        case kind
        case chat
        case turnId
    }

    public init(
        chat: URI,
        turnId: String
    ) {
        self.chat = chat
        self.turnId = turnId
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(ChatSourceKind.self, forKey: .kind)
        guard kind == .fork else {
            throw DecodingError.dataCorruptedError(forKey: .kind, in: container, debugDescription: "Expected ForkChatSource kind fork")
        }
        self.chat = try container.decode(URI.self, forKey: .chat)
        self.turnId = try container.decode(String.self, forKey: .turnId)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(ChatSourceKind.fork, forKey: .kind)
        try container.encode(chat, forKey: .chat)
        try container.encode(turnId, forKey: .turnId)
    }
}

/// Supplies source context to a new side chat without copying it into the side
/// chat's visible history.
public struct SideChatSource: Codable, Sendable, Equatable {
    /// Discriminant
    public var kind: ChatSourceKind { .sideChat }
    /// URI of the existing source chat.
    public var chat: URI
    /// Stable source-turn identifier in the source chat.
    ///
    /// Hosts resolve this id against the source chat's current `activeTurn` or its
    /// retained `turns` when accepting `createChat`. If it names the current
    /// active turn, the host snapshots the source chat's retained history plus
    /// that turn's current user message and any partial assistant response already
    /// available. Once that turn later becomes historical, it is still referenced
    /// by this same identifier.
    public var turnId: String
    /// Optional immutable selected-text snapshot to carry into the created side
    /// chat's origin.
    public var selection: SideChatSelection?

    private enum CodingKeys: String, CodingKey {
        case kind
        case chat
        case turnId
        case selection
    }

    public init(
        chat: URI,
        turnId: String,
        selection: SideChatSelection? = nil
    ) {
        self.chat = chat
        self.turnId = turnId
        self.selection = selection
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(ChatSourceKind.self, forKey: .kind)
        guard kind == .sideChat else {
            throw DecodingError.dataCorruptedError(forKey: .kind, in: container, debugDescription: "Expected SideChatSource kind sideChat")
        }
        self.chat = try container.decode(URI.self, forKey: .chat)
        self.turnId = try container.decode(String.self, forKey: .turnId)
        self.selection = try container.decodeIfPresent(SideChatSelection.self, forKey: .selection)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(ChatSourceKind.sideChat, forKey: .kind)
        try container.encode(chat, forKey: .chat)
        try container.encode(turnId, forKey: .turnId)
        try container.encodeIfPresent(selection, forKey: .selection)
    }
}

/// Opens a TCP connection from the host to a destination on the host's network.
///
/// The client chooses the channel URI. This command does not subscribe: after it
/// succeeds, the client subscribes to the channel with windowed delivery. The
/// host MUST NOT send data for the channel before that subscription, and MUST
/// limit how much destination data it buffers and how long it keeps a
/// connection that is never subscribed to.
///
/// The client MUST NOT send this command unless `InitializeResult.tcpConnections`
/// is present. If the channel URI is already in use, the host returns
/// `AlreadyExists` and MUST NOT replace the existing connection. If the host
/// cannot open the connection, it returns `TcpConnectionOpenFailed`.
///
/// Stability: 1.0 - Early development.
public struct CreateTcpConnectionParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// A DNS name or IP address, resolved on the host's network. Not a URL.
    public var host: String
    /// The destination port.
    public var port: Int

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case host
        case port
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        host: String,
        port: Int
    ) {
        self.channel = channel
        self.meta = meta
        self.host = host
        self.port = port
    }
}

/// Result of the `createTcpConnection` command.
///
/// An empty object on success.
///
/// Stability: 1.0 - Early development.
public struct CreateTcpConnectionResult: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct InitializeParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Protocol versions the client is willing to speak, ordered from most
    /// preferred to least preferred. Each entry is a [SemVer](https://semver.org)
    /// `MAJOR.MINOR.PATCH` string (e.g. `"0.1.0"`).
    ///
    /// The server selects the highest offered SemVer within its supported
    /// caret-compatible ranges and returns that exact entry as
    /// `InitializeResult.protocolVersion`.
    /// If the server cannot speak any of the offered versions, it MUST return
    /// error code `-32005` (`UnsupportedProtocolVersion`) with required
    /// `UnsupportedProtocolVersionErrorData` containing `supportedVersions`.
    public var protocolVersions: [String]
    /// Unique client identifier
    public var clientId: String
    /// Optional identity of the client implementation (name and version).
    /// Informational only — see {@link Implementation} for how it may and may not
    /// be used. Distinct from {@link InitializeParams.clientId | `clientId`},
    /// which is an opaque per-connection identifier used for reconnection, not a
    /// human-readable implementation name.
    public var clientInfo: Implementation?
    /// URIs to subscribe to during handshake
    public var initialSubscriptions: [String]?
    /// IETF BCP 47 language tag indicating the client's preferred locale
    /// (e.g. `"en-US"`, `"ja"`). The server SHOULD use this to localise
    /// user-facing strings such as confirmation option labels.
    public var locale: String?
    /// Optional client capability declarations.
    ///
    /// Servers SHOULD only advertise features whose corresponding client
    /// capability is set here. Absent means "not declared" — the server
    /// MUST assume the client does not support the feature.
    public var capabilities: ClientCapabilities?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case protocolVersions
        case clientId
        case clientInfo
        case initialSubscriptions
        case locale
        case capabilities
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        protocolVersions: [String],
        clientId: String,
        clientInfo: Implementation? = nil,
        initialSubscriptions: [String]? = nil,
        locale: String? = nil,
        capabilities: ClientCapabilities? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.protocolVersions = protocolVersions
        self.clientId = clientId
        self.clientInfo = clientInfo
        self.initialSubscriptions = initialSubscriptions
        self.locale = locale
        self.capabilities = capabilities
    }
}

public struct HostEnvironment: Codable, Sendable, Equatable {
    /// Authoritative native path grammar for resources in this environment.
    ///
    /// Clients parsing or formatting native paths MUST use this field instead of
    /// inferring path semantics from their local environment.
    public var pathStyle: PathStyle?

    public init(
        pathStyle: PathStyle? = nil
    ) {
        self.pathStyle = pathStyle
    }
}

public struct InitializeResult: Codable, Sendable, Equatable {
    /// Protocol version selected by the server. MUST be one of the entries in
    /// `InitializeParams.protocolVersions`. Formatted as a [SemVer](https://semver.org)
    /// `MAJOR.MINOR.PATCH` string (e.g. `"0.1.0"`).
    public var protocolVersion: String
    /// Current server sequence number
    public var serverSeq: Int
    /// Optional identity of the server implementation (name and version).
    /// Informational only — see {@link Implementation} for how it may and may not
    /// be used. Whereas {@link InitializeResult.protocolVersion | `protocolVersion`}
    /// identifies the negotiated protocol, `serverInfo` identifies the host
    /// software behind it.
    public var serverInfo: Implementation?
    /// Optional implementation-specific extension metadata advertised by the host.
    ///
    /// Hosts and clients MAY agree on namespaced keys for capabilities that are not
    /// part of the standardized protocol. Clients MUST ignore keys they do not
    /// understand. Capabilities needed for interoperable behavior SHOULD use typed
    /// fields on {@link InitializeResult} instead.
    public var meta: [String: AnyCodable]?
    /// Snapshots for each `initialSubscriptions` URI. The server MAY leave out a
    /// channel whose state has no fields ({@link EmptyState}).
    public var snapshots: [Snapshot]
    /// Default execution environment exposed by this host connection.
    ///
    /// Absence means no environment metadata is available.
    public var environment: HostEnvironment?
    /// Suggested default directory for remote filesystem browsing
    public var defaultDirectory: String?
    /// Characters that, when typed in a {@link Message} input, SHOULD cause
    /// the client to issue a `completions` request with
    /// {@link CompletionItemKind.UserMessage}. Typically includes characters like
    /// `'@'` or `'/'`.
    public var completionTriggerCharacters: [String]?
    /// Prefix that the host recognizes at the start of a user {@link Message.text}
    /// as a shorthand for executing the remainder as a terminal command. Currently
    /// the standardized convention is `"!"`; absence means the host does not
    /// support command prefixes.
    public var terminalCommandPrefix: String?
    /// OTLP telemetry channels the host emits, if any. Each populated field is
    /// either a literal `ahp-otlp:` channel URI or an RFC 6570 URI template a
    /// client expands before subscribing (currently only the `logs` channel
    /// defines a template variable, `{level}`, for subscriber-side severity
    /// filtering). Clients MAY ignore signals they cannot process.
    public var telemetry: TelemetryCapabilities?
    /// Host-owned automation support. Presence means clients may subscribe to
    /// `ahp-automations://` for {@link AutomationState}; absence means the
    /// host does not expose an automation catalogue or automation commands.
    public var automations: AutomationCapabilities?
    /// Present when the host supports `createTcpConnection`, which opens a TCP
    /// connection on the host's network for the client to forward.
    ///
    /// Stability: 1.0 - Early development.
    public var tcpConnections: TcpConnectionsCapability?
    /// Present when the host supports `createSearch`, which searches files,
    /// sessions, and chats and streams the results on an `ahp-search:` channel.
    ///
    /// Stability: 1.0 - Early development.
    public var search: SearchCapability?
    /// Present when chats in one session may be backed by different agent
    /// providers (see {@link CreateChatParams.provider} and
    /// {@link ChatState.provider}).
    /// Clients MUST NOT send `CreateChatParams.provider` without it.
    ///
    /// Stability: 1.0 - Early development.
    public var multipleChatProviders: MultipleChatProvidersCapability?

    enum CodingKeys: String, CodingKey {
        case protocolVersion
        case serverSeq
        case serverInfo
        case meta = "_meta"
        case snapshots
        case environment
        case defaultDirectory
        case completionTriggerCharacters
        case terminalCommandPrefix
        case telemetry
        case automations
        case tcpConnections
        case search
        case multipleChatProviders
    }

    public init(
        protocolVersion: String,
        serverSeq: Int,
        serverInfo: Implementation? = nil,
        meta: [String: AnyCodable]? = nil,
        snapshots: [Snapshot],
        environment: HostEnvironment? = nil,
        defaultDirectory: String? = nil,
        completionTriggerCharacters: [String]? = nil,
        terminalCommandPrefix: String? = nil,
        telemetry: TelemetryCapabilities? = nil,
        automations: AutomationCapabilities? = nil,
        tcpConnections: TcpConnectionsCapability? = nil,
        search: SearchCapability? = nil,
        multipleChatProviders: MultipleChatProvidersCapability? = nil
    ) {
        self.protocolVersion = protocolVersion
        self.serverSeq = serverSeq
        self.serverInfo = serverInfo
        self.meta = meta
        self.snapshots = snapshots
        self.environment = environment
        self.defaultDirectory = defaultDirectory
        self.completionTriggerCharacters = completionTriggerCharacters
        self.terminalCommandPrefix = terminalCommandPrefix
        self.telemetry = telemetry
        self.automations = automations
        self.tcpConnections = tcpConnections
        self.search = search
        self.multipleChatProviders = multipleChatProviders
    }
}

public struct PingParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil
    ) {
        self.channel = channel
        self.meta = meta
    }
}

public struct ClientCapabilities: Codable, Sendable, Equatable {
    /// Client can render
    /// [MCP Apps](https://github.com/modelcontextprotocol/ext-apps) — i.e.
    /// it can host the View sandbox, run the `ui/*` protocol against it,
    /// and forward `mcp://`-channel traffic on the App's behalf.
    ///
    /// Hosts SHOULD only populate
    /// {@link McpServerCustomization.mcpApp | `McpServerCustomization.mcpApp`}
    /// (and expose the corresponding
    /// {@link McpServerCustomization.channel | `mcp://` channel}) when this
    /// capability is declared. Clients that omit it MUST treat
    /// App-bearing tool calls as ordinary MCP tool calls.
    public var mcpApps: [String: AnyCodable]?
    /// Client understands {@link DeferredTurn} entries in
    /// {@link ChatState.turns | `ChatState.turns`} and can request their responses with
    /// {@link FetchDeferredTurnsParams | `fetchDeferredTurns`}.
    ///
    /// Hosts MAY then defer any completed turn they send this client. Hosts
    /// MUST NOT send deferred turns to clients that omit this capability.
    ///
    /// Stability: 1.0 - Early development.
    public var deferredTurns: DeferredTurnsCapability?
    /// Client understands repository-scoped changesets. It reads
    /// {@link SessionState.repositories} and {@link ChatState.repositories}, and
    /// expands the `{repositoryId}` variable of a {@link Changeset.uriTemplate}.
    ///
    /// Hosts MUST NOT advertise templates with this variable to clients that
    /// omit this capability. Those clients keep receiving static `branch` and
    /// `uncommitted` changesets. A client that declares it, connected to a host
    /// that doesn't list `repositories`, uses the static changesets too.
    ///
    /// Stability: 1.0 - Early development.
    public var repositoryChangesets: RepositoryChangesetsCapability?

    public init(
        mcpApps: [String: AnyCodable]? = nil,
        deferredTurns: DeferredTurnsCapability? = nil,
        repositoryChangesets: RepositoryChangesetsCapability? = nil
    ) {
        self.mcpApps = mcpApps
        self.deferredTurns = deferredTurns
        self.repositoryChangesets = repositoryChangesets
    }
}

public struct AutomationCapabilities: Codable, Sendable, Equatable {
    /// Present when clients may dispatch {@link AutomationCreateRequestedAction}.
    public var create: AutomationCreateCapability?
    /// Present when definitions may contain {@link AutomationScheduleTrigger | schedule triggers}.
    public var schedules: AutomationScheduleCapabilities?
    /// Present when definitions may contain {@link AutomationOneTimeTrigger | one-time triggers}.
    public var oneTime: AutomationOneTimeCapability?
    /// Present when clients may request cancellation of `pending` or `running`
    /// automation runs.
    public var runCancellation: AutomationRunCancellationCapability?
    /// Maximum terminal entries retained in {@link AutomationEntry.runs}. Active
    /// runs are not counted toward the limit. Absence means the retention limit is
    /// implementation-defined.
    public var runHistoryLimit: Int?
    /// Present when {@link AutomationSessionTemplate.customizations} may contain
    /// client plugins for the host to capture.
    public var customizations: AutomationCustomizationsCapability?
    /// Present when definitions may set {@link AutomationDefinition.target}.
    /// Absence means each run creates a session.
    public var targets: AutomationTargetsCapabilities?
    /// Present when the host supports {@link ValidateAutomationParams | `validateAutomation`}
    /// for side-effect-free validation and normalization of prospective automation definitions.
    public var validate: AutomationValidateCapability?

    public init(
        create: AutomationCreateCapability? = nil,
        schedules: AutomationScheduleCapabilities? = nil,
        oneTime: AutomationOneTimeCapability? = nil,
        runCancellation: AutomationRunCancellationCapability? = nil,
        runHistoryLimit: Int? = nil,
        customizations: AutomationCustomizationsCapability? = nil,
        targets: AutomationTargetsCapabilities? = nil,
        validate: AutomationValidateCapability? = nil
    ) {
        self.create = create
        self.schedules = schedules
        self.oneTime = oneTime
        self.runCancellation = runCancellation
        self.runHistoryLimit = runHistoryLimit
        self.customizations = customizations
        self.targets = targets
        self.validate = validate
    }
}

public struct AutomationCreateCapability: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct AutomationValidateCapability: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct AutomationScheduleCapabilities: Codable, Sendable, Equatable {
    /// Smallest permitted interval between consecutive occurrences produced by
    /// {@link AutomationSchedule.expression}. Omission means no restriction beyond
    /// the cron format's one-minute resolution.
    public var minIntervalMinutes: Int?

    public init(
        minIntervalMinutes: Int? = nil
    ) {
        self.minIntervalMinutes = minIntervalMinutes
    }
}

public struct AutomationRunCancellationCapability: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct AutomationCustomizationsCapability: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct AutomationTargetsCapabilities: Codable, Sendable, Equatable {
    /// Present when {@link AutomationDefinition.target} may be an
    /// {@link AutomationPreviousSessionTarget}. Clients SHOULD NOT author that
    /// target when this is absent.
    public var previousSession: AutomationPreviousSessionTargetCapability?
    /// Present when {@link AutomationDefinition.target} may be an
    /// {@link AutomationChatTarget}. Clients SHOULD NOT author that target when
    /// this is absent.
    public var chat: AutomationChatTargetCapability?

    public init(
        previousSession: AutomationPreviousSessionTargetCapability? = nil,
        chat: AutomationChatTargetCapability? = nil
    ) {
        self.previousSession = previousSession
        self.chat = chat
    }
}

public struct AutomationPreviousSessionTargetCapability: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct AutomationChatTargetCapability: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct AutomationOneTimeCapability: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

/// Presence capability for {@link InitializeResult.multipleChatProviders}.
///
/// Stability: 1.0 - Early development.
public struct MultipleChatProvidersCapability: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

/// Presence-only client capability for {@link ClientCapabilities.deferredTurns}.
///
/// Stability: 1.0 - Early development.
public struct DeferredTurnsCapability: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

/// Presence-only client capability for
/// {@link ClientCapabilities.repositoryChangesets}.
///
/// Stability: 1.0 - Early development.
public struct RepositoryChangesetsCapability: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct Implementation: Codable, Sendable, Equatable {
    /// Implementation name, e.g. a product or package identifier.
    public var name: String
    /// Implementation version. A [SemVer](https://semver.org) string is
    /// recommended but not required.
    public var version: String?
    /// Optional human-readable display name.
    public var title: String?

    public init(
        name: String,
        version: String? = nil,
        title: String? = nil
    ) {
        self.name = name
        self.version = version
        self.title = title
    }
}

public struct ReconnectParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Client identifier from the original connection
    public var clientId: String
    /// Last `serverSeq` the client received
    public var lastSeenServerSeq: Int
    /// URIs the client was subscribed to
    public var subscriptions: [String]
    /// Windowed subscriptions that the client wants to keep. Each channel MUST
    /// also be in `subscriptions` and MUST appear only once. These subscriptions
    /// are not included in the result's `actions` or `snapshots`.
    ///
    /// Stability: 1.0 - Early development.
    public var windows: ChannelDeliveryResumeOptions?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case clientId
        case lastSeenServerSeq
        case subscriptions
        case windows
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        clientId: String,
        lastSeenServerSeq: Int,
        subscriptions: [String],
        windows: ChannelDeliveryResumeOptions? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.clientId = clientId
        self.lastSeenServerSeq = lastSeenServerSeq
        self.subscriptions = subscriptions
        self.windows = windows
    }
}

public struct ReconnectReplayResult: Codable, Sendable, Equatable {
    /// Discriminant
    public var type: ReconnectResultType
    /// Missed action envelopes since `lastSeenServerSeq`
    public var actions: [ActionEnvelope]
    /// URIs from `ReconnectParams.subscriptions` that the server cannot resume.
    /// This includes resources that no longer exist (e.g. disposed sessions or
    /// terminals) as well as resources the client is no longer permitted to
    /// observe. Clients SHOULD drop these from their local subscription set.
    public var missing: [String]
    /// Windowed subscriptions that the server kept. Their data is sent separately.
    /// The server MUST omit this field unless the request contained `windows`,
    /// and MUST list only channels from the request.
    ///
    /// Stability: 1.0 - Early development.
    public var windows: ChannelDeliveryResumeResult?

    public init(
        type: ReconnectResultType,
        actions: [ActionEnvelope],
        missing: [String],
        windows: ChannelDeliveryResumeResult? = nil
    ) {
        self.type = type
        self.actions = actions
        self.missing = missing
        self.windows = windows
    }
}

public struct ReconnectSnapshotResult: Codable, Sendable, Equatable {
    /// Discriminant
    public var type: ReconnectResultType
    /// Fresh snapshots for each resumed ordinary subscription. Windowed
    /// subscriptions are not included; they recover through their own data
    /// messages, as described by `windows`. The server MAY leave out a channel
    /// whose state has no fields ({@link EmptyState}).
    public var snapshots: [Snapshot]
    /// Windowed subscriptions that the server kept. Each one has its own
    /// `recovery` value, which does not depend on this result's type. The server
    /// MUST omit this field unless the request contained `windows`, and MUST list
    /// only channels from the request.
    ///
    /// Stability: 1.0 - Early development.
    public var windows: ChannelDeliveryResumeResult?

    public init(
        type: ReconnectResultType,
        snapshots: [Snapshot],
        windows: ChannelDeliveryResumeResult? = nil
    ) {
        self.type = type
        self.snapshots = snapshots
        self.windows = windows
    }
}

/// One windowed subscription that the client wants to keep after reconnection.
///
/// Stability: 1.0 - Early development.
public struct ChannelDeliveryResumeParams: Codable, Sendable, Equatable {
    /// The URI of the windowed subscription.
    public var channel: String
    /// The client's offer of limits for the new connection, as in `subscribe`.
    /// The subscription's counters start at zero on the new connection.
    public var flowControl: SubscriptionFlowControlOptions
    /// The `serverSeq` of the last action or observed state that the client
    /// applied, or kept for processing, on this channel. Parsing an action is not enough. Required for
    /// replay recovery; absent for channels that resume only with new data.
    public var lastAppliedServerSeq: Int?

    public init(
        channel: String,
        flowControl: SubscriptionFlowControlOptions,
        lastAppliedServerSeq: Int? = nil
    ) {
        self.channel = channel
        self.flowControl = flowControl
        self.lastAppliedServerSeq = lastAppliedServerSeq
    }
}

/// Windowed subscriptions that the client wants to keep after reconnection.
///
/// Stability: 1.0 - Early development.
public struct ChannelDeliveryResumeOptions: Codable, Sendable, Equatable {
    public var items: [ChannelDeliveryResumeParams]

    public init(
        items: [ChannelDeliveryResumeParams]
    ) {
        self.items = items
    }
}

/// Windowed subscriptions that the server kept after reconnection.
///
/// A requested channel that is not listed was not kept. For each kept
/// subscription, both peers start their counters at zero on the new connection,
/// and credit counts only data received on that connection. Sequence numbers
/// decide what is sent again.
///
/// Stability: 1.0 - Early development.
public struct ChannelDeliveryResumeResult: Codable, Sendable, Equatable {
    public var items: [ResumedChannelSubscription]

    public init(
        items: [ResumedChannelSubscription]
    ) {
        self.items = items
    }
}

/// A client's offer of windowed delivery.
///
/// Stability: 1.0 - Early development.
public struct SubscriptionFlowControlOptions: Codable, Sendable, Equatable {
    /// The largest limits that the client accepts for data that it receives. The
    /// server MAY accept lower values, and MUST NOT accept higher values.
    public var receive: ChannelReceiveLimits

    public init(
        receive: ChannelReceiveLimits
    ) {
        self.receive = receive
    }
}

public struct SubscribeParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Asks the server to limit how long it holds updates. If absent, the server
    /// uses its default behavior.
    public var delivery: SubscriptionDeliveryOptions?
    /// Asks for a smaller snapshot. A server that does not support the requested
    /// view ignores it. Clients MUST accept more state than they requested.
    public var view: SubscribeView?
    /// Offers windowed delivery for this subscription. The server accepts by
    /// returning `flowControl` in the result. If the result does not contain
    /// `flowControl`, the subscription uses ordinary delivery.
    ///
    /// Stability: 1.0 - Early development.
    public var flowControl: SubscriptionFlowControlOptions?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case delivery
        case view
        case flowControl
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        delivery: SubscriptionDeliveryOptions? = nil,
        view: SubscribeView? = nil,
        flowControl: SubscriptionFlowControlOptions? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.delivery = delivery
        self.view = view
        self.flowControl = flowControl
    }
}

public struct SubscribeView: Codable, Sendable, Equatable {
    /// Advisory number of most-recent completed turns to expose in a chat
    /// snapshot.
    ///
    /// Servers MAY return more or fewer turns than requested. When omitted, the
    /// host MUST return all retained turns. When older turns remain available, the
    /// returned {@link ChatState} carries `turnsNextCursor`; clients pass that
    /// cursor to `fetchTurns` to ask the host to page more turns into the chat
    /// state.
    ///
    /// Clients that declare
    /// {@link ClientCapabilities.deferredTurns | `deferredTurns`} SHOULD omit this
    /// field and read history through deferred turns instead.
    ///
    /// Stability: 3 - Legacy.
    public var turns: Int?

    public init(
        turns: Int? = nil
    ) {
        self.turns = turns
    }
}

public struct SubscriptionDeliveryOptions: Codable, Sendable, Equatable {
    /// The longest time, in milliseconds, that the server should hold updates for
    /// this subscription in order to combine them. The server MUST NOT combine
    /// updates unless the combined update produces the same state and the client
    /// still receives every event that the channel requires. A value of `0` asks
    /// the server not to delay updates.
    public var maxLatencyMs: Int?

    public init(
        maxLatencyMs: Int? = nil
    ) {
        self.maxLatencyMs = maxLatencyMs
    }
}

public struct SubscribeResult: Codable, Sendable, Equatable {
    /// Snapshot of the subscribed channel's state. Present with ordinary delivery,
    /// except that the server MAY omit it for a channel whose state has no fields
    /// ({@link EmptyState}). With windowed delivery, the snapshot is sent in a
    /// `channel/snapshot` notification instead.
    public var snapshot: Snapshot?
    /// The limits that the server accepted for windowed delivery. The server sends
    /// this result before any data message for the subscription. The client MUST be
    /// ready to process data messages as soon as it receives this result, and can
    /// send data messages without waiting for the snapshot.
    ///
    /// Stability: 1.0 - Early development.
    public var flowControl: ChannelFlowControl?

    public init(
        snapshot: Snapshot? = nil,
        flowControl: ChannelFlowControl? = nil
    ) {
        self.snapshot = snapshot
        self.flowControl = flowControl
    }
}

public struct CreateSessionParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Agent provider ID
    public var provider: String?
    /// The working directories the session's agent is granted tool access to.
    /// A session may span multiple directories; they are equal peers except when
    /// the agent advertises a protected-primary capability. An
    /// {@link MultipleWorkingDirectoriesCapability.immutablePrimary | immutable
    /// primary} is fixed, while a
    /// {@link MultipleWorkingDirectoriesCapability.primaryReplacement | replaceable
    /// primary} is changed only with `session/workingDirectoryReplaced`.
    ///
    /// A client MUST NOT supply more than one entry unless the agent advertises
    /// {@link AgentCapabilities.multipleWorkingDirectories}; a server without that
    /// capability treats only the first entry as the session's working directory
    /// and ignores the rest. Dispatch working-directory actions to change the set
    /// after the session has started.
    public var workingDirectories: [String]?
    /// Agent-specific configuration values collected via `resolveSessionConfig`.
    /// Keys and values correspond to the schema returned by the server.
    public var config: [String: AnyCodable]?
    /// Eagerly claim an active client role for the new session.
    ///
    /// When provided, the server initializes the session with this client as an
    /// active client, equivalent to dispatching a `session/activeClientSet`
    /// action immediately after creation. The `clientId` MUST match the
    /// `clientId` the creating client supplied in `initialize`.
    public var activeClient: SessionActiveClient?
    /// Opt-in progress token. When set, the client is offering to receive
    /// `progress` notifications (see `ProgressParams`) for any long-running work
    /// the server does to bring this session up — most notably the lazy,
    /// first-use download of the provider's native SDK. The server echoes this
    /// exact token on every `progress` frame so the client can correlate it to
    /// this `createSession` call (and the UI awaiting it).
    ///
    /// The token MUST be unique across the client's active requests. The server
    /// MAY ignore it (e.g. when nothing long-running is needed), in which case no
    /// `progress` notifications are emitted.
    public var progressToken: String?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case provider
        case workingDirectories
        case config
        case activeClient
        case progressToken
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        provider: String? = nil,
        workingDirectories: [String]? = nil,
        config: [String: AnyCodable]? = nil,
        activeClient: SessionActiveClient? = nil,
        progressToken: String? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.provider = provider
        self.workingDirectories = workingDirectories
        self.config = config
        self.activeClient = activeClient
        self.progressToken = progressToken
    }
}

public struct DisposeSessionParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil
    ) {
        self.channel = channel
        self.meta = meta
    }
}

public struct CreateChatParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Chat URI (client-chosen, e.g. `ahp-chat:/<uuid>`).
    public var chat: String
    /// Optional initial message for the new chat.
    public var initialMessage: Message?
    /// Optional source chat and source turn.
    ///
    /// The source chat MUST belong to this session. Clients MUST only request
    /// `kind: "fork"` when the selected agent advertises
    /// `capabilities.multipleChats.fork`, and `kind: "sideChat"` when the
    /// selected agent advertises `capabilities.multipleChats.sideChat`. Both
    /// source forms carry a stable top-level `turnId`. Forks target completed
    /// turns. Side chats also carry a stable `turnId`, which the host resolves
    /// against the source chat's current active turn or retained history. If it
    /// resolves to the active turn, the host snapshots the currently available
    /// partial response when accepting `createChat`. When
    /// `source.kind === "sideChat"` and `source.selection` is present, the host
    /// also snapshots and preserves that exact selected text in the created chat's
    /// origin; any `responsePartId` there is provenance only, not a live range.
    public var source: ChatSource?
    /// Initial working-directory subset for this chat. Every entry MUST be
    /// present in the owning session's `workingDirectories`; the server MUST
    /// reject any entry that is not. When absent, the chat inherits the full
    /// session set. Forked chats (those whose `source.kind` is `"fork"`) inherit
    /// the source chat's `workingDirectories`; this field is ignored for forks.
    ///
    /// A client MUST NOT supply this field unless the agent advertises
    /// {@link AgentCapabilities.multipleWorkingDirectories}.
    public var workingDirectories: [String]?
    /// Client-selected initial display title for the new chat.
    public var title: String?
    /// Agent provider ID for the new chat. Absent means the session's agent
    /// provider.
    ///
    /// Requires {@link InitializeResult.multipleChatProviders}. Hosts reject with
    /// `InvalidParams` an agent provider that is not in the root state's `agents`
    /// or that does not advertise `multipleChats`. Forks and side chats
    /// (`source` present) continue the source chat's history, so they always use
    /// the source chat's agent provider: absent means that agent provider, and a
    /// different value is rejected. Agent capability checks for this request use
    /// the chat's agent provider.
    ///
    /// Stability: 1.0 - Early development.
    public var provider: String?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case chat
        case initialMessage
        case source
        case workingDirectories
        case title
        case provider
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        chat: String,
        initialMessage: Message? = nil,
        source: ChatSource? = nil,
        workingDirectories: [String]? = nil,
        title: String? = nil,
        provider: String? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.chat = chat
        self.initialMessage = initialMessage
        self.source = source
        self.workingDirectories = workingDirectories
        self.title = title
        self.provider = provider
    }
}

public struct DisposeChatParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil
    ) {
        self.channel = channel
        self.meta = meta
    }
}

/// Requests the full responses of a range of {@link DeferredTurn | deferred
/// turns} in a chat state.
///
/// The range runs from `turnId` through `endTurnId`, inclusive, in
/// {@link ChatState.turns | `ChatState.turns`} order. The command result does
/// not carry turns. Instead, before responding, the host MUST dispatch
/// `chat/turnsMaterialized` to replace every deferred turn in the range in place
/// with its full {@link MaterializedTurn}. Full turns in the range are left unchanged.
///
/// The host MUST reject the request with `InvalidParams` if `turnId` or
/// `endTurnId` is not in the chat state, or if `endTurnId` precedes `turnId`.
/// Hosts MAY also reject ranges that exceed an implementation-defined size limit
/// with `InvalidParams`.
///
/// Requires {@link ClientCapabilities.deferredTurns | `deferredTurns`}.
///
/// Stability: 1.0 - Early development.
public struct FetchDeferredTurnsParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// ID of the first turn in the range.
    public var turnId: String
    /// ID of the last turn in the range, inclusive. Omit to request only `turnId`.
    public var endTurnId: String?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case turnId
        case endTurnId
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        turnId: String,
        endTurnId: String? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.turnId = turnId
        self.endTurnId = endTurnId
    }
}

public struct FetchDeferredTurnsResult: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct ChatMoveToSessionDestination: Codable, Sendable, Equatable {
    /// Discriminant
    public var kind: ChatMoveDestinationKind
    /// Destination session URI.
    public var session: String
    /// Chat after which to place the requested chat.
    ///
    /// The anchor MUST be a different chat in the destination session. When
    /// omitted, the requested chat is placed at the beginning of the catalog.
    public var after: String?

    public init(
        kind: ChatMoveDestinationKind,
        session: String,
        after: String? = nil
    ) {
        self.kind = kind
        self.session = session
        self.after = after
    }
}

public struct ChatMoveToNewSessionDestination: Codable, Sendable, Equatable {
    /// Discriminant
    public var kind: ChatMoveDestinationKind

    public init(
        kind: ChatMoveDestinationKind
    ) {
        self.kind = kind
    }
}

public struct MoveChatParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Atomic move destination.
    public var destination: ChatMoveDestination

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case destination
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        destination: ChatMoveDestination
    ) {
        self.channel = channel
        self.meta = meta
        self.destination = destination
    }
}

public struct MoveChatResult: Codable, Sendable, Equatable {
    /// Authoritative owning session URI after the move.
    public var session: String

    public init(
        session: String
    ) {
        self.session = session
    }
}

public struct ListSessionsParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Maximum number of entries to return in this page. The server SHOULD respect
    /// this bound but MAY return fewer entries and MAY impose its own upper cap.
    /// Omit to let the server choose the page size.
    public var limit: Int?
    /// Opaque pagination cursor from a previous {@link PaginatedResult.nextCursor}.
    /// Omit to fetch the first page. Cursors are server-defined and MUST be treated
    /// as opaque — do not parse, modify, or persist them across connections. An
    /// unrecognised cursor SHOULD be rejected with an `InvalidParams` error.
    public var cursor: String?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case limit
        case cursor
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        limit: Int? = nil,
        cursor: String? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.limit = limit
        self.cursor = cursor
    }
}

public struct ListSessionsResult: Codable, Sendable, Equatable {
    /// Opaque cursor for the next page. Present when more entries exist beyond the
    /// returned page; absent signals the end of the collection. Pass it back as
    /// {@link PaginatedParams.cursor} to fetch the following page.
    public var nextCursor: String?
    /// The list of session summaries. The server SHOULD order them
    /// most-recently-modified first.
    public var items: [SessionSummary]

    public init(
        nextCursor: String? = nil,
        items: [SessionSummary]
    ) {
        self.nextCursor = nextCursor
        self.items = items
    }
}

public struct ResourceReadParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Content URI to read, such as one from a `ContentRef`
    public var uri: String
    /// Preferred encoding for the returned data (default: server-chosen)
    public var encoding: ContentEncoding?
    /// Byte offset to start reading at. Defaults to `0`. A receiver that does
    /// not honor byte ranges ignores it and returns the whole resource.
    public var position: Int?
    /// Maximum number of bytes to return from {@link position}. Defaults to the
    /// rest of the resource. A receiver that does not honor byte ranges ignores
    /// it and returns the whole resource.
    public var length: Int?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case uri
        case encoding
        case position
        case length
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        uri: String,
        encoding: ContentEncoding? = nil,
        position: Int? = nil,
        length: Int? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.uri = uri
        self.encoding = encoding
        self.position = position
        self.length = length
    }
}

public struct ResourceReadResult: Codable, Sendable, Equatable {
    /// Content encoded as a string
    public var data: String
    /// How `data` is encoded
    public var encoding: ContentEncoding
    /// Content type (e.g. `"image/png"`, `"text/plain"`)
    public var contentType: String?
    /// Total size of the resource in bytes. Present if and only if the receiver
    /// honored the byte range in {@link ResourceReadParams.position} and
    /// {@link ResourceReadParams.length}; when absent, `data` is the whole
    /// resource.
    public var size: Int?

    public init(
        data: String,
        encoding: ContentEncoding,
        contentType: String? = nil,
        size: Int? = nil
    ) {
        self.data = data
        self.encoding = encoding
        self.contentType = contentType
        self.size = size
    }
}

public struct ResourceWriteParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Target file URI on the server filesystem
    public var uri: String
    /// Content encoded as a string
    public var data: String
    /// How `data` is encoded
    public var encoding: ContentEncoding
    /// Content type (e.g. `"text/plain"`, `"image/png"`)
    public var contentType: String?
    /// If `true`, the server MUST fail if the file already exists instead of
    /// overwriting it. Useful for safe creation of new files.
    public var createOnly: Bool?
    /// How `data` is placed within the target file. Defaults to `'truncate'`
    /// (full overwrite) when omitted. See {@link ResourceWriteMode} for the
    /// meaning of each mode and how it interprets {@link position}.
    public var mode: ResourceWriteMode?
    /// Byte offset interpreted according to {@link mode}. Defaults to `0`.
    /// - `truncate`: offset from the start of the file at which to truncate
    /// before writing.
    /// - `append`: bytes back from EOF at which to insert `data`.
    /// - `insert`: offset from the start of the file at which to splice in
    /// `data`.
    public var position: Int?
    /// Optimistic-concurrency token previously returned by
    /// {@link ResourceResolveResult.etag}. When set, the server MUST fail with
    /// `Conflict` if the current `etag` does not match — preventing lost
    /// updates between a `resourceResolve` and a subsequent `resourceWrite`.
    public var ifMatch: String?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case uri
        case data
        case encoding
        case contentType
        case createOnly
        case mode
        case position
        case ifMatch
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        uri: String,
        data: String,
        encoding: ContentEncoding,
        contentType: String? = nil,
        createOnly: Bool? = nil,
        mode: ResourceWriteMode? = nil,
        position: Int? = nil,
        ifMatch: String? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.uri = uri
        self.data = data
        self.encoding = encoding
        self.contentType = contentType
        self.createOnly = createOnly
        self.mode = mode
        self.position = position
        self.ifMatch = ifMatch
    }
}

public struct ResourceWriteResult: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct ResourceListParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Directory URI on the server filesystem
    public var uri: String

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case uri
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        uri: String
    ) {
        self.channel = channel
        self.meta = meta
        self.uri = uri
    }
}

public struct ResourceListResult: Codable, Sendable, Equatable {
    /// Entries directly contained in the requested directory
    public var entries: [DirectoryEntry]

    public init(
        entries: [DirectoryEntry]
    ) {
        self.entries = entries
    }
}

public struct DirectoryEntry: Codable, Sendable, Equatable {
    /// Base name of the entry
    public var name: String
    /// Whether the entry is a file or directory.
    ///
    /// For a symbolic link (`isSymlink: true`), this reports the resolved target
    /// kind when known and permitted by the receiver's access policy, or `'file'`
    /// as a non-expandable fallback when the target was not inspected or could
    /// not be resolved or accessed.
    public var type: String
    /// Whether the entry is a symbolic link. Callers that need target resolution
    /// or canonical URIs SHOULD use `resourceResolve`.
    public var isSymlink: Bool?

    public init(
        name: String,
        type: String,
        isSymlink: Bool? = nil
    ) {
        self.name = name
        self.type = type
        self.isSymlink = isSymlink
    }
}

public struct ResourceCopyParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Source URI to copy from
    public var source: String
    /// Destination URI to copy to
    public var destination: String
    /// If `true`, the server MUST fail if the destination already exists instead
    /// of overwriting it.
    public var failIfExists: Bool?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case source
        case destination
        case failIfExists
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        source: String,
        destination: String,
        failIfExists: Bool? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.source = source
        self.destination = destination
        self.failIfExists = failIfExists
    }
}

public struct ResourceCopyResult: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct ResourceDeleteParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// URI of the resource to delete
    public var uri: String
    /// If `true` and the target is a directory, delete it and all its contents
    /// recursively. If `false` (default), deleting a non-empty directory MUST fail.
    public var recursive: Bool?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case uri
        case recursive
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        uri: String,
        recursive: Bool? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.uri = uri
        self.recursive = recursive
    }
}

public struct ResourceDeleteResult: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct ResourceMoveParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Source URI to move from
    public var source: String
    /// Destination URI to move to
    public var destination: String
    /// If `true`, the server MUST fail if the destination already exists instead
    /// of overwriting it.
    public var failIfExists: Bool?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case source
        case destination
        case failIfExists
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        source: String,
        destination: String,
        failIfExists: Bool? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.source = source
        self.destination = destination
        self.failIfExists = failIfExists
    }
}

public struct ResourceMoveResult: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct ResourceResolveParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// URI to resolve
    public var uri: String
    /// When `true` (default), follow symlinks and report the metadata of the
    /// link target — and set `uri` in the result to the canonical (realpath)
    /// URI. When `false`, stat the link itself (lstat semantics) and report
    /// `type: 'symlink'`.
    public var followSymlinks: Bool?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case uri
        case followSymlinks
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        uri: String,
        followSymlinks: Bool? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.uri = uri
        self.followSymlinks = followSymlinks
    }
}

public struct ResourceResolveResult: Codable, Sendable, Equatable {
    /// Canonical URI after symlink resolution. Equal to the requested URI when
    /// `followSymlinks` is `false` or the URI does not traverse a symlink.
    public var uri: String
    /// Resource kind.
    public var type: ResourceType
    /// Size in bytes. Omitted for directories when the provider cannot
    /// cheaply compute it.
    public var size: Int?
    /// Last-modified time in ISO 8601 format, when known.
    public var mtime: String?
    /// Creation time in ISO 8601 format, when known.
    public var ctime: String?
    /// Sniffed MIME type, when known (e.g. `"text/plain"`, `"image/png"`).
    public var contentType: String?
    /// Opaque per-provider version token. When present, pass it as
    /// {@link ResourceWriteParams.ifMatch} on a subsequent `resourceWrite` to
    /// detect concurrent modifications.
    public var etag: String?

    public init(
        uri: String,
        type: ResourceType,
        size: Int? = nil,
        mtime: String? = nil,
        ctime: String? = nil,
        contentType: String? = nil,
        etag: String? = nil
    ) {
        self.uri = uri
        self.type = type
        self.size = size
        self.mtime = mtime
        self.ctime = ctime
        self.contentType = contentType
        self.etag = etag
    }
}

public struct ResourceMkdirParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Directory URI to create (parents created as needed).
    public var uri: String

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case uri
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        uri: String
    ) {
        self.channel = channel
        self.meta = meta
        self.uri = uri
    }
}

public struct ResourceMkdirResult: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct ResourceRequestParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Resource URI being requested. Typically a `file:` URI on the receiver's
    /// filesystem, but any URI scheme that the receiver mediates access to is
    /// allowed.
    public var uri: String
    /// Whether the caller needs read access to the resource.
    public var read: Bool?
    /// Whether the caller needs write access to the resource.
    public var write: Bool?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case uri
        case read
        case write
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        uri: String,
        read: Bool? = nil,
        write: Bool? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.uri = uri
        self.read = read
        self.write = write
    }
}

public struct ResourceRequestResult: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct CreateResourceWatchParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// URI to watch.
    public var uri: String
    /// If `true`, the receiver MUST report changes for descendants of `uri`.
    /// If `false` (default), only changes to `uri` itself — and, when `uri`
    /// is a directory, its direct children — are reported.
    public var recursive: Bool?
    /// Glob patterns or paths relative to `uri` to exclude from reporting.
    /// Wrapped in `{ items }` for forward compatibility.
    public var excludes: AnyCodable?
    /// Glob patterns or paths relative to `uri` to restrict reporting to.
    /// Omit to report every change under `uri` subject to `excludes`.
    /// Wrapped in `{ items }` for forward compatibility.
    public var includes: AnyCodable?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case uri
        case recursive
        case excludes
        case includes
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        uri: String,
        recursive: Bool? = nil,
        excludes: AnyCodable? = nil,
        includes: AnyCodable? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.uri = uri
        self.recursive = recursive
        self.excludes = excludes
        self.includes = includes
    }
}

public struct CreateResourceWatchResult: Codable, Sendable, Equatable {
    /// Receiver-assigned watch channel URI (`ahp-resource-watch:/<id>`). The
    /// caller subscribes to this URI to start receiving change events and
    /// unsubscribes to release the watcher.
    public var channel: String

    public init(
        channel: String
    ) {
        self.channel = channel
    }
}

/// Starts a search on the host.
///
/// The client chooses the channel URI and then subscribes to it to receive the
/// search's {@link SearchState} and its results. The client replaces the query
/// by dispatching {@link SearchQueryChangedAction | `search/queryChanged`},
/// and cancels the search by unsubscribing.
///
/// The client MUST NOT send this command unless `InitializeResult.search` is
/// present, and MUST NOT include a target whose kind is not listed in
/// {@link SearchCapability.targets}.
///
/// Stability: 1.0 - Early development.
public struct CreateSearchParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// What to search for and where.
    public var query: SearchQuery

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case query
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        query: SearchQuery
    ) {
        self.channel = channel
        self.meta = meta
        self.query = query
    }
}

/// Result of the `createSearch` command.
///
/// An empty object on success.
///
/// Stability: 1.0 - Early development.
public struct CreateSearchResult: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

/// Who in the client asked for a model response.
///
/// The client asserts it and the host can't verify it. It never changes what
/// the model receives. A host uses it only to scope a continuation, to apply
/// per-requester policy, and to attribute usage. It grants no access.
///
/// Stability: 1.0 - Early development.
public struct ModelRequester: Codable, Sendable, Equatable {
    /// What kind of requester this is.
    public var kind: ModelRequesterKind
    /// A stable identifier: the feature's name for `client`, the extension's ID
    /// for `extension`, or the server's name for `mcpServer`.
    public var id: String
    /// Human-readable name.
    public var displayName: String?

    public init(
        kind: ModelRequesterKind,
        id: String,
        displayName: String? = nil
    ) {
        self.kind = kind
        self.id = id
        self.displayName = displayName
    }
}

/// Runs one model call outside any chat.
///
/// The client chooses the channel URI and subscribes to it to receive the
/// response's {@link ModelResponseState}. Unsubscribing cancels the response.
/// The command validates the call, reserves the channel, and returns; the
/// model call starts once the creating connection's subscription is in place.
/// A client MAY send `subscribe` without waiting for this command's result.
///
/// The host sends the model the client's messages, tools, and options, and
/// adds no system prompt, tools, or other context of its own. It runs no
/// tools: tool calls go back to the client in the response's parts.
///
/// The client MUST NOT send this command unless the model's
/// {@link SessionModelInfo.modelResponses} is present, and MUST NOT send images
/// unless the model's {@link SessionModelInfo.supportsVision} is `true`.
///
/// The client sends this command only on a connection that negotiated protocol
/// version 1.2.0 or later, which introduces model responses. A host doesn't send
/// an older version the `modelResponse/*` actions, so it rejects the command on
/// such a connection. Root state is shared, so a client on an older connection
/// still sees `modelResponses`, and checks its negotiated version first.
///
/// Stability: 1.0 - Early development.
public struct CreateModelResponseParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// The agent provider whose model runs the call. A model response isn't tied
    /// to a session, so this is any agent in {@link RootState.agents}.
    public var provider: String
    /// A model from the agent's `models`, and values for its `configSchema`.
    public var model: ModelSelection
    /// The conversation, oldest first. It has at least one user message, and its
    /// last message is a user message. Every message has at least one part.
    public var messages: [ModelMessage]
    /// Tools the model may call.
    public var tools: [ToolDefinition]?
    /// Whether the model may, must, or must not call a tool. Defaults to `auto`.
    public var toolMode: ModelToolMode?
    /// A hint for the most tokens the model should generate. A host SHOULD pass
    /// it to the model, and MAY apply a lower limit or enforce it by its own
    /// count. A host that can't limit output MAY ignore it. A caller with a
    /// deadline unsubscribes when it passes rather than relying on this.
    public var maxOutputTokens: Int?
    /// Who in the client asked. It never changes what the model receives; see
    /// the host rules for what the host does with it.
    public var requester: ModelRequester?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case provider
        case model
        case messages
        case tools
        case toolMode
        case maxOutputTokens
        case requester
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        provider: String,
        model: ModelSelection,
        messages: [ModelMessage],
        tools: [ToolDefinition]? = nil,
        toolMode: ModelToolMode? = nil,
        maxOutputTokens: Int? = nil,
        requester: ModelRequester? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.provider = provider
        self.model = model
        self.messages = messages
        self.tools = tools
        self.toolMode = toolMode
        self.maxOutputTokens = maxOutputTokens
        self.requester = requester
    }
}

/// Result of the `createModelResponse` command.
///
/// An empty object on success.
///
/// Stability: 1.0 - Early development.
public struct CreateModelResponseResult: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

/// Requests that the host load older historical turns into a chat state.
///
/// The command result does not carry turns. Instead, before responding, the host
/// MUST dispatch `chat/turnsLoaded` to insert any loaded turns into the chat
/// channel's `turns` state, ahead of the already-loaded window, and update or
/// clear `turnsNextCursor`.
///
/// Before applying any operation that references a turn outside the currently
/// loaded window, the host MUST eagerly load enough older turns into state for
/// that operation to reduce against valid state.
///
/// Hosts MAY load turns as {@link DeferredTurn | deferred} for clients that
/// declared {@link ClientCapabilities.deferredTurns | `deferredTurns`}.
///
/// Tail-window paging is legacy. It remains supported for 1.x clients, but new
/// clients SHOULD declare `deferredTurns` and read history with
/// {@link FetchDeferredTurnsParams | `fetchDeferredTurns`} instead.
///
/// Stability: 3 - Legacy.
public struct FetchTurnsParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Opaque cursor from `ChatState.turnsNextCursor`.
    ///
    /// The host MUST reject unrecognised cursors with `InvalidParams`. Omit only
    /// when asking the host to opportunistically load its next older page for the
    /// chat, if any.
    public var cursor: String?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case cursor
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        cursor: String? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.cursor = cursor
    }
}

/// Result of the `fetchTurns` command.
///
/// Stability: 3 - Legacy.
public struct FetchTurnsResult: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct UnsubscribeParams: Codable, Sendable, Equatable {
    /// Channel URI to unsubscribe from
    public var channel: String

    public init(
        channel: String
    ) {
        self.channel = channel
    }
}

public struct DispatchActionParams: Codable, Sendable, Equatable {
    /// Channel URI this action targets
    public var channel: String
    /// Client sequence number
    public var clientSeq: Int
    /// The action to dispatch
    public var action: StateAction

    public init(
        channel: String,
        clientSeq: Int,
        action: StateAction
    ) {
        self.channel = channel
        self.clientSeq = clientSeq
        self.action = action
    }
}

public struct McpServerAuthenticateTarget: Codable, Sendable, Equatable {
    public var kind: AuthenticateTargetKind
    /// Session URI whose `SessionState.customizations` contains the MCP server.
    public var session: String
    /// The server's session-unique `McpServerCustomization.id`, echoed from the
    /// customization carrying `McpServerAuthRequiredState` or from
    /// `ToolCallAuthRequiredState.contributor.customizationId`.
    public var customizationId: String

    public init(
        kind: AuthenticateTargetKind,
        session: String,
        customizationId: String
    ) {
        self.kind = kind
        self.session = session
        self.customizationId = customizationId
    }
}

/// A registered model source. The host applies the credential only to that
/// source, and publishes the request's `accountId` as the source's
/// `ModelSource.accountId`.
///
/// Stability: 1.0 - Early development.
public struct ModelSourceAuthenticateTarget: Codable, Sendable, Equatable {
    public var kind: AuthenticateTargetKind
    /// The source's `ModelSource.id`.
    public var modelSourceId: String

    public init(
        kind: AuthenticateTargetKind,
        modelSourceId: String
    ) {
        self.kind = kind
        self.modelSourceId = modelSourceId
    }
}

public struct AuthenticateParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// The protected resource identifier. MUST match a `resource` value the
    /// server has advertised — via `ProtectedResourceMetadata` in
    /// `AgentInfo.protectedResources`, or via a live
    /// `McpServerAuthRequiredState.resource`, `ToolCallAuthRequiredState.auth.resource`,
    /// or `ModelSource.credentialResource`.
    public var resource: String
    /// Bearer token obtained from the resource's authorization server
    public var token: String
    /// The access token's remaining lifetime, in seconds, when this
    /// `authenticate` request is sent. This corresponds to `expires_in` in an
    /// OAuth 2.0 token response (RFC 6749 section 5.1).
    ///
    /// If the client retained the original token response, it MUST subtract the
    /// elapsed time before forwarding this value. Omit this field when the
    /// authorization server did not supply an expiry or the expiry is otherwise
    /// unknown. When supplied, the value MUST be a positive integer.
    ///
    /// This field is irrelevant when `token` is empty to revoke authentication
    /// and SHOULD be omitted in that case.
    public var expiresIn: Int?
    /// OAuth scopes the token grants, when known. Lets the server determine
    /// whether a specific challenge — e.g. the `requiredScopes` on a live
    /// `McpServerAuthRequiredState` or `ToolCallAuthRequiredState.auth` — is
    /// satisfied without decoding the (opaque, server-specific) token itself.
    /// Omit when the client doesn't track granted scopes separately from the
    /// token.
    public var scopes: [String]?
    /// Optional consumer of the token. Clients SHOULD include this when answering
    /// a specific MCP server's `McpServerAuthRequiredState` or
    /// `ToolCallAuthRequiredState` challenge, MUST include it when delivering a
    /// registered model source's credential, and omit it for provider-level
    /// resources (`AgentInfo.protectedResources` or `AuthRequired` -32007 data).
    ///
    /// For an `mcpServer` target, the host MUST apply the token only to that MCP
    /// server in that session, never to sibling servers, other sessions, or
    /// agent-level resources, even if they share the resource and scopes.
    /// `resource` MUST still equal that server's advertised
    /// `McpAuthRequirement.resource.resource`. The host MUST reject an unknown
    /// session or customization, or a customization that is not an MCP server,
    /// with `InvalidParams` (-32602).
    ///
    /// A registered model source takes its credential only through a
    /// `modelSource` target, and the host rejects an untargeted `resource` that
    /// matches only model source challenges with `InvalidParams` (-32602). See
    /// [Model source credentials](/specification/authentication#model-source-credentials).
    ///
    /// Without a target, resource/scope matching is unchanged; the token may
    /// satisfy every matching pending challenge. Older hosts ignore this field.
    public var target: AuthenticateTarget?
    /// Optional identifier for the client's selected account, sent alongside the token.
    /// Hosts can compare `accountId` values to detect when the underlying account has changed.
    /// Hosts MUST treat `accountId` as an opaque string.
    /// see {@link /specification/authentication#account-selection-hints | Account selection hints}.
    public var accountId: String?
    /// Optional OpenID Connect ID Token issued with `token`, forwarded unchanged
    /// (`id_token` in an OpenID Connect token response). Lets the host read
    /// identity claims that the opaque access token and `accountId` do not expose.
    /// see {@link /specification/authentication#id-tokens | ID tokens}.
    public var idToken: String?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case resource
        case token
        case expiresIn
        case scopes
        case target
        case accountId
        case idToken
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        resource: String,
        token: String,
        expiresIn: Int? = nil,
        scopes: [String]? = nil,
        target: AuthenticateTarget? = nil,
        accountId: String? = nil,
        idToken: String? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.resource = resource
        self.token = token
        self.expiresIn = expiresIn
        self.scopes = scopes
        self.target = target
        self.accountId = accountId
        self.idToken = idToken
    }
}

public struct AuthenticateResult: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct CreateTerminalParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Initial owner of the terminal
    public var claim: TerminalClaim
    /// Human-readable terminal name
    public var name: String?
    /// Initial working directory URI
    public var cwd: String?
    /// Initial terminal width in columns
    public var cols: Int?
    /// Initial terminal height in rows
    public var rows: Int?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case claim
        case name
        case cwd
        case cols
        case rows
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        claim: TerminalClaim,
        name: String? = nil,
        cwd: String? = nil,
        cols: Int? = nil,
        rows: Int? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.claim = claim
        self.name = name
        self.cwd = cwd
        self.cols = cols
        self.rows = rows
    }
}

public struct DisposeTerminalParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil
    ) {
        self.channel = channel
        self.meta = meta
    }
}

public struct ResolveSessionConfigParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Agent provider ID
    public var provider: String?
    /// Working directory for the session
    public var workingDirectory: String?
    /// Current user-filled configuration values
    public var config: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case provider
        case workingDirectory
        case config
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        provider: String? = nil,
        workingDirectory: String? = nil,
        config: [String: AnyCodable]? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.provider = provider
        self.workingDirectory = workingDirectory
        self.config = config
    }
}

public struct ResolveSessionConfigResult: Codable, Sendable, Equatable {
    /// JSON Schema describing available configuration properties given the current context
    public var schema: SessionConfigSchema
    /// Current configuration values (echoed back with server-resolved defaults applied)
    public var values: [String: AnyCodable]

    public init(
        schema: SessionConfigSchema,
        values: [String: AnyCodable]
    ) {
        self.schema = schema
        self.values = values
    }
}

public struct SessionConfigPropertySchema: Codable, Sendable, Equatable {
    /// JSON Schema: property type
    public var type: String
    /// JSON Schema: human-readable label for the property
    public var title: String
    /// JSON Schema: description / tooltip
    public var description: String?
    /// JSON Schema: default value
    public var `default`: AnyCodable?
    /// JSON Schema: allowed values. May be primitives of any JSON type.
    public var `enum`: [AnyCodable]?
    /// Display extension: human-readable label per enum value (parallel array)
    public var enumLabels: [String]?
    /// Display extension: description per enum value (parallel array)
    public var enumDescriptions: [String]?
    /// JSON Schema: when `true`, the property is displayed but cannot be modified by the user
    public var readOnly: Bool?
    /// JSON Schema: schema for array items (used when `type` is `'array'`)
    public var items: ConfigPropertySchema?
    /// JSON Schema: minimum number of array items (used when `type` is `'array'`)
    public var minItems: Int?
    /// JSON Schema: maximum number of array items (used when `type` is `'array'`)
    public var maxItems: Int?
    /// JSON Schema: property descriptors for object properties (used when `type` is `'object'`)
    public var properties: [String: ConfigPropertySchema]?
    /// JSON Schema: list of required property ids (used when `type` is `'object'`)
    public var required: [String]?
    /// JSON Schema: schema for additional properties not listed in `properties` (used when `type` is `'object'`).
    public var additionalProperties: ConfigPropertySchema?
    /// Display extension: when `true`, the full set of allowed values is too large
    /// to enumerate statically. The client SHOULD use `sessionConfigCompletions`
    /// to fetch matching values based on user input. Any values in `enum` are
    /// seed/recent values for initial display.
    public var enumDynamic: Bool?
    /// When `true`, the user may change this property after session creation
    public var sessionMutable: Bool?
    /// When `true`, the property may be changed per chat with
    /// `chat/configChanged`, affecting only that chat.
    public var chatMutable: Bool?

    enum CodingKeys: String, CodingKey {
        case type
        case title
        case description
        case `default` = "default"
        case `enum` = "enum"
        case enumLabels
        case enumDescriptions
        case readOnly
        case items
        case minItems
        case maxItems
        case properties
        case required
        case additionalProperties
        case enumDynamic
        case sessionMutable
        case chatMutable
    }

    public init(
        type: String,
        title: String,
        description: String? = nil,
        `default`: AnyCodable? = nil,
        `enum`: [AnyCodable]? = nil,
        enumLabels: [String]? = nil,
        enumDescriptions: [String]? = nil,
        readOnly: Bool? = nil,
        items: ConfigPropertySchema? = nil,
        minItems: Int? = nil,
        maxItems: Int? = nil,
        properties: [String: ConfigPropertySchema]? = nil,
        required: [String]? = nil,
        additionalProperties: ConfigPropertySchema? = nil,
        enumDynamic: Bool? = nil,
        sessionMutable: Bool? = nil,
        chatMutable: Bool? = nil
    ) {
        self.type = type
        self.title = title
        self.description = description
        self.`default` = `default`
        self.`enum` = `enum`
        self.enumLabels = enumLabels
        self.enumDescriptions = enumDescriptions
        self.readOnly = readOnly
        self.items = items
        self.minItems = minItems
        self.maxItems = maxItems
        self.properties = properties
        self.required = required
        self.additionalProperties = additionalProperties
        self.enumDynamic = enumDynamic
        self.sessionMutable = sessionMutable
        self.chatMutable = chatMutable
    }
}

public struct SessionConfigSchema: Codable, Sendable, Equatable {
    /// JSON Schema: always `'object'`
    public var type: String
    /// JSON Schema: property descriptors keyed by property id
    public var properties: [String: SessionConfigPropertySchema]
    /// JSON Schema: list of required property ids
    public var required: [String]?

    public init(
        type: String,
        properties: [String: SessionConfigPropertySchema],
        required: [String]? = nil
    ) {
        self.type = type
        self.properties = properties
        self.required = required
    }
}

public struct SessionConfigCompletionsParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Agent provider ID
    public var provider: String?
    /// Working directory for the session
    public var workingDirectory: String?
    /// Current user-filled configuration values (provides context for the query)
    public var config: [String: AnyCodable]?
    /// Property id from the schema to query values for
    public var property: String
    /// Search filter text (empty or omitted returns default/recent values)
    public var query: String?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case provider
        case workingDirectory
        case config
        case property
        case query
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        provider: String? = nil,
        workingDirectory: String? = nil,
        config: [String: AnyCodable]? = nil,
        property: String,
        query: String? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.provider = provider
        self.workingDirectory = workingDirectory
        self.config = config
        self.property = property
        self.query = query
    }
}

public struct SessionConfigCompletionsResult: Codable, Sendable, Equatable {
    /// Matching value items
    public var items: [SessionConfigValueItem]

    public init(
        items: [SessionConfigValueItem]
    ) {
        self.items = items
    }
}

public struct SessionConfigValueItem: Codable, Sendable, Equatable {
    /// The value to store in config
    public var value: String
    /// Human-readable display label
    public var label: String
    /// Optional secondary description
    public var description: String?

    public init(
        value: String,
        label: String,
        description: String? = nil
    ) {
        self.value = value
        self.label = label
        self.description = description
    }
}

public struct CompletionsParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// What kind of completion is being requested.
    public var kind: CompletionItemKind
    /// The complete text of the input being completed (e.g. the full user
    /// message text typed so far).
    public var text: String
    /// The character offset within `text` at which the completion is requested,
    /// measured in UTF-16 code units. MUST satisfy `0 <= offset <= text.length`.
    public var offset: Int

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case kind
        case text
        case offset
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        kind: CompletionItemKind,
        text: String,
        offset: Int
    ) {
        self.channel = channel
        self.meta = meta
        self.kind = kind
        self.text = text
        self.offset = offset
    }
}

public struct CompletionItem: Codable, Sendable, Equatable {
    /// The text inserted into the input when this item is accepted.
    public var insertText: String
    /// If defined, the start of the range in the input's `text` that is replaced
    /// by `insertText`. The range is the half-open interval
    /// `[rangeStart, rangeEnd)` of character offsets, measured in UTF-16 code
    /// units.
    ///
    /// When omitted, the client SHOULD insert `insertText` at the cursor.
    ///
    /// Note: this range refers to positions in the *current* input. The
    /// attachment's own `rangeStart`/`rangeEnd` (when present) refer to
    /// positions in the final {@link Message.text} after the item is
    /// accepted.
    public var rangeStart: Int?
    /// The end of the range in the input's `text` that is replaced by
    /// `insertText`. See {@link rangeStart}.
    public var rangeEnd: Int?
    /// The attachment associated with this completion item.
    public var attachment: MessageAttachment

    public init(
        insertText: String,
        rangeStart: Int? = nil,
        rangeEnd: Int? = nil,
        attachment: MessageAttachment
    ) {
        self.insertText = insertText
        self.rangeStart = rangeStart
        self.rangeEnd = rangeEnd
        self.attachment = attachment
    }
}

public struct CompletionsResult: Codable, Sendable, Equatable {
    /// The completion items, in the order the server suggests displaying them.
    public var items: [CompletionItem]

    public init(
        items: [CompletionItem]
    ) {
        self.items = items
    }
}

public struct InvokeChangesetOperationParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Matches {@link ChangesetOperation.id} from the changeset's `operations` list.
    public var operationId: String
    /// Target of the operation. Required iff the chosen scope is
    /// `'resource'` or `'range'`. Omit for changeset-scoped operations.
    public var target: ChangesetOperationTarget?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case operationId
        case target
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        operationId: String,
        target: ChangesetOperationTarget? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.operationId = operationId
        self.target = target
    }
}

public struct InvokeChangesetOperationResult: Codable, Sendable, Equatable {
    /// Optional human-readable message describing the result.
    public var message: StringOrMarkdown?
    /// Optional follow-up: a URI to open (e.g. a PR), a content ref, etc.
    public var followUp: ChangesetOperationFollowUp?

    public init(
        message: StringOrMarkdown? = nil,
        followUp: ChangesetOperationFollowUp? = nil
    ) {
        self.message = message
        self.followUp = followUp
    }
}

public struct ChangesetOperationFollowUp: Codable, Sendable, Equatable {
    public var content: ContentRef
    /// When `true`, open in an external handler rather than inline.
    public var external: Bool?

    public init(
        content: ContentRef,
        external: Bool? = nil
    ) {
        self.content = content
        self.external = external
    }
}

public struct ListAutomationTriggerDefinitionsParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Prospective provider id matching {@link AgentInfo.provider}, or omitted for the host default.
    public var provider: String?
    /// Prospective {@link AutomationSessionTemplate.workingDirectories}.
    public var workingDirectories: [String]?
    /// Prospective resolved {@link AutomationSessionTemplate.config}.
    public var sessionConfig: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case provider
        case workingDirectories
        case sessionConfig
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        provider: String? = nil,
        workingDirectories: [String]? = nil,
        sessionConfig: [String: AnyCodable]? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.provider = provider
        self.workingDirectories = workingDirectories
        self.sessionConfig = sessionConfig
    }
}

public struct ListAutomationTriggerDefinitionsResult: Codable, Sendable, Equatable {
    /// Available event trigger definitions.
    public var items: [AutomationTriggerDefinition]

    public init(
        items: [AutomationTriggerDefinition]
    ) {
        self.items = items
    }
}

public struct RunAutomationParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Target {@link AutomationEntry.resource}.
    public var automation: String
    /// Durable client-generated idempotency key. Retrying with the same key and
    /// automation MUST return the original run URI rather than create another
    /// run.
    public var requestId: String

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case automation
        case requestId
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        automation: String,
        requestId: String
    ) {
        self.channel = channel
        self.meta = meta
        self.automation = automation
        self.requestId = requestId
    }
}

public struct RunAutomationResult: Codable, Sendable, Equatable {
    /// Subscribable `ahp-automation-run:` URI matching {@link AutomationRunState.resource}.
    public var resource: String

    public init(
        resource: String
    ) {
        self.resource = resource
    }
}

public struct FetchAutomationRunsParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Target {@link AutomationEntry.resource}.
    public var automation: String
    /// Cursor previously received as {@link AutomationEntry.runsNextCursor}.
    /// Omit to request the first page not already included by the snapshot.
    public var cursor: String?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case automation
        case cursor
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        automation: String,
        cursor: String? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.automation = automation
        self.cursor = cursor
    }
}

public struct FetchAutomationRunsResult: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct AutomationProblem: Codable, Sendable, Equatable {
    /// Optional RFC 6901 JSON Pointer into {@link ValidateAutomationResult.definition},
    /// for example `"/triggers/1/config/labels"`. Omitted when the problem applies
    /// to the definition as a whole rather than a specific field.
    public var path: String?
    /// User-facing explanation of the problem.
    public var message: StringOrMarkdown
    /// Whether this finding blocks saving or is advisory.
    public var severity: AutomationProblemSeverity

    public init(
        path: String? = nil,
        message: StringOrMarkdown,
        severity: AutomationProblemSeverity
    ) {
        self.path = path
        self.message = message
        self.severity = severity
    }
}

public struct ValidateAutomationParams: Codable, Sendable, Equatable {
    /// Channel URI this command targets.
    public var channel: String
    /// Optional JSON-serializable metadata associated with this request.
    /// Receivers MUST ignore keys they do not understand.
    public var meta: [String: AnyCodable]?
    /// Complete prospective automation definition to validate.
    public var definition: AutomationDefinition
    /// Existing {@link AutomationEntry.resource} being edited, if any.
    /// Omit when validating a definition for a new automation.
    public var automation: String?

    enum CodingKeys: String, CodingKey {
        case channel
        case meta = "_meta"
        case definition
        case automation
    }

    public init(
        channel: String,
        meta: [String: AnyCodable]? = nil,
        definition: AutomationDefinition,
        automation: String? = nil
    ) {
        self.channel = channel
        self.meta = meta
        self.definition = definition
        self.automation = automation
    }
}

public struct ValidateAutomationResult: Codable, Sendable, Equatable {
    /// The definition as the host would store it, after applying the same
    /// normalization it applies on create or update (for example, normalizing
    /// event-trigger titles and descriptions or updating
    /// {@link AutomationChatTarget.session}).
    public var definition: AutomationDefinition
    /// Validation findings for {@link ValidateAutomationResult.definition}.
    /// Empty when the host would accept the definition without warnings.
    public var problems: [AutomationProblem]

    public init(
        definition: AutomationDefinition,
        problems: [AutomationProblem]
    ) {
        self.definition = definition
        self.problems = problems
    }
}

// MARK: - Command Unions

public enum ChatSource: Codable, Sendable, Equatable {
    case fork(ForkChatSource)
    case sideChat(SideChatSource)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "fork":
            self = .fork(try ForkChatSource(from: decoder))
        case "sideChat":
            self = .sideChat(try SideChatSource(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .fork(let value): try value.encode(to: encoder)
        case .sideChat(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ChatMoveDestination: Codable, Sendable, Equatable {
    case session(ChatMoveToSessionDestination)
    case newSession(ChatMoveToNewSessionDestination)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "session":
            self = .session(try ChatMoveToSessionDestination(from: decoder))
        case "newSession":
            self = .newSession(try ChatMoveToNewSessionDestination(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .session(let value): try value.encode(to: encoder)
        case .newSession(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

// MARK: - AuthenticateTarget Union

public enum AuthenticateTarget: Codable, Sendable, Equatable {
    case mcpServer(McpServerAuthenticateTarget)
    case modelSource(ModelSourceAuthenticateTarget)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "mcpServer":
            self = .mcpServer(try McpServerAuthenticateTarget(from: decoder))
        case "modelSource":
            self = .modelSource(try ModelSourceAuthenticateTarget(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .mcpServer(var value):
            value.kind = .mcpServer
            try value.encode(to: encoder)
        case .modelSource(var value):
            value.kind = .modelSource
            try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

// MARK: - ReconnectResult Union

public enum ReconnectResult: Codable, Sendable, Equatable {
    case replay(ReconnectReplayResult)
    case snapshot(ReconnectSnapshotResult)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "type"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        let discriminant = try container.decode(String.self, forKey: .discriminant)
        switch discriminant {
        case "replay":
            self = .replay(try ReconnectReplayResult(from: decoder))
        case "snapshot":
            self = .snapshot(try ReconnectSnapshotResult(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(forKey: .discriminant, in: container, debugDescription: "Unknown ReconnectResult discriminant: \(discriminant)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .replay(let value): try value.encode(to: encoder)
        case .snapshot(let value): try value.encode(to: encoder)
        }
    }
}

// MARK: - Changeset Operation Unions

/// Identifies the file or range a `ChangesetOperation` should act on.
public enum ChangesetOperationTarget: Codable, Sendable, Equatable {
    case resource(ChangesetOperationResourceTarget)
    case range(ChangesetOperationRangeTarget)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        let discriminant = try container.decode(String.self, forKey: .discriminant)
        switch discriminant {
        case "resource":
            self = .resource(try ChangesetOperationResourceTarget(from: decoder))
        case "range":
            self = .range(try ChangesetOperationRangeTarget(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(forKey: .discriminant, in: container, debugDescription: "Unknown ChangesetOperationTarget discriminant: \(discriminant)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .resource(let value): try value.encode(to: encoder)
        case .range(let value): try value.encode(to: encoder)
        }
    }
}

public struct ChangesetOperationResourceTarget: Codable, Sendable, Equatable {
    public var kind: String { "resource" }
    public var resource: String
    public var side: String?
    public var nonce: String?

    public init(resource: String, side: String? = nil, nonce: String? = nil) {
        self.resource = resource
        self.side = side
        self.nonce = nonce
    }

    // kind is the union discriminant: a fixed constant for this variant (so it
    // is NOT decoded from the wire — the union already dispatched on it), but it
    // MUST be re-emitted on encode so the wire stays a decodable
    // discriminated-union value. Hence the custom encode and the decode-only
    // CodingKeys that omit kind.
    private enum CodingKeys: String, CodingKey { case resource, side, nonce }
    private enum EncodingKeys: String, CodingKey { case kind, resource, side, nonce }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: EncodingKeys.self)
        try container.encode(kind, forKey: .kind)
        try container.encode(resource, forKey: .resource)
        try container.encodeIfPresent(side, forKey: .side)
        try container.encodeIfPresent(nonce, forKey: .nonce)
    }
}

public struct ChangesetOperationRangeTarget: Codable, Sendable, Equatable {
    public var kind: String { "range" }
    public var resource: String
    public var side: String?
    public var range: TextRange
    public var nonce: String?

    public init(resource: String, side: String? = nil, range: TextRange, nonce: String? = nil) {
        self.resource = resource
        self.side = side
        self.range = range
        self.nonce = nonce
    }

    // See ChangesetOperationResourceTarget: kind is re-emitted on encode but
    // not decoded (the union dispatches on it).
    private enum CodingKeys: String, CodingKey { case resource, side, range, nonce }
    private enum EncodingKeys: String, CodingKey { case kind, resource, side, range, nonce }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: EncodingKeys.self)
        try container.encode(kind, forKey: .kind)
        try container.encode(resource, forKey: .resource)
        try container.encodeIfPresent(side, forKey: .side)
        try container.encode(range, forKey: .range)
        try container.encodeIfPresent(nonce, forKey: .nonce)
    }
}

// MARK: - Typed Commands

/// A protocol command whose params determine its method and result type.
public protocol AHPCommand: Encodable, Sendable {
    associatedtype Result: Decodable, Sendable
    static var method: String { get }
}

/// The JSON null result returned by commands with no response payload.
public struct AHPNullResult: Codable, Sendable, Equatable {
    public init() {}

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        guard container.decodeNil() else {
            throw DecodingError.typeMismatch(Self.self, DecodingError.Context(
                codingPath: decoder.codingPath,
                debugDescription: "Expected a null command result"
            ))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encodeNil()
    }
}

extension InitializeParams: AHPCommand {
    public typealias Result = InitializeResult
    public static let method = "initialize"
}

extension PingParams: AHPCommand {
    public typealias Result = AHPNullResult
    public static let method = "ping"
}

extension ReconnectParams: AHPCommand {
    public typealias Result = ReconnectResult
    public static let method = "reconnect"
}

extension SubscribeParams: AHPCommand {
    public typealias Result = SubscribeResult
    public static let method = "subscribe"
}

extension CreateSessionParams: AHPCommand {
    public typealias Result = AHPNullResult
    public static let method = "createSession"
}

extension DisposeSessionParams: AHPCommand {
    public typealias Result = AHPNullResult
    public static let method = "disposeSession"
}

extension CreateChatParams: AHPCommand {
    public typealias Result = AHPNullResult
    public static let method = "createChat"
}

extension CreateTcpConnectionParams: AHPCommand {
    public typealias Result = CreateTcpConnectionResult
    public static let method = "createTcpConnection"
}

extension MoveChatParams: AHPCommand {
    public typealias Result = MoveChatResult
    public static let method = "moveChat"
}

extension DisposeChatParams: AHPCommand {
    public typealias Result = AHPNullResult
    public static let method = "disposeChat"
}

extension FetchDeferredTurnsParams: AHPCommand {
    public typealias Result = FetchDeferredTurnsResult
    public static let method = "fetchDeferredTurns"
}

extension CreateTerminalParams: AHPCommand {
    public typealias Result = AHPNullResult
    public static let method = "createTerminal"
}

extension DisposeTerminalParams: AHPCommand {
    public typealias Result = AHPNullResult
    public static let method = "disposeTerminal"
}

extension CreateResourceWatchParams: AHPCommand {
    public typealias Result = CreateResourceWatchResult
    public static let method = "createResourceWatch"
}

extension CreateSearchParams: AHPCommand {
    public typealias Result = CreateSearchResult
    public static let method = "createSearch"
}

extension CreateModelResponseParams: AHPCommand {
    public typealias Result = CreateModelResponseResult
    public static let method = "createModelResponse"
}

extension ListSessionsParams: AHPCommand {
    public typealias Result = ListSessionsResult
    public static let method = "listSessions"
}

extension ResourceReadParams: AHPCommand {
    public typealias Result = ResourceReadResult
    public static let method = "resourceRead"
}

extension ResourceWriteParams: AHPCommand {
    public typealias Result = ResourceWriteResult
    public static let method = "resourceWrite"
}

extension ResourceListParams: AHPCommand {
    public typealias Result = ResourceListResult
    public static let method = "resourceList"
}

extension ResourceCopyParams: AHPCommand {
    public typealias Result = ResourceCopyResult
    public static let method = "resourceCopy"
}

extension ResourceDeleteParams: AHPCommand {
    public typealias Result = ResourceDeleteResult
    public static let method = "resourceDelete"
}

extension ResourceMoveParams: AHPCommand {
    public typealias Result = ResourceMoveResult
    public static let method = "resourceMove"
}

extension ResourceResolveParams: AHPCommand {
    public typealias Result = ResourceResolveResult
    public static let method = "resourceResolve"
}

extension ResourceMkdirParams: AHPCommand {
    public typealias Result = ResourceMkdirResult
    public static let method = "resourceMkdir"
}

extension ResourceRequestParams: AHPCommand {
    public typealias Result = ResourceRequestResult
    public static let method = "resourceRequest"
}

extension FetchTurnsParams: AHPCommand {
    public typealias Result = FetchTurnsResult
    public static let method = "fetchTurns"
}

extension AuthenticateParams: AHPCommand {
    public typealias Result = AuthenticateResult
    public static let method = "authenticate"
}

extension ResolveSessionConfigParams: AHPCommand {
    public typealias Result = ResolveSessionConfigResult
    public static let method = "resolveSessionConfig"
}

extension SessionConfigCompletionsParams: AHPCommand {
    public typealias Result = SessionConfigCompletionsResult
    public static let method = "sessionConfigCompletions"
}

extension CompletionsParams: AHPCommand {
    public typealias Result = CompletionsResult
    public static let method = "completions"
}

extension InvokeChangesetOperationParams: AHPCommand {
    public typealias Result = InvokeChangesetOperationResult
    public static let method = "invokeChangesetOperation"
}

extension ListAutomationTriggerDefinitionsParams: AHPCommand {
    public typealias Result = ListAutomationTriggerDefinitionsResult
    public static let method = "listAutomationTriggerDefinitions"
}

extension RunAutomationParams: AHPCommand {
    public typealias Result = RunAutomationResult
    public static let method = "runAutomation"
}

extension FetchAutomationRunsParams: AHPCommand {
    public typealias Result = FetchAutomationRunsResult
    public static let method = "fetchAutomationRuns"
}

extension ValidateAutomationParams: AHPCommand {
    public typealias Result = ValidateAutomationResult
    public static let method = "validateAutomation"
}
