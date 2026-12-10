// Generated from types/*.ts — do not edit

package com.microsoft.agenthostprotocol.generated

import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.descriptors.PrimitiveKind
import kotlinx.serialization.descriptors.PrimitiveSerialDescriptor
import kotlinx.serialization.descriptors.SerialDescriptor
import kotlinx.serialization.descriptors.buildClassSerialDescriptor
import kotlinx.serialization.encoding.Decoder
import kotlinx.serialization.encoding.Encoder
import kotlinx.serialization.json.JsonDecoder
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonEncoder
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.contentOrNull

// ─── Command Enums ──────────────────────────────────────────────────────────

/**
 * Discriminant for reconnect result types.
 */
@Serializable
enum class ReconnectResultType {
    @SerialName("replay")
    REPLAY,
    @SerialName("snapshot")
    SNAPSHOT
}

/**
 * How a new chat uses its source chat and turn.
 */
@Serializable(with = ChatSourceKindSerializer::class)
@JvmInline
value class ChatSourceKind(val rawValue: String) {
    companion object {
        /**
         * Copy source history through the referenced turn into the new chat.
         */
        val FORK: ChatSourceKind = ChatSourceKind("fork")
        /**
         * Supply source context without copying it into the new chat's visible history.
         */
        val SIDE_CHAT: ChatSourceKind = ChatSourceKind("sideChat")
    }
}

internal object ChatSourceKindSerializer : KSerializer<ChatSourceKind> {
    override val descriptor: SerialDescriptor =
        PrimitiveSerialDescriptor("ChatSourceKind", PrimitiveKind.STRING)
    override fun serialize(encoder: Encoder, value: ChatSourceKind) {
        encoder.encodeString(value.rawValue)
    }
    override fun deserialize(decoder: Decoder): ChatSourceKind =
        ChatSourceKind(decoder.decodeString())
}

/**
 * Destination kind for an atomic chat move.
 */
@Serializable(with = ChatMoveDestinationKindSerializer::class)
@JvmInline
value class ChatMoveDestinationKind(val rawValue: String) {
    companion object {
        /**
         * Move the source chat subtree into an existing session.
         */
        val SESSION: ChatMoveDestinationKind = ChatMoveDestinationKind("session")
        /**
         * Move the source chat subtree into a newly allocated session.
         */
        val NEW_SESSION: ChatMoveDestinationKind = ChatMoveDestinationKind("newSession")
    }
}

internal object ChatMoveDestinationKindSerializer : KSerializer<ChatMoveDestinationKind> {
    override val descriptor: SerialDescriptor =
        PrimitiveSerialDescriptor("ChatMoveDestinationKind", PrimitiveKind.STRING)
    override fun serialize(encoder: Encoder, value: ChatMoveDestinationKind) {
        encoder.encodeString(value.rawValue)
    }
    override fun deserialize(decoder: Decoder): ChatMoveDestinationKind =
        ChatMoveDestinationKind(decoder.decodeString())
}

/**
 * Native filesystem path grammar used by a host environment.
 */
@Serializable
enum class PathStyle {
    @SerialName("posix")
    POSIX,
    @SerialName("windows")
    WINDOWS
}

/**
 * Encoding of fetched content data.
 */
@Serializable
enum class ContentEncoding {
    @SerialName("base64")
    BASE64,
    @SerialName("utf-8")
    UTF8
}

/**
 * The kind of completion items being requested.
 */
@Serializable(with = CompletionItemKindSerializer::class)
@JvmInline
value class CompletionItemKind(val rawValue: String) {
    companion object {
        /**
         * Completions for the text of a {@link Message} the user is composing.
         * Each returned item carries an attachment that gets associated with the
         * message when accepted.
         */
        val USER_MESSAGE: CompletionItemKind = CompletionItemKind("userMessage")
    }
}

internal object CompletionItemKindSerializer : KSerializer<CompletionItemKind> {
    override val descriptor: SerialDescriptor =
        PrimitiveSerialDescriptor("CompletionItemKind", PrimitiveKind.STRING)
    override fun serialize(encoder: Encoder, value: CompletionItemKind) {
        encoder.encodeString(value.rawValue)
    }
    override fun deserialize(decoder: Decoder): CompletionItemKind =
        CompletionItemKind(decoder.decodeString())
}

/**
 * Discriminant for {@link ResourceResolveResult.type}.
 */
@Serializable(with = ResourceTypeSerializer::class)
@JvmInline
value class ResourceType(val rawValue: String) {
    companion object {
        val FILE: ResourceType = ResourceType("file")
        val DIRECTORY: ResourceType = ResourceType("directory")
        val SYMLINK: ResourceType = ResourceType("symlink")
    }
}

internal object ResourceTypeSerializer : KSerializer<ResourceType> {
    override val descriptor: SerialDescriptor =
        PrimitiveSerialDescriptor("ResourceType", PrimitiveKind.STRING)
    override fun serialize(encoder: Encoder, value: ResourceType) {
        encoder.encodeString(value.rawValue)
    }
    override fun deserialize(decoder: Decoder): ResourceType =
        ResourceType(decoder.decodeString())
}

/**
 * How {@link ResourceWriteParams.data} is placed within the target file.
 *
 * Each mode interprets {@link ResourceWriteParams.position} differently:
 *
 * - `truncate` (default): rooted at the **start** of the file. The file is
 * truncated at `position` (0 by default) and `data` is written from that
 * offset, so the resulting file is `existing[0..position] + data`. With
 * `position` omitted this is a full overwrite.
 * - `append`: rooted at the **end** of the file. `position` counts bytes
 * backwards from EOF, so `position: 0` (the default) writes at EOF —
 * POSIX append — and `position: 5` inserts `data` 5 bytes before the
 * current EOF, shifting those trailing 5 bytes after the inserted region.
 * The server MUST evaluate the effective EOF and write atomically with
 * respect to other appenders so concurrent `append` writes do not
 * clobber each other.
 * - `insert`: rooted at the **start** of the file. `position` (0 by default)
 * is the byte offset at which `data` is spliced in; bytes at or after
 * `position` are shifted right by `data.length`. `insert` always grows
 * the file — use `truncate` to overwrite bytes in place.
 */
@Serializable
enum class ResourceWriteMode {
    @SerialName("truncate")
    TRUNCATE,
    @SerialName("append")
    APPEND,
    @SerialName("insert")
    INSERT
}

/**
 * Identifies the consumer of an authentication token.
 */
@Serializable(with = AuthenticateTargetKindSerializer::class)
@JvmInline
value class AuthenticateTargetKind(val rawValue: String) {
    companion object {
        val MCP_SERVER: AuthenticateTargetKind = AuthenticateTargetKind("mcpServer")
        /**
         * A {@link ModelSourceAuthenticateTarget}.
         */
        val MODEL_SOURCE: AuthenticateTargetKind = AuthenticateTargetKind("modelSource")
    }
}

internal object AuthenticateTargetKindSerializer : KSerializer<AuthenticateTargetKind> {
    override val descriptor: SerialDescriptor =
        PrimitiveSerialDescriptor("AuthenticateTargetKind", PrimitiveKind.STRING)
    override fun serialize(encoder: Encoder, value: AuthenticateTargetKind) {
        encoder.encodeString(value.rawValue)
    }
    override fun deserialize(decoder: Decoder): AuthenticateTargetKind =
        AuthenticateTargetKind(decoder.decodeString())
}

/**
 * Severity of a finding reported by {@link ValidateAutomationParams | `validateAutomation`}.
 */
@Serializable(with = AutomationProblemSeveritySerializer::class)
@JvmInline
value class AutomationProblemSeverity(val rawValue: String) {
    companion object {
        /**
         * The host would reject the definition on create or update.
         */
        val ERROR: AutomationProblemSeverity = AutomationProblemSeverity("error")
        /**
         * The host would accept the definition, but the user should be informed.
         */
        val WARNING: AutomationProblemSeverity = AutomationProblemSeverity("warning")
    }
}

internal object AutomationProblemSeveritySerializer : KSerializer<AutomationProblemSeverity> {
    override val descriptor: SerialDescriptor =
        PrimitiveSerialDescriptor("AutomationProblemSeverity", PrimitiveKind.STRING)
    override fun serialize(encoder: Encoder, value: AutomationProblemSeverity) {
        encoder.encodeString(value.rawValue)
    }
    override fun deserialize(decoder: Decoder): AutomationProblemSeverity =
        AutomationProblemSeverity(decoder.decodeString())
}

/**
 * Whether the model may, must, or must not call a tool.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable(with = ModelToolModeSerializer::class)
@JvmInline
value class ModelToolMode(val rawValue: String) {
    companion object {
        /**
         * The model decides whether to call a tool.
         */
        val AUTO: ModelToolMode = ModelToolMode("auto")
        /**
         * The model MUST call a tool. Needs at least one tool. A host that can't
         * make the model call a tool rejects this mode with `InvalidParams`, and
         * never treats it as `auto`.
         */
        val REQUIRED: ModelToolMode = ModelToolMode("required")
        /**
         * The model doesn't call tools, even though `tools` describes them.
         */
        val NONE: ModelToolMode = ModelToolMode("none")
    }
}

internal object ModelToolModeSerializer : KSerializer<ModelToolMode> {
    override val descriptor: SerialDescriptor =
        PrimitiveSerialDescriptor("ModelToolMode", PrimitiveKind.STRING)
    override fun serialize(encoder: Encoder, value: ModelToolMode) {
        encoder.encodeString(value.rawValue)
    }
    override fun deserialize(decoder: Decoder): ModelToolMode =
        ModelToolMode(decoder.decodeString())
}

/**
 * Discriminant for {@link ModelRequester}.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable(with = ModelRequesterKindSerializer::class)
@JvmInline
value class ModelRequesterKind(val rawValue: String) {
    companion object {
        /**
         * A feature of the client itself.
         */
        val CLIENT: ModelRequesterKind = ModelRequesterKind("client")
        /**
         * An extension or plugin running in the client.
         */
        val EXTENSION: ModelRequesterKind = ModelRequesterKind("extension")
        /**
         * An MCP server the client runs, asking for sampling.
         */
        val MCP_SERVER: ModelRequesterKind = ModelRequesterKind("mcpServer")
    }
}

internal object ModelRequesterKindSerializer : KSerializer<ModelRequesterKind> {
    override val descriptor: SerialDescriptor =
        PrimitiveSerialDescriptor("ModelRequesterKind", PrimitiveKind.STRING)
    override fun serialize(encoder: Encoder, value: ModelRequesterKind) {
        encoder.encodeString(value.rawValue)
    }
    override fun deserialize(decoder: Decoder): ModelRequesterKind =
        ModelRequesterKind(decoder.decodeString())
}

// ─── Command Types ──────────────────────────────────────────────────────────

/**
 * Copies source history through a completed turn into the new chat.
 */
@Serializable(with = ForkChatSourceSerializer::class)
data class ForkChatSource(
    /**
     * URI of the existing source chat.
     */
    val chat: URI,
    /**
     * Completed turn identifier in the source chat.
     *
     * Content through this turn is copied into the new chat's visible `turns`.
     */
    val turnId: String,

) {
    val kind: ChatSourceKind
        get() = ChatSourceKind.FORK
}

@Serializable
private data class ForkChatSourceWire(
    val kind: ChatSourceKind,
    val chat: URI,
    val turnId: String,
)

internal object ForkChatSourceSerializer : KSerializer<ForkChatSource> {
    override val descriptor: SerialDescriptor = ForkChatSourceWire.serializer().descriptor

    override fun deserialize(decoder: Decoder): ForkChatSource {
        val input = decoder as? JsonDecoder
            ?: error("ForkChatSource can only be deserialized from JSON")
        val wire = input.json.decodeFromJsonElement(ForkChatSourceWire.serializer(), input.decodeJsonElement())
        if (wire.kind != ChatSourceKind.FORK) {
            error("Expected ForkChatSource kind fork")
        }
        return ForkChatSource(chat = wire.chat, turnId = wire.turnId)
    }

    override fun serialize(encoder: Encoder, value: ForkChatSource) {
        val output = encoder as? JsonEncoder
            ?: error("ForkChatSource can only be serialized to JSON")
        val element = output.json.encodeToJsonElement(
            ForkChatSourceWire.serializer(),
            ForkChatSourceWire(kind = ChatSourceKind.FORK, chat = value.chat, turnId = value.turnId),
        )
        output.encodeJsonElement(element)
    }
}

/**
 * Supplies source context to a new side chat without copying it into the side
 * chat's visible history.
 */
@Serializable(with = SideChatSourceSerializer::class)
data class SideChatSource(
    /**
     * URI of the existing source chat.
     */
    val chat: URI,
    /**
     * Stable source-turn identifier in the source chat.
     *
     * Hosts resolve this id against the source chat's current `activeTurn` or its
     * retained `turns` when accepting `createChat`. If it names the current
     * active turn, the host snapshots the source chat's retained history plus
     * that turn's current user message and any partial assistant response already
     * available. Once that turn later becomes historical, it is still referenced
     * by this same identifier.
     */
    val turnId: String,
    /**
     * Optional immutable selected-text snapshot to carry into the created side
     * chat's origin.
     */
    val selection: SideChatSelection? = null,

) {
    val kind: ChatSourceKind
        get() = ChatSourceKind.SIDE_CHAT
}

@Serializable
private data class SideChatSourceWire(
    val kind: ChatSourceKind,
    val chat: URI,
    val turnId: String,
    val selection: SideChatSelection? = null,
)

internal object SideChatSourceSerializer : KSerializer<SideChatSource> {
    override val descriptor: SerialDescriptor = SideChatSourceWire.serializer().descriptor

    override fun deserialize(decoder: Decoder): SideChatSource {
        val input = decoder as? JsonDecoder
            ?: error("SideChatSource can only be deserialized from JSON")
        val wire = input.json.decodeFromJsonElement(SideChatSourceWire.serializer(), input.decodeJsonElement())
        if (wire.kind != ChatSourceKind.SIDE_CHAT) {
            error("Expected SideChatSource kind sideChat")
        }
        return SideChatSource(chat = wire.chat, turnId = wire.turnId, selection = wire.selection)
    }

    override fun serialize(encoder: Encoder, value: SideChatSource) {
        val output = encoder as? JsonEncoder
            ?: error("SideChatSource can only be serialized to JSON")
        val element = output.json.encodeToJsonElement(
            SideChatSourceWire.serializer(),
            SideChatSourceWire(kind = ChatSourceKind.SIDE_CHAT, chat = value.chat, turnId = value.turnId, selection = value.selection),
        )
        output.encodeJsonElement(element)
    }
}

/**
 * Opens a TCP connection from the host to a destination on the host's network.
 *
 * The client chooses the channel URI. This command does not subscribe: after it
 * succeeds, the client subscribes to the channel with windowed delivery. The
 * host MUST NOT send data for the channel before that subscription, and MUST
 * limit how much destination data it buffers and how long it keeps a
 * connection that is never subscribed to.
 *
 * The client MUST NOT send this command unless `InitializeResult.tcpConnections`
 * is present. If the channel URI is already in use, the host returns
 * `AlreadyExists` and MUST NOT replace the existing connection. If the host
 * cannot open the connection, it returns `TcpConnectionOpenFailed`.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class CreateTcpConnectionParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * A DNS name or IP address, resolved on the host's network. Not a URL.
     */
    val host: String,
    /**
     * The destination port.
     */
    val port: Long
)

/**
 * Result of the `createTcpConnection` command.
 *
 * An empty object on success.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
class CreateTcpConnectionResult

@Serializable
data class InitializeParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Protocol versions the client is willing to speak, ordered from most
     * preferred to least preferred. Each entry is a [SemVer](https://semver.org)
     * `MAJOR.MINOR.PATCH` string (e.g. `"0.1.0"`).
     *
     * The server selects the highest offered SemVer within its supported
     * caret-compatible ranges and returns that exact entry as
     * `InitializeResult.protocolVersion`.
     * If the server cannot speak any of the offered versions, it MUST return
     * error code `-32005` (`UnsupportedProtocolVersion`) with required
     * `UnsupportedProtocolVersionErrorData` containing `supportedVersions`.
     */
    val protocolVersions: List<String>,
    /**
     * Unique client identifier
     */
    val clientId: String,
    /**
     * Optional identity of the client implementation (name and version).
     * Informational only — see {@link Implementation} for how it may and may not
     * be used. Distinct from {@link InitializeParams.clientId | `clientId`},
     * which is an opaque per-connection identifier used for reconnection, not a
     * human-readable implementation name.
     */
    val clientInfo: Implementation? = null,
    /**
     * URIs to subscribe to during handshake
     */
    val initialSubscriptions: List<String>? = null,
    /**
     * IETF BCP 47 language tag indicating the client's preferred locale
     * (e.g. `"en-US"`, `"ja"`). The server SHOULD use this to localise
     * user-facing strings such as confirmation option labels.
     */
    val locale: String? = null,
    /**
     * Optional client capability declarations.
     *
     * Servers SHOULD only advertise features whose corresponding client
     * capability is set here. Absent means "not declared" — the server
     * MUST assume the client does not support the feature.
     */
    val capabilities: ClientCapabilities? = null
)

@Serializable
data class HostEnvironment(
    /**
     * Authoritative native path grammar for resources in this environment.
     *
     * Clients parsing or formatting native paths MUST use this field instead of
     * inferring path semantics from their local environment.
     */
    val pathStyle: PathStyle? = null
)

@Serializable
data class InitializeResult(
    /**
     * Protocol version selected by the server. MUST be one of the entries in
     * `InitializeParams.protocolVersions`. Formatted as a [SemVer](https://semver.org)
     * `MAJOR.MINOR.PATCH` string (e.g. `"0.1.0"`).
     */
    val protocolVersion: String,
    /**
     * Current server sequence number
     */
    val serverSeq: Long,
    /**
     * Optional identity of the server implementation (name and version).
     * Informational only — see {@link Implementation} for how it may and may not
     * be used. Whereas {@link InitializeResult.protocolVersion | `protocolVersion`}
     * identifies the negotiated protocol, `serverInfo` identifies the host
     * software behind it.
     */
    val serverInfo: Implementation? = null,
    /**
     * Optional implementation-specific extension metadata advertised by the host.
     *
     * Hosts and clients MAY agree on namespaced keys for capabilities that are not
     * part of the standardized protocol. Clients MUST ignore keys they do not
     * understand. Capabilities needed for interoperable behavior SHOULD use typed
     * fields on {@link InitializeResult} instead.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Snapshots for each `initialSubscriptions` URI. The server MAY leave out a
     * channel whose state has no fields ({@link EmptyState}).
     */
    val snapshots: List<Snapshot>,
    /**
     * Default execution environment exposed by this host connection.
     *
     * Absence means no environment metadata is available.
     */
    val environment: HostEnvironment? = null,
    /**
     * Suggested default directory for remote filesystem browsing
     */
    val defaultDirectory: String? = null,
    /**
     * Characters that, when typed in a {@link Message} input, SHOULD cause
     * the client to issue a `completions` request with
     * {@link CompletionItemKind.UserMessage}. Typically includes characters like
     * `'@'` or `'/'`.
     */
    val completionTriggerCharacters: List<String>? = null,
    /**
     * Prefix that the host recognizes at the start of a user {@link Message.text}
     * as a shorthand for executing the remainder as a terminal command. Currently
     * the standardized convention is `"!"`; absence means the host does not
     * support command prefixes.
     */
    val terminalCommandPrefix: String? = null,
    /**
     * OTLP telemetry channels the host emits, if any. Each populated field is
     * either a literal `ahp-otlp:` channel URI or an RFC 6570 URI template a
     * client expands before subscribing (currently only the `logs` channel
     * defines a template variable, `{level}`, for subscriber-side severity
     * filtering). Clients MAY ignore signals they cannot process.
     */
    val telemetry: TelemetryCapabilities? = null,
    /**
     * Host-owned automation support. Presence means clients may subscribe to
     * `ahp-automations://` for {@link AutomationState}; absence means the
     * host does not expose an automation catalogue or automation commands.
     */
    val automations: AutomationCapabilities? = null,
    /**
     * Present when the host supports `createTcpConnection`, which opens a TCP
     * connection on the host's network for the client to forward.
     *
     * Stability: 1.0 - Early development.
     */
    val tcpConnections: TcpConnectionsCapability? = null,
    /**
     * Present when the host supports `createSearch`, which searches files,
     * sessions, and chats and streams the results on an `ahp-search:` channel.
     *
     * Stability: 1.0 - Early development.
     */
    val search: SearchCapability? = null,
    /**
     * Present when chats in one session may be backed by different agent
     * providers (see {@link CreateChatParams.provider} and
     * {@link ChatState.provider}).
     * Clients MUST NOT send `CreateChatParams.provider` without it.
     *
     * Stability: 1.0 - Early development.
     */
    val multipleChatProviders: MultipleChatProvidersCapability? = null
)

@Serializable
data class ClientCapabilities(
    /**
     * Client can render
     * [MCP Apps](https://github.com/modelcontextprotocol/ext-apps) — i.e.
     * it can host the View sandbox, run the `ui/​*` protocol against it,
     * and forward `mcp://`-channel traffic on the App's behalf.
     *
     * Hosts SHOULD only populate
     * {@link McpServerCustomization.mcpApp | `McpServerCustomization.mcpApp`}
     * (and expose the corresponding
     * {@link McpServerCustomization.channel | `mcp://` channel}) when this
     * capability is declared. Clients that omit it MUST treat
     * App-bearing tool calls as ordinary MCP tool calls.
     */
    val mcpApps: Map<String, JsonElement>? = null,
    /**
     * Client understands {@link DeferredTurn} entries in
     * {@link ChatState.turns | `ChatState.turns`} and can request their responses with
     * {@link FetchDeferredTurnsParams | `fetchDeferredTurns`}.
     *
     * Hosts MAY then defer any completed turn they send this client. Hosts
     * MUST NOT send deferred turns to clients that omit this capability.
     *
     * Stability: 1.0 - Early development.
     */
    val deferredTurns: DeferredTurnsCapability? = null,
    /**
     * Client understands repository-scoped changesets. It reads
     * {@link SessionState.repositories} and {@link ChatState.repositories}, and
     * expands the `{repositoryId}` variable of a {@link Changeset.uriTemplate}.
     *
     * Hosts MUST NOT advertise templates with this variable to clients that
     * omit this capability. Those clients keep receiving static `branch` and
     * `uncommitted` changesets. A client that declares it, connected to a host
     * that doesn't list `repositories`, uses the static changesets too.
     *
     * Stability: 1.0 - Early development.
     */
    val repositoryChangesets: RepositoryChangesetsCapability? = null
)

/**
 * Presence-only client capability for {@link ClientCapabilities.deferredTurns}.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
class DeferredTurnsCapability

/**
 * Presence-only client capability for
 * {@link ClientCapabilities.repositoryChangesets}.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
class RepositoryChangesetsCapability

@Serializable
data class AutomationCapabilities(
    /**
     * Present when clients may dispatch {@link AutomationCreateRequestedAction}.
     */
    val create: AutomationCreateCapability? = null,
    /**
     * Present when definitions may contain {@link AutomationScheduleTrigger | schedule triggers}.
     */
    val schedules: AutomationScheduleCapabilities? = null,
    /**
     * Present when definitions may contain {@link AutomationOneTimeTrigger | one-time triggers}.
     */
    val oneTime: AutomationOneTimeCapability? = null,
    /**
     * Present when clients may request cancellation of `pending` or `running`
     * automation runs.
     */
    val runCancellation: AutomationRunCancellationCapability? = null,
    /**
     * Maximum terminal entries retained in {@link AutomationEntry.runs}. Active
     * runs are not counted toward the limit. Absence means the retention limit is
     * implementation-defined.
     */
    val runHistoryLimit: Long? = null,
    /**
     * Present when {@link AutomationSessionTemplate.customizations} may contain
     * client plugins for the host to capture.
     */
    val customizations: AutomationCustomizationsCapability? = null,
    /**
     * Present when definitions may set {@link AutomationDefinition.target}.
     * Absence means each run creates a session.
     */
    val targets: AutomationTargetsCapabilities? = null,
    /**
     * Present when the host supports {@link ValidateAutomationParams | `validateAutomation`}
     * for side-effect-free validation and normalization of prospective automation definitions.
     */
    val validate: AutomationValidateCapability? = null
)

@Serializable
class AutomationCreateCapability

@Serializable
class AutomationValidateCapability

@Serializable
data class AutomationScheduleCapabilities(
    /**
     * Smallest permitted interval between consecutive occurrences produced by
     * {@link AutomationSchedule.expression}. Omission means no restriction beyond
     * the cron format's one-minute resolution.
     */
    val minIntervalMinutes: Long? = null
)

@Serializable
class AutomationRunCancellationCapability

@Serializable
class AutomationCustomizationsCapability

@Serializable
data class AutomationTargetsCapabilities(
    /**
     * Present when {@link AutomationDefinition.target} may be an
     * {@link AutomationPreviousSessionTarget}. Clients SHOULD NOT author that
     * target when this is absent.
     */
    val previousSession: AutomationPreviousSessionTargetCapability? = null,
    /**
     * Present when {@link AutomationDefinition.target} may be an
     * {@link AutomationChatTarget}. Clients SHOULD NOT author that target when
     * this is absent.
     */
    val chat: AutomationChatTargetCapability? = null
)

@Serializable
class AutomationPreviousSessionTargetCapability

@Serializable
class AutomationChatTargetCapability

@Serializable
class AutomationOneTimeCapability

/**
 * Presence capability for {@link InitializeResult.multipleChatProviders}.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
class MultipleChatProvidersCapability

@Serializable
data class Implementation(
    /**
     * Implementation name, e.g. a product or package identifier.
     */
    val name: String,
    /**
     * Implementation version. A [SemVer](https://semver.org) string is
     * recommended but not required.
     */
    val version: String? = null,
    /**
     * Optional human-readable display name.
     */
    val title: String? = null
)

@Serializable
data class ReconnectParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Client identifier from the original connection
     */
    val clientId: String,
    /**
     * Last `serverSeq` the client received
     */
    val lastSeenServerSeq: Long,
    /**
     * URIs the client was subscribed to
     */
    val subscriptions: List<String>,
    /**
     * Windowed subscriptions that the client wants to keep. Each channel MUST
     * also be in `subscriptions` and MUST appear only once. These subscriptions
     * are not included in the result's `actions` or `snapshots`.
     *
     * Stability: 1.0 - Early development.
     */
    val windows: ChannelDeliveryResumeOptions? = null
)

@Serializable
data class ReconnectReplayResult(
    /**
     * Discriminant
     */
    val type: ReconnectResultType,
    /**
     * Missed action envelopes since `lastSeenServerSeq`
     */
    val actions: List<ActionEnvelope>,
    /**
     * URIs from `ReconnectParams.subscriptions` that the server cannot resume.
     * This includes resources that no longer exist (e.g. disposed sessions or
     * terminals) as well as resources the client is no longer permitted to
     * observe. Clients SHOULD drop these from their local subscription set.
     */
    val missing: List<String>,
    /**
     * Windowed subscriptions that the server kept. Their data is sent separately.
     * The server MUST omit this field unless the request contained `windows`,
     * and MUST list only channels from the request.
     *
     * Stability: 1.0 - Early development.
     */
    val windows: ChannelDeliveryResumeResult? = null
)

@Serializable
data class ReconnectSnapshotResult(
    /**
     * Discriminant
     */
    val type: ReconnectResultType,
    /**
     * Fresh snapshots for each resumed ordinary subscription. Windowed
     * subscriptions are not included; they recover through their own data
     * messages, as described by `windows`. The server MAY leave out a channel
     * whose state has no fields ({@link EmptyState}).
     */
    val snapshots: List<Snapshot>,
    /**
     * Windowed subscriptions that the server kept. Each one has its own
     * `recovery` value, which does not depend on this result's type. The server
     * MUST omit this field unless the request contained `windows`, and MUST list
     * only channels from the request.
     *
     * Stability: 1.0 - Early development.
     */
    val windows: ChannelDeliveryResumeResult? = null
)

/**
 * One windowed subscription that the client wants to keep after reconnection.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class ChannelDeliveryResumeParams(
    /**
     * The URI of the windowed subscription.
     */
    val channel: String,
    /**
     * The client's offer of limits for the new connection, as in `subscribe`.
     * The subscription's counters start at zero on the new connection.
     */
    val flowControl: SubscriptionFlowControlOptions,
    /**
     * The `serverSeq` of the last action or observed state that the client
     * applied, or kept for processing, on this channel. Parsing an action is not enough. Required for
     * replay recovery; absent for channels that resume only with new data.
     */
    val lastAppliedServerSeq: Long? = null
)

/**
 * Windowed subscriptions that the client wants to keep after reconnection.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class ChannelDeliveryResumeOptions(
    val items: List<ChannelDeliveryResumeParams>
)

/**
 * Windowed subscriptions that the server kept after reconnection.
 *
 * A requested channel that is not listed was not kept. For each kept
 * subscription, both peers start their counters at zero on the new connection,
 * and credit counts only data received on that connection. Sequence numbers
 * decide what is sent again.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class ChannelDeliveryResumeResult(
    val items: List<ResumedChannelSubscription>
)

/**
 * A client's offer of windowed delivery.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class SubscriptionFlowControlOptions(
    /**
     * The largest limits that the client accepts for data that it receives. The
     * server MAY accept lower values, and MUST NOT accept higher values.
     */
    val receive: ChannelReceiveLimits
)

@Serializable
data class SubscribeParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Asks the server to limit how long it holds updates. If absent, the server
     * uses its default behavior.
     */
    val delivery: SubscriptionDeliveryOptions? = null,
    /**
     * Asks for a smaller snapshot. A server that does not support the requested
     * view ignores it. Clients MUST accept more state than they requested.
     */
    val view: SubscribeView? = null,
    /**
     * Offers windowed delivery for this subscription. The server accepts by
     * returning `flowControl` in the result. If the result does not contain
     * `flowControl`, the subscription uses ordinary delivery.
     *
     * Stability: 1.0 - Early development.
     */
    val flowControl: SubscriptionFlowControlOptions? = null
)

@Serializable
data class SubscribeView(
    /**
     * Advisory number of most-recent completed turns to expose in a chat
     * snapshot.
     *
     * Servers MAY return more or fewer turns than requested. When omitted, the
     * host MUST return all retained turns. When older turns remain available, the
     * returned {@link ChatState} carries `turnsNextCursor`; clients pass that
     * cursor to `fetchTurns` to ask the host to page more turns into the chat
     * state.
     *
     * Clients that declare
     * {@link ClientCapabilities.deferredTurns | `deferredTurns`} SHOULD omit this
     * field and read history through deferred turns instead.
     *
     * Stability: 3 - Legacy.
     */
    val turns: Long? = null
)

@Serializable
data class SubscriptionDeliveryOptions(
    /**
     * The longest time, in milliseconds, that the server should hold updates for
     * this subscription in order to combine them. The server MUST NOT combine
     * updates unless the combined update produces the same state and the client
     * still receives every event that the channel requires. A value of `0` asks
     * the server not to delay updates.
     */
    val maxLatencyMs: Long? = null
)

@Serializable
data class SubscribeResult(
    /**
     * Snapshot of the subscribed channel's state. Present with ordinary delivery,
     * except that the server MAY omit it for a channel whose state has no fields
     * ({@link EmptyState}). With windowed delivery, the snapshot is sent in a
     * `channel/snapshot` notification instead.
     */
    val snapshot: Snapshot? = null,
    /**
     * The limits that the server accepted for windowed delivery. The server sends
     * this result before any data message for the subscription. The client MUST be
     * ready to process data messages as soon as it receives this result, and can
     * send data messages without waiting for the snapshot.
     *
     * Stability: 1.0 - Early development.
     */
    val flowControl: ChannelFlowControl? = null
)

@Serializable
data class CreateSessionParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Agent provider ID
     */
    val provider: String? = null,
    /**
     * The working directories the session's agent is granted tool access to.
     * A session may span multiple directories; they are equal peers except when
     * the agent advertises a protected-primary capability. An
     * {@link MultipleWorkingDirectoriesCapability.immutablePrimary | immutable
     * primary} is fixed, while a
     * {@link MultipleWorkingDirectoriesCapability.primaryReplacement | replaceable
     * primary} is changed only with `session/workingDirectoryReplaced`.
     *
     * A client MUST NOT supply more than one entry unless the agent advertises
     * {@link AgentCapabilities.multipleWorkingDirectories}; a server without that
     * capability treats only the first entry as the session's working directory
     * and ignores the rest. Dispatch working-directory actions to change the set
     * after the session has started.
     */
    val workingDirectories: List<String>? = null,
    /**
     * Agent-specific configuration values collected via `resolveSessionConfig`.
     * Keys and values correspond to the schema returned by the server.
     */
    val config: Map<String, JsonElement>? = null,
    /**
     * Eagerly claim an active client role for the new session.
     *
     * When provided, the server initializes the session with this client as an
     * active client, equivalent to dispatching a `session/activeClientSet`
     * action immediately after creation. The `clientId` MUST match the
     * `clientId` the creating client supplied in `initialize`.
     */
    val activeClient: SessionActiveClient? = null,
    /**
     * Opt-in progress token. When set, the client is offering to receive
     * `progress` notifications (see `ProgressParams`) for any long-running work
     * the server does to bring this session up — most notably the lazy,
     * first-use download of the provider's native SDK. The server echoes this
     * exact token on every `progress` frame so the client can correlate it to
     * this `createSession` call (and the UI awaiting it).
     *
     * The token MUST be unique across the client's active requests. The server
     * MAY ignore it (e.g. when nothing long-running is needed), in which case no
     * `progress` notifications are emitted.
     */
    val progressToken: String? = null
)

@Serializable
data class DisposeSessionParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null
)

@Serializable
data class CreateChatParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Chat URI (client-chosen, e.g. `ahp-chat:/<uuid>`).
     */
    val chat: String,
    /**
     * Optional initial message for the new chat.
     */
    val initialMessage: Message? = null,
    /**
     * Optional source chat and source turn.
     *
     * The source chat MUST belong to this session. Clients MUST only request
     * `kind: "fork"` when the selected agent advertises
     * `capabilities.multipleChats.fork`, and `kind: "sideChat"` when the
     * selected agent advertises `capabilities.multipleChats.sideChat`. Both
     * source forms carry a stable top-level `turnId`. Forks target completed
     * turns. Side chats also carry a stable `turnId`, which the host resolves
     * against the source chat's current active turn or retained history. If it
     * resolves to the active turn, the host snapshots the currently available
     * partial response when accepting `createChat`. When
     * `source.kind === "sideChat"` and `source.selection` is present, the host
     * also snapshots and preserves that exact selected text in the created chat's
     * origin; any `responsePartId` there is provenance only, not a live range.
     */
    val source: ChatSource? = null,
    /**
     * Initial working-directory subset for this chat. Every entry MUST be
     * present in the owning session's `workingDirectories`; the server MUST
     * reject any entry that is not. When absent, the chat inherits the full
     * session set. Forked chats (those whose `source.kind` is `"fork"`) inherit
     * the source chat's `workingDirectories`; this field is ignored for forks.
     *
     * A client MUST NOT supply this field unless the agent advertises
     * {@link AgentCapabilities.multipleWorkingDirectories}.
     */
    val workingDirectories: List<String>? = null,
    /**
     * Client-selected initial display title for the new chat.
     */
    val title: String? = null,
    /**
     * Agent provider ID for the new chat. Absent means the session's agent
     * provider.
     *
     * Requires {@link InitializeResult.multipleChatProviders}. Hosts reject with
     * `InvalidParams` an agent provider that is not in the root state's `agents`
     * or that does not advertise `multipleChats`. Forks and side chats
     * (`source` present) continue the source chat's history, so they always use
     * the source chat's agent provider: absent means that agent provider, and a
     * different value is rejected. Agent capability checks for this request use
     * the chat's agent provider.
     *
     * Stability: 1.0 - Early development.
     */
    val provider: String? = null
)

@Serializable
data class DisposeChatParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null
)

@Serializable
data class ChatMoveToSessionDestination(
    /**
     * Discriminant
     */
    val kind: ChatMoveDestinationKind,
    /**
     * Destination session URI.
     */
    val session: String,
    /**
     * Chat after which to place the requested chat.
     *
     * The anchor MUST be a different chat in the destination session. When
     * omitted, the requested chat is placed at the beginning of the catalog.
     */
    val after: String? = null
)

@Serializable
data class ChatMoveToNewSessionDestination(
    /**
     * Discriminant
     */
    val kind: ChatMoveDestinationKind
)

@Serializable
data class MoveChatParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Atomic move destination.
     */
    val destination: ChatMoveDestination
)

@Serializable
data class MoveChatResult(
    /**
     * Authoritative owning session URI after the move.
     */
    val session: String
)

@Serializable
data class ListSessionsParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Maximum number of entries to return in this page. The server SHOULD respect
     * this bound but MAY return fewer entries and MAY impose its own upper cap.
     * Omit to let the server choose the page size.
     */
    val limit: Long? = null,
    /**
     * Opaque pagination cursor from a previous {@link PaginatedResult.nextCursor}.
     * Omit to fetch the first page. Cursors are server-defined and MUST be treated
     * as opaque — do not parse, modify, or persist them across connections. An
     * unrecognised cursor SHOULD be rejected with an `InvalidParams` error.
     */
    val cursor: String? = null
)

@Serializable
data class ListSessionsResult(
    /**
     * Opaque cursor for the next page. Present when more entries exist beyond the
     * returned page; absent signals the end of the collection. Pass it back as
     * {@link PaginatedParams.cursor} to fetch the following page.
     */
    val nextCursor: String? = null,
    /**
     * The list of session summaries. The server SHOULD order them
     * most-recently-modified first.
     */
    val items: List<SessionSummary>
)

@Serializable
data class ResourceReadParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Content URI to read, such as one from a `ContentRef`
     */
    val uri: String,
    /**
     * Preferred encoding for the returned data (default: server-chosen)
     */
    val encoding: ContentEncoding? = null,
    /**
     * Byte offset to start reading at. Defaults to `0`. A receiver that does
     * not honor byte ranges ignores it and returns the whole resource.
     */
    val position: Long? = null,
    /**
     * Maximum number of bytes to return from {@link position}. Defaults to the
     * rest of the resource. A receiver that does not honor byte ranges ignores
     * it and returns the whole resource.
     */
    val length: Long? = null
)

@Serializable
data class ResourceReadResult(
    /**
     * Content encoded as a string
     */
    val data: String,
    /**
     * How `data` is encoded
     */
    val encoding: ContentEncoding,
    /**
     * Content type (e.g. `"image/png"`, `"text/plain"`)
     */
    val contentType: String? = null,
    /**
     * Total size of the resource in bytes. Present if and only if the receiver
     * honored the byte range in {@link ResourceReadParams.position} and
     * {@link ResourceReadParams.length}; when absent, `data` is the whole
     * resource.
     */
    val size: Long? = null
)

@Serializable
data class ResourceWriteParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Target file URI on the server filesystem
     */
    val uri: String,
    /**
     * Content encoded as a string
     */
    val data: String,
    /**
     * How `data` is encoded
     */
    val encoding: ContentEncoding,
    /**
     * Content type (e.g. `"text/plain"`, `"image/png"`)
     */
    val contentType: String? = null,
    /**
     * If `true`, the server MUST fail if the file already exists instead of
     * overwriting it. Useful for safe creation of new files.
     */
    val createOnly: Boolean? = null,
    /**
     * How `data` is placed within the target file. Defaults to `'truncate'`
     * (full overwrite) when omitted. See {@link ResourceWriteMode} for the
     * meaning of each mode and how it interprets {@link position}.
     */
    val mode: ResourceWriteMode? = null,
    /**
     * Byte offset interpreted according to {@link mode}. Defaults to `0`.
     * - `truncate`: offset from the start of the file at which to truncate
     * before writing.
     * - `append`: bytes back from EOF at which to insert `data`.
     * - `insert`: offset from the start of the file at which to splice in
     * `data`.
     */
    val position: Long? = null,
    /**
     * Optimistic-concurrency token previously returned by
     * {@link ResourceResolveResult.etag}. When set, the server MUST fail with
     * `Conflict` if the current `etag` does not match — preventing lost
     * updates between a `resourceResolve` and a subsequent `resourceWrite`.
     */
    val ifMatch: String? = null
)

@Serializable
class ResourceWriteResult

@Serializable
data class ResourceListParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Directory URI on the server filesystem
     */
    val uri: String
)

@Serializable
data class ResourceListResult(
    /**
     * Entries directly contained in the requested directory
     */
    val entries: List<DirectoryEntry>
)

@Serializable
data class DirectoryEntry(
    /**
     * Base name of the entry
     */
    val name: String,
    /**
     * Whether the entry is a file or directory.
     *
     * For a symbolic link (`isSymlink: true`), this reports the resolved target
     * kind when known and permitted by the receiver's access policy, or `'file'`
     * as a non-expandable fallback when the target was not inspected or could
     * not be resolved or accessed.
     */
    val type: String,
    /**
     * Whether the entry is a symbolic link. Callers that need target resolution
     * or canonical URIs SHOULD use `resourceResolve`.
     */
    val isSymlink: Boolean? = null
)

@Serializable
data class ResourceCopyParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Source URI to copy from
     */
    val source: String,
    /**
     * Destination URI to copy to
     */
    val destination: String,
    /**
     * If `true`, the server MUST fail if the destination already exists instead
     * of overwriting it.
     */
    val failIfExists: Boolean? = null
)

@Serializable
class ResourceCopyResult

@Serializable
data class ResourceDeleteParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * URI of the resource to delete
     */
    val uri: String,
    /**
     * If `true` and the target is a directory, delete it and all its contents
     * recursively. If `false` (default), deleting a non-empty directory MUST fail.
     */
    val recursive: Boolean? = null
)

@Serializable
class ResourceDeleteResult

@Serializable
data class ResourceMoveParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Source URI to move from
     */
    val source: String,
    /**
     * Destination URI to move to
     */
    val destination: String,
    /**
     * If `true`, the server MUST fail if the destination already exists instead
     * of overwriting it.
     */
    val failIfExists: Boolean? = null
)

@Serializable
class ResourceMoveResult

@Serializable
data class ResourceResolveParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * URI to resolve
     */
    val uri: String,
    /**
     * When `true` (default), follow symlinks and report the metadata of the
     * link target — and set `uri` in the result to the canonical (realpath)
     * URI. When `false`, stat the link itself (lstat semantics) and report
     * `type: 'symlink'`.
     */
    val followSymlinks: Boolean? = null
)

@Serializable
data class ResourceResolveResult(
    /**
     * Canonical URI after symlink resolution. Equal to the requested URI when
     * `followSymlinks` is `false` or the URI does not traverse a symlink.
     */
    val uri: String,
    /**
     * Resource kind.
     */
    val type: ResourceType,
    /**
     * Size in bytes. Omitted for directories when the provider cannot
     * cheaply compute it.
     */
    val size: Long? = null,
    /**
     * Last-modified time in ISO 8601 format, when known.
     */
    val mtime: String? = null,
    /**
     * Creation time in ISO 8601 format, when known.
     */
    val ctime: String? = null,
    /**
     * Sniffed MIME type, when known (e.g. `"text/plain"`, `"image/png"`).
     */
    val contentType: String? = null,
    /**
     * Opaque per-provider version token. When present, pass it as
     * {@link ResourceWriteParams.ifMatch} on a subsequent `resourceWrite` to
     * detect concurrent modifications.
     */
    val etag: String? = null
)

@Serializable
data class ResourceMkdirParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Directory URI to create (parents created as needed).
     */
    val uri: String
)

@Serializable
class ResourceMkdirResult

@Serializable
data class ResourceRequestParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Resource URI being requested. Typically a `file:` URI on the receiver's
     * filesystem, but any URI scheme that the receiver mediates access to is
     * allowed.
     */
    val uri: String,
    /**
     * Whether the caller needs read access to the resource.
     */
    val read: Boolean? = null,
    /**
     * Whether the caller needs write access to the resource.
     */
    val write: Boolean? = null
)

@Serializable
class ResourceRequestResult

@Serializable
data class CreateResourceWatchParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * URI to watch.
     */
    val uri: String,
    /**
     * If `true`, the receiver MUST report changes for descendants of `uri`.
     * If `false` (default), only changes to `uri` itself — and, when `uri`
     * is a directory, its direct children — are reported.
     */
    val recursive: Boolean? = null,
    /**
     * Glob patterns or paths relative to `uri` to exclude from reporting.
     * Wrapped in `{ items }` for forward compatibility.
     */
    val excludes: JsonElement? = null,
    /**
     * Glob patterns or paths relative to `uri` to restrict reporting to.
     * Omit to report every change under `uri` subject to `excludes`.
     * Wrapped in `{ items }` for forward compatibility.
     */
    val includes: JsonElement? = null
)

@Serializable
data class CreateResourceWatchResult(
    /**
     * Receiver-assigned watch channel URI (`ahp-resource-watch:/<id>`). The
     * caller subscribes to this URI to start receiving change events and
     * unsubscribes to release the watcher.
     */
    val channel: String
)

/**
 * Starts a search on the host.
 *
 * The client chooses the channel URI and then subscribes to it to receive the
 * search's {@link SearchState} and its results. The client replaces the query
 * by dispatching {@link SearchQueryChangedAction | `search/queryChanged`},
 * and cancels the search by unsubscribing.
 *
 * The client MUST NOT send this command unless `InitializeResult.search` is
 * present, and MUST NOT include a target whose kind is not listed in
 * {@link SearchCapability.targets}.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class CreateSearchParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * What to search for and where.
     */
    val query: SearchQuery
)

/**
 * Result of the `createSearch` command.
 *
 * An empty object on success.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
class CreateSearchResult

/**
 * Who in the client asked for a model response.
 *
 * The client asserts it and the host can't verify it. It never changes what
 * the model receives. A host uses it only to scope a continuation, to apply
 * per-requester policy, and to attribute usage. It grants no access.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class ModelRequester(
    /**
     * What kind of requester this is.
     */
    val kind: ModelRequesterKind,
    /**
     * A stable identifier: the feature's name for `client`, the extension's ID
     * for `extension`, or the server's name for `mcpServer`.
     */
    val id: String,
    /**
     * Human-readable name.
     */
    val displayName: String? = null
)

/**
 * Runs one model call outside any chat.
 *
 * The client chooses the channel URI and subscribes to it to receive the
 * response's {@link ModelResponseState}. Unsubscribing cancels the response.
 * The command validates the call, reserves the channel, and returns; the
 * model call starts once the creating connection's subscription is in place.
 * A client MAY send `subscribe` without waiting for this command's result.
 *
 * The host sends the model the client's messages, tools, and options, and
 * adds no system prompt, tools, or other context of its own. It runs no
 * tools: tool calls go back to the client in the response's parts.
 *
 * The client MUST NOT send this command unless the model's
 * {@link SessionModelInfo.modelResponses} is present, and MUST NOT send images
 * unless the model's {@link SessionModelInfo.supportsVision} is `true`.
 *
 * The client sends this command only on a connection that negotiated protocol
 * version 1.2.0 or later, which introduces model responses. A host doesn't send
 * an older version the `modelResponse/​*` actions, so it rejects the command on
 * such a connection. Root state is shared, so a client on an older connection
 * still sees `modelResponses`, and checks its negotiated version first.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class CreateModelResponseParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * The agent provider whose model runs the call. A model response isn't tied
     * to a session, so this is any agent in {@link RootState.agents}.
     */
    val provider: String,
    /**
     * A model from the agent's `models`, and values for its `configSchema`.
     */
    val model: ModelSelection,
    /**
     * The conversation, oldest first. It has at least one user message, and its
     * last message is a user message. Every message has at least one part.
     */
    val messages: List<ModelMessage>,
    /**
     * Tools the model may call.
     */
    val tools: List<ToolDefinition>? = null,
    /**
     * Whether the model may, must, or must not call a tool. Defaults to `auto`.
     */
    val toolMode: ModelToolMode? = null,
    /**
     * A hint for the most tokens the model should generate. A host SHOULD pass
     * it to the model, and MAY apply a lower limit or enforce it by its own
     * count. A host that can't limit output MAY ignore it. A caller with a
     * deadline unsubscribes when it passes rather than relying on this.
     */
    val maxOutputTokens: Long? = null,
    /**
     * Who in the client asked. It never changes what the model receives; see
     * the host rules for what the host does with it.
     */
    val requester: ModelRequester? = null
)

/**
 * Result of the `createModelResponse` command.
 *
 * An empty object on success.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
class CreateModelResponseResult

/**
 * Requests that the host load older historical turns into a chat state.
 *
 * The command result does not carry turns. Instead, before responding, the host
 * MUST dispatch `chat/turnsLoaded` to insert any loaded turns into the chat
 * channel's `turns` state, ahead of the already-loaded window, and update or
 * clear `turnsNextCursor`.
 *
 * Before applying any operation that references a turn outside the currently
 * loaded window, the host MUST eagerly load enough older turns into state for
 * that operation to reduce against valid state.
 *
 * Hosts MAY load turns as {@link DeferredTurn | deferred} for clients that
 * declared {@link ClientCapabilities.deferredTurns | `deferredTurns`}.
 *
 * Tail-window paging is legacy. It remains supported for 1.x clients, but new
 * clients SHOULD declare `deferredTurns` and read history with
 * {@link FetchDeferredTurnsParams | `fetchDeferredTurns`} instead.
 *
 * Stability: 3 - Legacy.
 */
@Serializable
data class FetchTurnsParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Opaque cursor from `ChatState.turnsNextCursor`.
     *
     * The host MUST reject unrecognised cursors with `InvalidParams`. Omit only
     * when asking the host to opportunistically load its next older page for the
     * chat, if any.
     */
    val cursor: String? = null
)

/**
 * Result of the `fetchTurns` command.
 *
 * Stability: 3 - Legacy.
 */
@Serializable
class FetchTurnsResult

/**
 * Requests the full responses of a range of {@link DeferredTurn | deferred
 * turns} in a chat state.
 *
 * The range runs from `turnId` through `endTurnId`, inclusive, in
 * {@link ChatState.turns | `ChatState.turns`} order. The command result does
 * not carry turns. Instead, before responding, the host MUST dispatch
 * `chat/turnsMaterialized` to replace every deferred turn in the range in place
 * with its full {@link MaterializedTurn}. Full turns in the range are left unchanged.
 *
 * The host MUST reject the request with `InvalidParams` if `turnId` or
 * `endTurnId` is not in the chat state, or if `endTurnId` precedes `turnId`.
 * Hosts MAY also reject ranges that exceed an implementation-defined size limit
 * with `InvalidParams`.
 *
 * Requires {@link ClientCapabilities.deferredTurns | `deferredTurns`}.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class FetchDeferredTurnsParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * ID of the first turn in the range.
     */
    val turnId: String,
    /**
     * ID of the last turn in the range, inclusive. Omit to request only `turnId`.
     */
    val endTurnId: String? = null
)

@Serializable
class FetchDeferredTurnsResult

@Serializable
data class UnsubscribeParams(
    /**
     * Channel URI to unsubscribe from
     */
    val channel: String
)

@Serializable
data class DispatchActionParams(
    /**
     * Channel URI this action targets
     */
    val channel: String,
    /**
     * Client sequence number
     */
    val clientSeq: Long,
    /**
     * The action to dispatch
     */
    val action: StateAction
)

@Serializable
data class McpServerAuthenticateTarget(
    val kind: AuthenticateTargetKind,
    /**
     * Session URI whose `SessionState.customizations` contains the MCP server.
     */
    val session: String,
    /**
     * The server's session-unique `McpServerCustomization.id`, echoed from the
     * customization carrying `McpServerAuthRequiredState` or from
     * `ToolCallAuthRequiredState.contributor.customizationId`.
     */
    val customizationId: String
)

/**
 * A registered model source. The host applies the credential only to that
 * source, and publishes the request's `accountId` as the source's
 * `ModelSource.accountId`.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class ModelSourceAuthenticateTarget(
    val kind: AuthenticateTargetKind,
    /**
     * The source's `ModelSource.id`.
     */
    val modelSourceId: String
)

@Serializable
data class AuthenticateParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * The protected resource identifier. MUST match a `resource` value the
     * server has advertised — via `ProtectedResourceMetadata` in
     * `AgentInfo.protectedResources`, or via a live
     * `McpServerAuthRequiredState.resource`, `ToolCallAuthRequiredState.auth.resource`,
     * or `ModelSource.credentialResource`.
     */
    val resource: String,
    /**
     * Bearer token obtained from the resource's authorization server
     */
    val token: String,
    /**
     * The access token's remaining lifetime, in seconds, when this
     * `authenticate` request is sent. This corresponds to `expires_in` in an
     * OAuth 2.0 token response (RFC 6749 section 5.1).
     *
     * If the client retained the original token response, it MUST subtract the
     * elapsed time before forwarding this value. Omit this field when the
     * authorization server did not supply an expiry or the expiry is otherwise
     * unknown. When supplied, the value MUST be a positive integer.
     *
     * This field is irrelevant when `token` is empty to revoke authentication
     * and SHOULD be omitted in that case.
     */
    val expiresIn: Long? = null,
    /**
     * OAuth scopes the token grants, when known. Lets the server determine
     * whether a specific challenge — e.g. the `requiredScopes` on a live
     * `McpServerAuthRequiredState` or `ToolCallAuthRequiredState.auth` — is
     * satisfied without decoding the (opaque, server-specific) token itself.
     * Omit when the client doesn't track granted scopes separately from the
     * token.
     */
    val scopes: List<String>? = null,
    /**
     * Optional consumer of the token. Clients SHOULD include this when answering
     * a specific MCP server's `McpServerAuthRequiredState` or
     * `ToolCallAuthRequiredState` challenge, MUST include it when delivering a
     * registered model source's credential, and omit it for provider-level
     * resources (`AgentInfo.protectedResources` or `AuthRequired` -32007 data).
     *
     * For an `mcpServer` target, the host MUST apply the token only to that MCP
     * server in that session, never to sibling servers, other sessions, or
     * agent-level resources, even if they share the resource and scopes.
     * `resource` MUST still equal that server's advertised
     * `McpAuthRequirement.resource.resource`. The host MUST reject an unknown
     * session or customization, or a customization that is not an MCP server,
     * with `InvalidParams` (-32602).
     *
     * A registered model source takes its credential only through a
     * `modelSource` target, and the host rejects an untargeted `resource` that
     * matches only model source challenges with `InvalidParams` (-32602). See
     * [Model source credentials](/specification/authentication#model-source-credentials).
     *
     * Without a target, resource/scope matching is unchanged; the token may
     * satisfy every matching pending challenge. Older hosts ignore this field.
     */
    val target: AuthenticateTarget? = null,
    /**
     * Optional identifier for the client's selected account, sent alongside the token.
     * Hosts can compare `accountId` values to detect when the underlying account has changed.
     * Hosts MUST treat `accountId` as an opaque string.
     * see {@link /specification/authentication#account-selection-hints | Account selection hints}.
     */
    val accountId: String? = null,
    /**
     * Optional OpenID Connect ID Token issued with `token`, forwarded unchanged
     * (`id_token` in an OpenID Connect token response). Lets the host read
     * identity claims that the opaque access token and `accountId` do not expose.
     * see {@link /specification/authentication#id-tokens | ID tokens}.
     */
    val idToken: String? = null
)

@Serializable
class AuthenticateResult

@Serializable
data class CreateTerminalParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Initial owner of the terminal
     */
    val claim: TerminalClaim,
    /**
     * Human-readable terminal name
     */
    val name: String? = null,
    /**
     * Initial working directory URI
     */
    val cwd: String? = null,
    /**
     * Initial terminal width in columns
     */
    val cols: Long? = null,
    /**
     * Initial terminal height in rows
     */
    val rows: Long? = null
)

@Serializable
data class DisposeTerminalParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null
)

@Serializable
data class ResolveSessionConfigParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Agent provider ID
     */
    val provider: String? = null,
    /**
     * Working directory for the session
     */
    val workingDirectory: String? = null,
    /**
     * Current user-filled configuration values
     */
    val config: Map<String, JsonElement>? = null
)

@Serializable
data class ResolveSessionConfigResult(
    /**
     * JSON Schema describing available configuration properties given the current context
     */
    val schema: SessionConfigSchema,
    /**
     * Current configuration values (echoed back with server-resolved defaults applied)
     */
    val values: Map<String, JsonElement>
)

@Serializable
data class SessionConfigPropertySchema(
    /**
     * JSON Schema: property type
     */
    val type: String,
    /**
     * JSON Schema: human-readable label for the property
     */
    val title: String,
    /**
     * JSON Schema: description / tooltip
     */
    val description: String? = null,
    /**
     * JSON Schema: default value
     */
    val default: JsonElement? = null,
    /**
     * JSON Schema: allowed values. May be primitives of any JSON type.
     */
    val enum: List<JsonElement>? = null,
    /**
     * Display extension: human-readable label per enum value (parallel array)
     */
    val enumLabels: List<String>? = null,
    /**
     * Display extension: description per enum value (parallel array)
     */
    val enumDescriptions: List<String>? = null,
    /**
     * JSON Schema: when `true`, the property is displayed but cannot be modified by the user
     */
    val readOnly: Boolean? = null,
    /**
     * JSON Schema: schema for array items (used when `type` is `'array'`)
     */
    val items: ConfigPropertySchema? = null,
    /**
     * JSON Schema: minimum number of array items (used when `type` is `'array'`)
     */
    val minItems: Long? = null,
    /**
     * JSON Schema: maximum number of array items (used when `type` is `'array'`)
     */
    val maxItems: Long? = null,
    /**
     * JSON Schema: property descriptors for object properties (used when `type` is `'object'`)
     */
    val properties: Map<String, ConfigPropertySchema>? = null,
    /**
     * JSON Schema: list of required property ids (used when `type` is `'object'`)
     */
    val required: List<String>? = null,
    /**
     * JSON Schema: schema for additional properties not listed in `properties` (used when `type` is `'object'`).
     */
    val additionalProperties: ConfigPropertySchema? = null,
    /**
     * Display extension: when `true`, the full set of allowed values is too large
     * to enumerate statically. The client SHOULD use `sessionConfigCompletions`
     * to fetch matching values based on user input. Any values in `enum` are
     * seed/recent values for initial display.
     */
    val enumDynamic: Boolean? = null,
    /**
     * When `true`, the user may change this property after session creation
     */
    val sessionMutable: Boolean? = null,
    /**
     * When `true`, the property may be changed per chat with
     * `chat/configChanged`, affecting only that chat.
     */
    val chatMutable: Boolean? = null
)

@Serializable
data class SessionConfigSchema(
    /**
     * JSON Schema: always `'object'`
     */
    val type: String,
    /**
     * JSON Schema: property descriptors keyed by property id
     */
    val properties: Map<String, SessionConfigPropertySchema>,
    /**
     * JSON Schema: list of required property ids
     */
    val required: List<String>? = null
)

@Serializable
data class SessionConfigCompletionsParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Agent provider ID
     */
    val provider: String? = null,
    /**
     * Working directory for the session
     */
    val workingDirectory: String? = null,
    /**
     * Current user-filled configuration values (provides context for the query)
     */
    val config: Map<String, JsonElement>? = null,
    /**
     * Property id from the schema to query values for
     */
    val property: String,
    /**
     * Search filter text (empty or omitted returns default/recent values)
     */
    val query: String? = null
)

@Serializable
data class SessionConfigCompletionsResult(
    /**
     * Matching value items
     */
    val items: List<SessionConfigValueItem>
)

@Serializable
data class SessionConfigValueItem(
    /**
     * The value to store in config
     */
    val value: String,
    /**
     * Human-readable display label
     */
    val label: String,
    /**
     * Optional secondary description
     */
    val description: String? = null
)

@Serializable
data class CompletionsParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * What kind of completion is being requested.
     */
    val kind: CompletionItemKind,
    /**
     * The complete text of the input being completed (e.g. the full user
     * message text typed so far).
     */
    val text: String,
    /**
     * The character offset within `text` at which the completion is requested,
     * measured in UTF-16 code units. MUST satisfy `0 <= offset <= text.length`.
     */
    val offset: Long
)

@Serializable
data class CompletionItem(
    /**
     * The text inserted into the input when this item is accepted.
     */
    val insertText: String,
    /**
     * If defined, the start of the range in the input's `text` that is replaced
     * by `insertText`. The range is the half-open interval
     * `[rangeStart, rangeEnd)` of character offsets, measured in UTF-16 code
     * units.
     *
     * When omitted, the client SHOULD insert `insertText` at the cursor.
     *
     * Note: this range refers to positions in the *current* input. The
     * attachment's own `rangeStart`/`rangeEnd` (when present) refer to
     * positions in the final {@link Message.text} after the item is
     * accepted.
     */
    val rangeStart: Long? = null,
    /**
     * The end of the range in the input's `text` that is replaced by
     * `insertText`. See {@link rangeStart}.
     */
    val rangeEnd: Long? = null,
    /**
     * The attachment associated with this completion item.
     */
    val attachment: MessageAttachment
)

@Serializable
data class CompletionsResult(
    /**
     * The completion items, in the order the server suggests displaying them.
     */
    val items: List<CompletionItem>
)

@Serializable
data class InvokeChangesetOperationParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Matches {@link ChangesetOperation.id} from the changeset's `operations` list.
     */
    val operationId: String,
    /**
     * Target of the operation. Required iff the chosen scope is
     * `'resource'` or `'range'`. Omit for changeset-scoped operations.
     */
    val target: ChangesetOperationTarget? = null
)

@Serializable
data class InvokeChangesetOperationResult(
    /**
     * Optional human-readable message describing the result.
     */
    val message: StringOrMarkdown? = null,
    /**
     * Optional follow-up: a URI to open (e.g. a PR), a content ref, etc.
     */
    val followUp: ChangesetOperationFollowUp? = null
)

@Serializable
data class ChangesetOperationFollowUp(
    val content: ContentRef,
    /**
     * When `true`, open in an external handler rather than inline.
     */
    val external: Boolean? = null
)

@Serializable
data class ListAutomationTriggerDefinitionsParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Prospective provider id matching {@link AgentInfo.provider}, or omitted for the host default.
     */
    val provider: String? = null,
    /**
     * Prospective {@link AutomationSessionTemplate.workingDirectories}.
     */
    val workingDirectories: List<String>? = null,
    /**
     * Prospective resolved {@link AutomationSessionTemplate.config}.
     */
    val sessionConfig: Map<String, JsonElement>? = null
)

@Serializable
data class ListAutomationTriggerDefinitionsResult(
    /**
     * Available event trigger definitions.
     */
    val items: List<AutomationTriggerDefinition>
)

@Serializable
data class RunAutomationParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Target {@link AutomationEntry.resource}.
     */
    val automation: String,
    /**
     * Durable client-generated idempotency key. Retrying with the same key and
     * automation MUST return the original run URI rather than create another
     * run.
     */
    val requestId: String
)

@Serializable
data class RunAutomationResult(
    /**
     * Subscribable `ahp-automation-run:` URI matching {@link AutomationRunState.resource}.
     */
    val resource: String
)

@Serializable
data class FetchAutomationRunsParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Target {@link AutomationEntry.resource}.
     */
    val automation: String,
    /**
     * Cursor previously received as {@link AutomationEntry.runsNextCursor}.
     * Omit to request the first page not already included by the snapshot.
     */
    val cursor: String? = null
)

@Serializable
class FetchAutomationRunsResult

@Serializable
data class AutomationProblem(
    /**
     * Optional RFC 6901 JSON Pointer into {@link ValidateAutomationResult.definition},
     * for example `"/triggers/1/config/labels"`. Omitted when the problem applies
     * to the definition as a whole rather than a specific field.
     */
    val path: String? = null,
    /**
     * User-facing explanation of the problem.
     */
    val message: StringOrMarkdown,
    /**
     * Whether this finding blocks saving or is advisory.
     */
    val severity: AutomationProblemSeverity
)

@Serializable
data class ValidateAutomationParams(
    /**
     * Channel URI this command targets.
     */
    val channel: String,
    /**
     * Optional JSON-serializable metadata associated with this request.
     * Receivers MUST ignore keys they do not understand.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    /**
     * Complete prospective automation definition to validate.
     */
    val definition: AutomationDefinition,
    /**
     * Existing {@link AutomationEntry.resource} being edited, if any.
     * Omit when validating a definition for a new automation.
     */
    val automation: String? = null
)

@Serializable
data class ValidateAutomationResult(
    /**
     * The definition as the host would store it, after applying the same
     * normalization it applies on create or update (for example, normalizing
     * event-trigger titles and descriptions or updating
     * {@link AutomationChatTarget.session}).
     */
    val definition: AutomationDefinition,
    /**
     * Validation findings for {@link ValidateAutomationResult.definition}.
     * Empty when the host would accept the definition without warnings.
     */
    val problems: List<AutomationProblem>
)

// ─── ChatSource Union ───────────────────────────────────────────────────────

@Serializable(with = ChatSourceSerializer::class)
sealed interface ChatSource

@JvmInline
value class ChatSourceFork(val value: ForkChatSource) : ChatSource
@JvmInline
value class ChatSourceSideChat(val value: SideChatSource) : ChatSource
/**
 * Forward-compat catch-all for unknown ChatSource discriminators.
 *
 * Older clients may receive newer wire variants they don't recognise; capturing
 * the raw `JsonObject` lets such payloads round-trip through the client unchanged.
 * Reducers handle this variant conservatively on a per-union basis (typically
 * as a no-op, but see `Reducers.kt` for the exact treatment).
 */
@JvmInline
value class ChatSourceUnknown(val raw: JsonObject) : ChatSource

internal object ChatSourceSerializer : KSerializer<ChatSource> {
    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("ChatSource")

    override fun deserialize(decoder: Decoder): ChatSource {
        val input = decoder as? JsonDecoder
            ?: error("ChatSource can only be deserialized from JSON")
        val element = input.decodeJsonElement()
        val obj = element as? JsonObject
            ?: error("Expected JsonObject for ChatSource")
        val discriminant = (obj["kind"] as? JsonPrimitive)?.content
            ?: return ChatSourceUnknown(obj)
        return when (discriminant) {
            "fork" -> ChatSourceFork(input.json.decodeFromJsonElement(ForkChatSource.serializer(), element))
            "sideChat" -> ChatSourceSideChat(input.json.decodeFromJsonElement(SideChatSource.serializer(), element))
            else -> ChatSourceUnknown(obj)
        }
    }

    override fun serialize(encoder: Encoder, value: ChatSource) {
        val output = encoder as? JsonEncoder
            ?: error("ChatSource can only be serialized to JSON")
        val element: JsonElement = when (value) {
            is ChatSourceFork -> output.json.encodeToJsonElement(ForkChatSource.serializer(), value.value)
            is ChatSourceSideChat -> output.json.encodeToJsonElement(SideChatSource.serializer(), value.value)
            is ChatSourceUnknown -> value.raw
        }
        output.encodeJsonElement(element)
    }
}

// ─── ChatMoveDestination Union ──────────────────────────────────────────────

@Serializable(with = ChatMoveDestinationSerializer::class)
sealed interface ChatMoveDestination

@JvmInline
value class ChatMoveDestinationSession(val value: ChatMoveToSessionDestination) : ChatMoveDestination
@JvmInline
value class ChatMoveDestinationNewSession(val value: ChatMoveToNewSessionDestination) : ChatMoveDestination
/**
 * Forward-compat catch-all for unknown ChatMoveDestination discriminators.
 *
 * Older clients may receive newer wire variants they don't recognise; capturing
 * the raw `JsonObject` lets such payloads round-trip through the client unchanged.
 * Reducers handle this variant conservatively on a per-union basis (typically
 * as a no-op, but see `Reducers.kt` for the exact treatment).
 */
@JvmInline
value class ChatMoveDestinationUnknown(val raw: JsonObject) : ChatMoveDestination

internal object ChatMoveDestinationSerializer : KSerializer<ChatMoveDestination> {
    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("ChatMoveDestination")

    override fun deserialize(decoder: Decoder): ChatMoveDestination {
        val input = decoder as? JsonDecoder
            ?: error("ChatMoveDestination can only be deserialized from JSON")
        val element = input.decodeJsonElement()
        val obj = element as? JsonObject
            ?: error("Expected JsonObject for ChatMoveDestination")
        val discriminant = (obj["kind"] as? JsonPrimitive)?.content
            ?: return ChatMoveDestinationUnknown(obj)
        return when (discriminant) {
            "session" -> ChatMoveDestinationSession(input.json.decodeFromJsonElement(ChatMoveToSessionDestination.serializer(), element))
            "newSession" -> ChatMoveDestinationNewSession(input.json.decodeFromJsonElement(ChatMoveToNewSessionDestination.serializer(), element))
            else -> ChatMoveDestinationUnknown(obj)
        }
    }

    override fun serialize(encoder: Encoder, value: ChatMoveDestination) {
        val output = encoder as? JsonEncoder
            ?: error("ChatMoveDestination can only be serialized to JSON")
        val element: JsonElement = when (value) {
            is ChatMoveDestinationSession -> output.json.encodeToJsonElement(ChatMoveToSessionDestination.serializer(), value.value)
            is ChatMoveDestinationNewSession -> output.json.encodeToJsonElement(ChatMoveToNewSessionDestination.serializer(), value.value)
            is ChatMoveDestinationUnknown -> value.raw
        }
        output.encodeJsonElement(element)
    }
}

// ─── AuthenticateTarget Union ───────────────────────────────────────────────

@Serializable(with = AuthenticateTargetSerializer::class)
sealed interface AuthenticateTarget

@JvmInline
value class AuthenticateTargetMcpServer(val value: McpServerAuthenticateTarget) : AuthenticateTarget
@JvmInline
value class AuthenticateTargetModelSource(val value: ModelSourceAuthenticateTarget) : AuthenticateTarget
/**
 * Forward-compat catch-all for unknown AuthenticateTarget discriminators.
 *
 * Older clients may receive newer wire variants they don't recognise; capturing
 * the raw `JsonObject` lets such payloads round-trip through the client unchanged.
 * Reducers handle this variant conservatively on a per-union basis (typically
 * as a no-op, but see `Reducers.kt` for the exact treatment).
 */
@JvmInline
value class AuthenticateTargetUnknown(val raw: JsonObject) : AuthenticateTarget

internal object AuthenticateTargetSerializer : KSerializer<AuthenticateTarget> {
    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("AuthenticateTarget")

    override fun deserialize(decoder: Decoder): AuthenticateTarget {
        val input = decoder as? JsonDecoder
            ?: error("AuthenticateTarget can only be deserialized from JSON")
        val element = input.decodeJsonElement()
        val obj = element as? JsonObject
            ?: error("Expected JsonObject for AuthenticateTarget")
        val discriminant = (obj["kind"] as? JsonPrimitive)?.content
            ?: return AuthenticateTargetUnknown(obj)
        return when (discriminant) {
            "mcpServer" -> AuthenticateTargetMcpServer(input.json.decodeFromJsonElement(McpServerAuthenticateTarget.serializer(), element))
            "modelSource" -> AuthenticateTargetModelSource(input.json.decodeFromJsonElement(ModelSourceAuthenticateTarget.serializer(), element))
            else -> AuthenticateTargetUnknown(obj)
        }
    }

    override fun serialize(encoder: Encoder, value: AuthenticateTarget) {
        val output = encoder as? JsonEncoder
            ?: error("AuthenticateTarget can only be serialized to JSON")
        val element: JsonElement = when (value) {
            is AuthenticateTargetMcpServer -> output.json.encodeToJsonElement(McpServerAuthenticateTarget.serializer(), value.value)
            is AuthenticateTargetModelSource -> output.json.encodeToJsonElement(ModelSourceAuthenticateTarget.serializer(), value.value)
            is AuthenticateTargetUnknown -> value.raw
        }
        val encodedObject = element.jsonObject.toMutableMap()
        val discriminant = when (value) {
            is AuthenticateTargetMcpServer -> "mcpServer"
            is AuthenticateTargetModelSource -> "modelSource"
            is AuthenticateTargetUnknown -> null
        }
        if (discriminant != null) encodedObject["kind"] = JsonPrimitive(discriminant)
        output.encodeJsonElement(JsonObject(encodedObject))
    }
}

// ─── ReconnectResult Union ──────────────────────────────────────────────────

@Serializable(with = ReconnectResultSerializer::class)
sealed interface ReconnectResult

@JvmInline
value class ReconnectResultReplay(val value: ReconnectReplayResult) : ReconnectResult
@JvmInline
value class ReconnectResultSnapshot(val value: ReconnectSnapshotResult) : ReconnectResult

internal object ReconnectResultSerializer : KSerializer<ReconnectResult> {
    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("ReconnectResult")

    override fun deserialize(decoder: Decoder): ReconnectResult {
        val input = decoder as? JsonDecoder
            ?: error("ReconnectResult can only be deserialized from JSON")
        val element = input.decodeJsonElement()
        val obj = element as? JsonObject
            ?: error("Expected JsonObject for ReconnectResult")
        val discriminant = (obj["type"] as? JsonPrimitive)?.content
            ?: error("Missing type discriminator on ReconnectResult")
        return when (discriminant) {
            "replay" -> ReconnectResultReplay(input.json.decodeFromJsonElement(ReconnectReplayResult.serializer(), element))
            "snapshot" -> ReconnectResultSnapshot(input.json.decodeFromJsonElement(ReconnectSnapshotResult.serializer(), element))
            else -> error("Unknown ReconnectResult discriminator: $discriminant")
        }
    }

    override fun serialize(encoder: Encoder, value: ReconnectResult) {
        val output = encoder as? JsonEncoder
            ?: error("ReconnectResult can only be serialized to JSON")
        val element: JsonElement = when (value) {
            is ReconnectResultReplay -> output.json.encodeToJsonElement(ReconnectReplayResult.serializer(), value.value)
            is ReconnectResultSnapshot -> output.json.encodeToJsonElement(ReconnectSnapshotResult.serializer(), value.value)
        }
        output.encodeJsonElement(element)
    }
}

// ─── Changeset Operation Unions ─────────────────────────────────────────────

/**
 * Identifies the file or range a [ChangesetOperation] should act on.
 */
@Serializable(with = ChangesetOperationTargetSerializer::class)
sealed interface ChangesetOperationTarget {
    @JvmInline value class Resource(val value: ChangesetOperationResourceTarget) : ChangesetOperationTarget
    @JvmInline value class Range(val value: ChangesetOperationRangeTarget) : ChangesetOperationTarget
}

@Serializable
data class ChangesetOperationResourceTarget(
    val resource: String,
    val side: String? = null,
    /** Discriminator. Always "resource". */
    val kind: String = "resource",
    val nonce: String? = null,
)

@Serializable
data class ChangesetOperationRangeTarget(
    val resource: String,
    val side: String? = null,
    val range: TextRange,
    /** Discriminator. Always "range". */
    val kind: String = "range",
    val nonce: String? = null,
)

internal object ChangesetOperationTargetSerializer : KSerializer<ChangesetOperationTarget> {
    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("ChangesetOperationTarget")

    override fun deserialize(decoder: Decoder): ChangesetOperationTarget {
        val input = decoder as? JsonDecoder
            ?: error("ChangesetOperationTarget can only be deserialized from JSON")
        val element = input.decodeJsonElement()
        val obj = element as? JsonObject
            ?: error("Expected JsonObject for ChangesetOperationTarget")
        val kind = (obj["kind"] as? JsonPrimitive)?.contentOrNull
            ?: error("Missing kind discriminator on ChangesetOperationTarget")
        return when (kind) {
            "resource" -> ChangesetOperationTarget.Resource(
                input.json.decodeFromJsonElement(ChangesetOperationResourceTarget.serializer(), element),
            )
            "range" -> ChangesetOperationTarget.Range(
                input.json.decodeFromJsonElement(ChangesetOperationRangeTarget.serializer(), element),
            )
            else -> error("Unknown ChangesetOperationTarget kind: $kind")
        }
    }

    override fun serialize(encoder: Encoder, value: ChangesetOperationTarget) {
        val output = encoder as? JsonEncoder
            ?: error("ChangesetOperationTarget can only be serialized to JSON")
        val element: JsonElement = when (value) {
            is ChangesetOperationTarget.Resource ->
                output.json.encodeToJsonElement(ChangesetOperationResourceTarget.serializer(), value.value)
            is ChangesetOperationTarget.Range ->
                output.json.encodeToJsonElement(ChangesetOperationRangeTarget.serializer(), value.value)
        }
        output.encodeJsonElement(element)
    }
}
