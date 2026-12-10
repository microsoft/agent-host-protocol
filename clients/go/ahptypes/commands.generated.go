// Generated from types/*.ts — do not edit.
//
// Regenerate with: npm run generate:go

package ahptypes

import (
	"encoding/json"
)

// Reference the encoding/json import to keep gofmt -d from
// stripping it when a generated file has no struct that mentions
// json.RawMessage directly (rare but possible). Compiled out.
var _ = json.RawMessage(nil)

// ─── Enums ────────────────────────────────────────────────────────────

// Discriminant for reconnect result types.
type ReconnectResultType string

const (
	ReconnectResultTypeReplay   ReconnectResultType = "replay"
	ReconnectResultTypeSnapshot ReconnectResultType = "snapshot"
)

// How a new chat uses its source chat and turn.
type ChatSourceKind string

const (
	// Copy source history through the referenced turn into the new chat.
	ChatSourceKindFork ChatSourceKind = "fork"
	// Supply source context without copying it into the new chat's visible history.
	ChatSourceKindSideChat ChatSourceKind = "sideChat"
)

// Destination kind for an atomic chat move.
type ChatMoveDestinationKind string

const (
	// Move the source chat subtree into an existing session.
	ChatMoveDestinationKindSession ChatMoveDestinationKind = "session"
	// Move the source chat subtree into a newly allocated session.
	ChatMoveDestinationKindNewSession ChatMoveDestinationKind = "newSession"
)

// Native filesystem path grammar used by a host environment.
type PathStyle string

const (
	PathStylePosix   PathStyle = "posix"
	PathStyleWindows PathStyle = "windows"
)

// Encoding of fetched content data.
type ContentEncoding string

const (
	ContentEncodingBase64 ContentEncoding = "base64"
	ContentEncodingUtf8   ContentEncoding = "utf-8"
)

// The kind of completion items being requested.
type CompletionItemKind string

const (
	// Completions for the text of a {@link Message} the user is composing.
	// Each returned item carries an attachment that gets associated with the
	// message when accepted.
	CompletionItemKindUserMessage CompletionItemKind = "userMessage"
)

// Discriminant for {@link ResourceResolveResult.type}.
type ResourceType string

const (
	ResourceTypeFile      ResourceType = "file"
	ResourceTypeDirectory ResourceType = "directory"
	ResourceTypeSymlink   ResourceType = "symlink"
)

// How {@link ResourceWriteParams.data} is placed within the target file.
//
// Each mode interprets {@link ResourceWriteParams.position} differently:
//
//   - `truncate` (default): rooted at the **start** of the file. The file is
//     truncated at `position` (0 by default) and `data` is written from that
//     offset, so the resulting file is `existing[0..position] + data`. With
//     `position` omitted this is a full overwrite.
//   - `append`: rooted at the **end** of the file. `position` counts bytes
//     backwards from EOF, so `position: 0` (the default) writes at EOF —
//     POSIX append — and `position: 5` inserts `data` 5 bytes before the
//     current EOF, shifting those trailing 5 bytes after the inserted region.
//     The server MUST evaluate the effective EOF and write atomically with
//     respect to other appenders so concurrent `append` writes do not
//     clobber each other.
//   - `insert`: rooted at the **start** of the file. `position` (0 by default)
//     is the byte offset at which `data` is spliced in; bytes at or after
//     `position` are shifted right by `data.length`. `insert` always grows
//     the file — use `truncate` to overwrite bytes in place.
type ResourceWriteMode string

const (
	ResourceWriteModeTruncate ResourceWriteMode = "truncate"
	ResourceWriteModeAppend   ResourceWriteMode = "append"
	ResourceWriteModeInsert   ResourceWriteMode = "insert"
)

// Identifies the consumer of an authentication token.
type AuthenticateTargetKind string

const (
	AuthenticateTargetKindMcpServer AuthenticateTargetKind = "mcpServer"
	// A {@link ModelSourceAuthenticateTarget}.
	AuthenticateTargetKindModelSource AuthenticateTargetKind = "modelSource"
)

// Severity of a finding reported by {@link ValidateAutomationParams | `validateAutomation`}.
type AutomationProblemSeverity string

const (
	// The host would reject the definition on create or update.
	AutomationProblemSeverityError AutomationProblemSeverity = "error"
	// The host would accept the definition, but the user should be informed.
	AutomationProblemSeverityWarning AutomationProblemSeverity = "warning"
)

// Whether the model may, must, or must not call a tool.
//
// Stability: 1.0 - Early development.
type ModelToolMode string

const (
	// The model decides whether to call a tool.
	ModelToolModeAuto ModelToolMode = "auto"
	// The model MUST call a tool. Needs at least one tool. A host that can't
	// make the model call a tool rejects this mode with `InvalidParams`, and
	// never treats it as `auto`.
	ModelToolModeRequired ModelToolMode = "required"
	// The model doesn't call tools, even though `tools` describes them.
	ModelToolModeNone ModelToolMode = "none"
)

// Discriminant for {@link ModelRequester}.
//
// Stability: 1.0 - Early development.
type ModelRequesterKind string

const (
	// A feature of the client itself.
	ModelRequesterKindClient ModelRequesterKind = "client"
	// An extension or plugin running in the client.
	ModelRequesterKindExtension ModelRequesterKind = "extension"
	// An MCP server the client runs, asking for sampling.
	ModelRequesterKindMcpServer ModelRequesterKind = "mcpServer"
)

// ─── Command Payloads ─────────────────────────────────────────────────

// Opens a TCP connection from the host to a destination on the host's network.
//
// The client chooses the channel URI. This command does not subscribe: after it
// succeeds, the client subscribes to the channel with windowed delivery. The
// host MUST NOT send data for the channel before that subscription, and MUST
// limit how much destination data it buffers and how long it keeps a
// connection that is never subscribed to.
//
// The client MUST NOT send this command unless `InitializeResult.tcpConnections`
// is present. If the channel URI is already in use, the host returns
// `AlreadyExists` and MUST NOT replace the existing connection. If the host
// cannot open the connection, it returns `TcpConnectionOpenFailed`.
//
// Stability: 1.0 - Early development.
type CreateTcpConnectionParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// A DNS name or IP address, resolved on the host's network. Not a URL.
	Host string `json:"host"`
	// The destination port.
	Port int64 `json:"port"`
}

// Result of the `createTcpConnection` command.
//
// An empty object on success.
//
// Stability: 1.0 - Early development.
type CreateTcpConnectionResult struct {
}

// Establishes a new connection and negotiates the protocol version.
// This MUST be the first message sent by the client.
type InitializeParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Protocol versions the client is willing to speak, ordered from most
	// preferred to least preferred. Each entry is a [SemVer](https://semver.org)
	// `MAJOR.MINOR.PATCH` string (e.g. `"0.1.0"`).
	//
	// The server selects the highest offered SemVer within its supported
	// caret-compatible ranges and returns that exact entry as
	// `InitializeResult.protocolVersion`.
	// If the server cannot speak any of the offered versions, it MUST return
	// error code `-32005` (`UnsupportedProtocolVersion`) with required
	// `UnsupportedProtocolVersionErrorData` containing `supportedVersions`.
	ProtocolVersions []string `json:"protocolVersions"`
	// Unique client identifier
	ClientId string `json:"clientId"`
	// Optional identity of the client implementation (name and version).
	// Informational only — see {@link Implementation} for how it may and may not
	// be used. Distinct from {@link InitializeParams.clientId | `clientId`},
	// which is an opaque per-connection identifier used for reconnection, not a
	// human-readable implementation name.
	ClientInfo *Implementation `json:"clientInfo,omitempty"`
	// URIs to subscribe to during handshake
	InitialSubscriptions []URI `json:"initialSubscriptions,omitempty"`
	// IETF BCP 47 language tag indicating the client's preferred locale
	// (e.g. `"en-US"`, `"ja"`). The server SHOULD use this to localise
	// user-facing strings such as confirmation option labels.
	Locale *string `json:"locale,omitempty"`
	// Optional client capability declarations.
	//
	// Servers SHOULD only advertise features whose corresponding client
	// capability is set here. Absent means "not declared" — the server
	// MUST assume the client does not support the feature.
	Capabilities *ClientCapabilities `json:"capabilities,omitempty"`
}

// Describes the connection's default host-side execution environment.
//
// The descriptor applies to {@link InitializeResult.defaultDirectory},
// session working directories, and `file:` resources handled by the server
// through the `resource*` commands, unless more specific environment metadata
// is available. It does not apply to resources provided by the client.
//
// A host that exposes mixed environments MUST only populate fields that have a
// single connection-wide default.
type HostEnvironment struct {
	// Authoritative native path grammar for resources in this environment.
	//
	// Clients parsing or formatting native paths MUST use this field instead of
	// inferring path semantics from their local environment.
	PathStyle *PathStyle `json:"pathStyle,omitempty"`
}

// Result of the `initialize` command.
//
// `protocolVersion` is the version the server has selected from the client's
// `protocolVersions` list. The client and server MUST use this version for
// the rest of the connection. If the server cannot speak any of the offered
// versions it MUST return error code `-32005` (`UnsupportedProtocolVersion`)
// with required `UnsupportedProtocolVersionErrorData` containing
// `supportedVersions`, instead of a result.
type InitializeResult struct {
	// Protocol version selected by the server. MUST be one of the entries in
	// `InitializeParams.protocolVersions`. Formatted as a [SemVer](https://semver.org)
	// `MAJOR.MINOR.PATCH` string (e.g. `"0.1.0"`).
	ProtocolVersion string `json:"protocolVersion"`
	// Current server sequence number
	ServerSeq int64 `json:"serverSeq"`
	// Optional identity of the server implementation (name and version).
	// Informational only — see {@link Implementation} for how it may and may not
	// be used. Whereas {@link InitializeResult.protocolVersion | `protocolVersion`}
	// identifies the negotiated protocol, `serverInfo` identifies the host
	// software behind it.
	ServerInfo *Implementation `json:"serverInfo,omitempty"`
	// Optional implementation-specific extension metadata advertised by the host.
	//
	// Hosts and clients MAY agree on namespaced keys for capabilities that are not
	// part of the standardized protocol. Clients MUST ignore keys they do not
	// understand. Capabilities needed for interoperable behavior SHOULD use typed
	// fields on {@link InitializeResult} instead.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Snapshots for each `initialSubscriptions` URI. The server MAY leave out a
	// channel whose state has no fields ({@link EmptyState}).
	Snapshots []Snapshot `json:"snapshots"`
	// Default execution environment exposed by this host connection.
	//
	// Absence means no environment metadata is available.
	Environment *HostEnvironment `json:"environment,omitempty"`
	// Suggested default directory for remote filesystem browsing
	DefaultDirectory *URI `json:"defaultDirectory,omitempty"`
	// Characters that, when typed in a {@link Message} input, SHOULD cause
	// the client to issue a `completions` request with
	// {@link CompletionItemKind.UserMessage}. Typically includes characters like
	// `'@'` or `'/'`.
	CompletionTriggerCharacters []string `json:"completionTriggerCharacters,omitempty"`
	// Prefix that the host recognizes at the start of a user {@link Message.text}
	// as a shorthand for executing the remainder as a terminal command. Currently
	// the standardized convention is `"!"`; absence means the host does not
	// support command prefixes.
	TerminalCommandPrefix *string `json:"terminalCommandPrefix,omitempty"`
	// OTLP telemetry channels the host emits, if any. Each populated field is
	// either a literal `ahp-otlp:` channel URI or an RFC 6570 URI template a
	// client expands before subscribing (currently only the `logs` channel
	// defines a template variable, `{level}`, for subscriber-side severity
	// filtering). Clients MAY ignore signals they cannot process.
	Telemetry *TelemetryCapabilities `json:"telemetry,omitempty"`
	// Host-owned automation support. Presence means clients may subscribe to
	// `ahp-automations://` for {@link AutomationState}; absence means the
	// host does not expose an automation catalogue or automation commands.
	Automations *AutomationCapabilities `json:"automations,omitempty"`
	// Present when the host supports `createTcpConnection`, which opens a TCP
	// connection on the host's network for the client to forward.
	//
	// Stability: 1.0 - Early development.
	TcpConnections *TcpConnectionsCapability `json:"tcpConnections,omitempty"`
	// Present when the host supports `createSearch`, which searches files,
	// sessions, and chats and streams the results on an `ahp-search:` channel.
	//
	// Stability: 1.0 - Early development.
	Search *SearchCapability `json:"search,omitempty"`
	// Present when chats in one session may be backed by different agent
	// providers (see {@link CreateChatParams.provider} and
	// {@link ChatState.provider}).
	// Clients MUST NOT send `CreateChatParams.provider` without it.
	//
	// Stability: 1.0 - Early development.
	MultipleChatProviders *MultipleChatProvidersCapability `json:"multipleChatProviders,omitempty"`
}

// Optional capabilities a client declares during `initialize`.
//
// Each field is a presence flag: an empty object `{}` means "supported",
// absence means "not supported". Sub-fields on individual capabilities
// are reserved for future per-capability options.
type ClientCapabilities struct {
	// Client can render
	// [MCP Apps](https://github.com/modelcontextprotocol/ext-apps) — i.e.
	// it can host the View sandbox, run the `ui/*` protocol against it,
	// and forward `mcp://`-channel traffic on the App's behalf.
	//
	// Hosts SHOULD only populate
	// {@link McpServerCustomization.mcpApp | `McpServerCustomization.mcpApp`}
	// (and expose the corresponding
	// {@link McpServerCustomization.channel | `mcp://` channel}) when this
	// capability is declared. Clients that omit it MUST treat
	// App-bearing tool calls as ordinary MCP tool calls.
	McpApps *map[string]json.RawMessage `json:"mcpApps,omitempty"`
	// Client understands {@link DeferredTurn} entries in
	// {@link ChatState.turns | `ChatState.turns`} and can request their responses with
	// {@link FetchDeferredTurnsParams | `fetchDeferredTurns`}.
	//
	// Hosts MAY then defer any completed turn they send this client. Hosts
	// MUST NOT send deferred turns to clients that omit this capability.
	//
	// Stability: 1.0 - Early development.
	DeferredTurns *DeferredTurnsCapability `json:"deferredTurns,omitempty"`
	// Client understands repository-scoped changesets. It reads
	// {@link SessionState.repositories} and {@link ChatState.repositories}, and
	// expands the `{repositoryId}` variable of a {@link Changeset.uriTemplate}.
	//
	// Hosts MUST NOT advertise templates with this variable to clients that
	// omit this capability. Those clients keep receiving static `branch` and
	// `uncommitted` changesets. A client that declares it, connected to a host
	// that doesn't list `repositories`, uses the static changesets too.
	//
	// Stability: 1.0 - Early development.
	RepositoryChangesets *RepositoryChangesetsCapability `json:"repositoryChangesets,omitempty"`
}

// Presence-only client capability for {@link ClientCapabilities.deferredTurns}.
//
// Stability: 1.0 - Early development.
type DeferredTurnsCapability struct {
}

// Presence-only client capability for
// {@link ClientCapabilities.repositoryChangesets}.
//
// Stability: 1.0 - Early development.
type RepositoryChangesetsCapability struct {
}

// Automation features supported by this host authority.
//
// The presence of this object advertises the baseline `ahp-automations://`
// catalogue. Optional fields describe additional host features and
// restrictions.
//
// Capabilities describe implementation support.
// {@link AutomationEntry.operations} remains authoritative for which
// definition mutations are currently allowed on a particular automation.
type AutomationCapabilities struct {
	// Present when clients may dispatch {@link AutomationCreateRequestedAction}.
	Create *AutomationCreateCapability `json:"create,omitempty"`
	// Present when definitions may contain {@link AutomationScheduleTrigger | schedule triggers}.
	Schedules *AutomationScheduleCapabilities `json:"schedules,omitempty"`
	// Present when definitions may contain {@link AutomationOneTimeTrigger | one-time triggers}.
	OneTime *AutomationOneTimeCapability `json:"oneTime,omitempty"`
	// Present when clients may request cancellation of `pending` or `running`
	// automation runs.
	RunCancellation *AutomationRunCancellationCapability `json:"runCancellation,omitempty"`
	// Maximum terminal entries retained in {@link AutomationEntry.runs}. Active
	// runs are not counted toward the limit. Absence means the retention limit is
	// implementation-defined.
	RunHistoryLimit *int64 `json:"runHistoryLimit,omitempty"`
	// Present when {@link AutomationSessionTemplate.customizations} may contain
	// client plugins for the host to capture.
	Customizations *AutomationCustomizationsCapability `json:"customizations,omitempty"`
	// Present when definitions may set {@link AutomationDefinition.target}.
	// Absence means each run creates a session.
	Targets *AutomationTargetsCapabilities `json:"targets,omitempty"`
	// Present when the host supports {@link ValidateAutomationParams | `validateAutomation`}
	// for side-effect-free validation and normalization of prospective automation definitions.
	Validate *AutomationValidateCapability `json:"validate,omitempty"`
}

// Presence capability for {@link AutomationCreateRequestedAction |
// `automation/createRequested`}.
//
// The empty object means "supported"; fields are reserved for future
// create-specific options.
type AutomationCreateCapability struct {
}

// Presence capability for {@link ValidateAutomationParams | `validateAutomation`}.
//
// The empty object means "supported"; fields are reserved for future
// validation options.
type AutomationValidateCapability struct {
}

// Host restrictions on portable {@link AutomationSchedule} triggers.
//
// The cron grammar itself is fixed by AHP. Hosts MUST accept every expression
// in that grammar unless it violates an advertised interval restriction.
type AutomationScheduleCapabilities struct {
	// Smallest permitted interval between consecutive occurrences produced by
	// {@link AutomationSchedule.expression}. Omission means no restriction beyond
	// the cron format's one-minute resolution.
	MinIntervalMinutes *int64 `json:"minIntervalMinutes,omitempty"`
}

// Presence capability for {@link AutomationRunCancelRequestedAction |
// `automationRun/cancelRequested`}.
//
// The empty object means "supported." Clients may dispatch the action for
// `pending` or `running` runs; terminal runs cannot be cancelled.
type AutomationRunCancellationCapability struct {
}

// Presence capability for
// {@link AutomationSessionTemplate.customizations | automation customizations}.
//
// The empty object means "supported"; fields are reserved for future
// capture options and limits.
type AutomationCustomizationsCapability struct {
}

// Run targets supported for {@link AutomationDefinition.target}.
// {@link AutomationNewSessionTarget} is always supported.
type AutomationTargetsCapabilities struct {
	// Present when {@link AutomationDefinition.target} may be an
	// {@link AutomationPreviousSessionTarget}. Clients SHOULD NOT author that
	// target when this is absent.
	PreviousSession *AutomationPreviousSessionTargetCapability `json:"previousSession,omitempty"`
	// Present when {@link AutomationDefinition.target} may be an
	// {@link AutomationChatTarget}. Clients SHOULD NOT author that target when
	// this is absent.
	Chat *AutomationChatTargetCapability `json:"chat,omitempty"`
}

// Presence capability for {@link AutomationPreviousSessionTarget}.
//
// The empty object means "supported"; fields are reserved for future
// options.
type AutomationPreviousSessionTargetCapability struct {
}

// Presence capability for {@link AutomationChatTarget}.
//
// The empty object means "supported"; fields are reserved for future
// options.
type AutomationChatTargetCapability struct {
}

// Presence capability for {@link AutomationOneTimeTrigger | one-time triggers}.
type AutomationOneTimeCapability struct {
}

// Presence capability for {@link InitializeResult.multipleChatProviders}.
//
// Stability: 1.0 - Early development.
type MultipleChatProvidersCapability struct {
}

// Identifies a protocol implementation — the software (and build) on one end
// of the connection, as distinct from the {@link AgentInfo | agent persona} it
// hosts. Carried as {@link InitializeParams.clientInfo | `clientInfo`} on the
// client side and {@link InitializeResult.serverInfo | `serverInfo`} on the
// server side, mirroring LSP's `clientInfo`/`serverInfo` and MCP's
// `Implementation`.
//
// This is **informational only**: it exists for logging, telemetry, an
// about/status affordance, and — as a last resort — a known-issue workaround
// for a specific buggy build. It is **not** a feature-detection mechanism.
// Feature availability stays with the capability model
// ({@link ClientCapabilities} and the various `*.capabilities` declarations);
// implementations SHOULD NOT gate protocol behaviour on parsing
// {@link Implementation.version | `version`}.
type Implementation struct {
	// Implementation name, e.g. a product or package identifier.
	Name string `json:"name"`
	// Implementation version. A [SemVer](https://semver.org) string is
	// recommended but not required.
	Version *string `json:"version,omitempty"`
	// Optional human-readable display name.
	Title *string `json:"title,omitempty"`
}

// Re-establishes a dropped connection. The server replays missed actions or
// provides fresh snapshots.
type ReconnectParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Client identifier from the original connection
	ClientId string `json:"clientId"`
	// Last `serverSeq` the client received
	LastSeenServerSeq int64 `json:"lastSeenServerSeq"`
	// URIs the client was subscribed to
	Subscriptions []URI `json:"subscriptions"`
	// Windowed subscriptions that the client wants to keep. Each channel MUST
	// also be in `subscriptions` and MUST appear only once. These subscriptions
	// are not included in the result's `actions` or `snapshots`.
	//
	// Stability: 1.0 - Early development.
	Windows *ChannelDeliveryResumeOptions `json:"windows,omitempty"`
}

// One windowed subscription that the client wants to keep after reconnection.
//
// Stability: 1.0 - Early development.
type ChannelDeliveryResumeParams struct {
	// The URI of the windowed subscription.
	Channel URI `json:"channel"`
	// The client's offer of limits for the new connection, as in `subscribe`.
	// The subscription's counters start at zero on the new connection.
	FlowControl SubscriptionFlowControlOptions `json:"flowControl"`
	// The `serverSeq` of the last action or observed state that the client
	// applied, or kept for processing, on this channel. Parsing an action is not enough. Required for
	// replay recovery; absent for channels that resume only with new data.
	LastAppliedServerSeq *int64 `json:"lastAppliedServerSeq,omitempty"`
}

// Windowed subscriptions that the client wants to keep after reconnection.
//
// Stability: 1.0 - Early development.
type ChannelDeliveryResumeOptions struct {
	Items []ChannelDeliveryResumeParams `json:"items"`
}

// Windowed subscriptions that the server kept after reconnection.
//
// A requested channel that is not listed was not kept. For each kept
// subscription, both peers start their counters at zero on the new connection,
// and credit counts only data received on that connection. Sequence numbers
// decide what is sent again.
//
// Stability: 1.0 - Early development.
type ChannelDeliveryResumeResult struct {
	Items []ResumedChannelSubscription `json:"items"`
}

// A client's offer of windowed delivery.
//
// Stability: 1.0 - Early development.
type SubscriptionFlowControlOptions struct {
	// The largest limits that the client accepts for data that it receives. The
	// server MAY accept lower values, and MUST NOT accept higher values.
	Receive ChannelReceiveLimits `json:"receive"`
}

// Reconnect result when the server can replay from the requested sequence.
//
// The server MUST include all replayed data for ordinary subscriptions in the
// response. Windowed subscriptions recover through their own data messages.
type ReconnectReplayResult struct {
	// Missed action envelopes since `lastSeenServerSeq`
	Actions []ActionEnvelope `json:"actions"`
	// URIs from `ReconnectParams.subscriptions` that the server cannot resume.
	// This includes resources that no longer exist (e.g. disposed sessions or
	// terminals) as well as resources the client is no longer permitted to
	// observe. Clients SHOULD drop these from their local subscription set.
	Missing []URI `json:"missing"`
	// Windowed subscriptions that the server kept. Their data is sent separately.
	// The server MUST omit this field unless the request contained `windows`,
	// and MUST list only channels from the request.
	//
	// Stability: 1.0 - Early development.
	Windows *ChannelDeliveryResumeResult `json:"windows,omitempty"`
}

// Reconnect result when the gap exceeds the replay buffer.
type ReconnectSnapshotResult struct {
	// Fresh snapshots for each resumed ordinary subscription. Windowed
	// subscriptions are not included; they recover through their own data
	// messages, as described by `windows`. The server MAY leave out a channel
	// whose state has no fields ({@link EmptyState}).
	Snapshots []Snapshot `json:"snapshots"`
	// Windowed subscriptions that the server kept. Each one has its own
	// `recovery` value, which does not depend on this result's type. The server
	// MUST omit this field unless the request contained `windows`, and MUST list
	// only channels from the request.
	//
	// Stability: 1.0 - Early development.
	Windows *ChannelDeliveryResumeResult `json:"windows,omitempty"`
}

// Subscribe to a URI-identified channel.
//
// With ordinary delivery, the result contains a snapshot of the channel's
// state; the server MAY omit it for a channel whose state has no fields. With
// windowed delivery, the result contains `flowControl` instead,
// and the snapshot is sent in a `channel/snapshot` notification.
//
// A client has at most one subscription to each channel. A `subscribe` for a
// channel that the client is already subscribed to changes the existing
// subscription, for example its window, without losing data. Windowed counters
// continue if the subscription was already windowed.
type SubscribeParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Asks the server to limit how long it holds updates. If absent, the server
	// uses its default behavior.
	Delivery *SubscriptionDeliveryOptions `json:"delivery,omitempty"`
	// Asks for a smaller snapshot. A server that does not support the requested
	// view ignores it. Clients MUST accept more state than they requested.
	View *SubscribeView `json:"view,omitempty"`
	// Offers windowed delivery for this subscription. The server accepts by
	// returning `flowControl` in the result. If the result does not contain
	// `flowControl`, the subscription uses ordinary delivery.
	//
	// Stability: 1.0 - Early development.
	FlowControl *SubscriptionFlowControlOptions `json:"flowControl,omitempty"`
}

// Optional client-requested shape for a subscription snapshot.
type SubscribeView struct {
	// Advisory number of most-recent completed turns to expose in a chat
	// snapshot.
	//
	// Servers MAY return more or fewer turns than requested. When omitted, the
	// host MUST return all retained turns. When older turns remain available, the
	// returned {@link ChatState} carries `turnsNextCursor`; clients pass that
	// cursor to `fetchTurns` to ask the host to page more turns into the chat
	// state.
	//
	// Clients that declare
	// {@link ClientCapabilities.deferredTurns | `deferredTurns`} SHOULD omit this
	// field and read history through deferred turns instead.
	//
	// Stability: 3 - Legacy.
	Turns *int64 `json:"turns,omitempty"`
}

// Delivery preferences for one subscription. They do not allow a server to
// exceed the limits of a windowed subscription.
type SubscriptionDeliveryOptions struct {
	// The longest time, in milliseconds, that the server should hold updates for
	// this subscription in order to combine them. The server MUST NOT combine
	// updates unless the combined update produces the same state and the client
	// still receives every event that the channel requires. A value of `0` asks
	// the server not to delay updates.
	MaxLatencyMs *int64 `json:"maxLatencyMs,omitempty"`
}

// Result of the `subscribe` command.
//
// With ordinary delivery, `snapshot` is present, except that the server MAY
// omit it for a channel whose state has no fields. With windowed delivery,
// `flowControl` is present and `snapshot` MUST be absent. The server sends the
// snapshot in a `channel/snapshot` notification.
type SubscribeResult struct {
	// Snapshot of the subscribed channel's state. Present with ordinary delivery,
	// except that the server MAY omit it for a channel whose state has no fields
	// ({@link EmptyState}). With windowed delivery, the snapshot is sent in a
	// `channel/snapshot` notification instead.
	Snapshot *Snapshot `json:"snapshot,omitempty"`
	// The limits that the server accepted for windowed delivery. The server sends
	// this result before any data message for the subscription. The client MUST be
	// ready to process data messages as soon as it receives this result, and can
	// send data messages without waiting for the snapshot.
	//
	// Stability: 1.0 - Early development.
	FlowControl *ChannelFlowControl `json:"flowControl,omitempty"`
}

// Creates a new session with the specified agent provider.
//
// If the session URI already exists, the server MUST return an error with code
// `-32003` (`SessionAlreadyExists`).
//
// After creation, the client should subscribe to the session URI to receive state
// updates. The server also broadcasts a `root/sessionAdded` notification to all
// clients.
type CreateSessionParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Agent provider ID
	Provider *string `json:"provider,omitempty"`
	// The working directories the session's agent is granted tool access to.
	// A session may span multiple directories; they are equal peers except when
	// the agent advertises a protected-primary capability. An
	// {@link MultipleWorkingDirectoriesCapability.immutablePrimary | immutable
	// primary} is fixed, while a
	// {@link MultipleWorkingDirectoriesCapability.primaryReplacement | replaceable
	// primary} is changed only with `session/workingDirectoryReplaced`.
	//
	// A client MUST NOT supply more than one entry unless the agent advertises
	// {@link AgentCapabilities.multipleWorkingDirectories}; a server without that
	// capability treats only the first entry as the session's working directory
	// and ignores the rest. Dispatch working-directory actions to change the set
	// after the session has started.
	WorkingDirectories []URI `json:"workingDirectories,omitempty"`
	// Agent-specific configuration values collected via `resolveSessionConfig`.
	// Keys and values correspond to the schema returned by the server.
	Config map[string]json.RawMessage `json:"config,omitempty"`
	// Eagerly claim an active client role for the new session.
	//
	// When provided, the server initializes the session with this client as an
	// active client, equivalent to dispatching a `session/activeClientSet`
	// action immediately after creation. The `clientId` MUST match the
	// `clientId` the creating client supplied in `initialize`.
	ActiveClient *SessionActiveClient `json:"activeClient,omitempty"`
	// Opt-in progress token. When set, the client is offering to receive
	// `progress` notifications (see `ProgressParams`) for any long-running work
	// the server does to bring this session up — most notably the lazy,
	// first-use download of the provider's native SDK. The server echoes this
	// exact token on every `progress` frame so the client can correlate it to
	// this `createSession` call (and the UI awaiting it).
	//
	// The token MUST be unique across the client's active requests. The server
	// MAY ignore it (e.g. when nothing long-running is needed), in which case no
	// `progress` notifications are emitted.
	ProgressToken *string `json:"progressToken,omitempty"`
}

// Disposes a session and cleans up server-side resources.
//
// The server broadcasts a `root/sessionRemoved` notification to all clients.
type DisposeSessionParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// Copies source history through a completed turn into the new chat.
type ForkChatSource struct {
	// Discriminant
	Kind ChatSourceKind `json:"kind"`
	// URI of the existing source chat.
	Chat URI `json:"chat"`
	// Completed turn identifier in the source chat.
	//
	// Content through this turn is copied into the new chat's visible `turns`.
	TurnId string `json:"turnId"`
}

// Supplies source context to a new side chat without copying it into the side
// chat's visible history.
type SideChatSource struct {
	// Discriminant
	Kind ChatSourceKind `json:"kind"`
	// URI of the existing source chat.
	Chat URI `json:"chat"`
	// Stable source-turn identifier in the source chat.
	//
	// Hosts resolve this id against the source chat's current `activeTurn` or its
	// retained `turns` when accepting `createChat`. If it names the current
	// active turn, the host snapshots the source chat's retained history plus
	// that turn's current user message and any partial assistant response already
	// available. Once that turn later becomes historical, it is still referenced
	// by this same identifier.
	TurnId string `json:"turnId"`
	// Optional immutable selected-text snapshot to carry into the created side
	// chat's origin.
	//
	// When present, the host MUST snapshot and preserve this exact selection when
	// it accepts `createChat`; later source-turn deltas do not alter it.
	Selection *SideChatSelection `json:"selection,omitempty"`
}

// Creates a new chat within a session.
type CreateChatParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Chat URI (client-chosen, e.g. `ahp-chat:/<uuid>`).
	Chat URI `json:"chat"`
	// Optional initial message for the new chat.
	InitialMessage *Message `json:"initialMessage,omitempty"`
	// Optional source chat and source turn.
	//
	// The source chat MUST belong to this session. Clients MUST only request
	// `kind: "fork"` when the selected agent advertises
	// `capabilities.multipleChats.fork`, and `kind: "sideChat"` when the
	// selected agent advertises `capabilities.multipleChats.sideChat`. Both
	// source forms carry a stable top-level `turnId`. Forks target completed
	// turns. Side chats also carry a stable `turnId`, which the host resolves
	// against the source chat's current active turn or retained history. If it
	// resolves to the active turn, the host snapshots the currently available
	// partial response when accepting `createChat`. When
	// `source.kind === "sideChat"` and `source.selection` is present, the host
	// also snapshots and preserves that exact selected text in the created chat's
	// origin; any `responsePartId` there is provenance only, not a live range.
	Source *ChatSource `json:"source,omitempty"`
	// Initial working-directory subset for this chat. Every entry MUST be
	// present in the owning session's `workingDirectories`; the server MUST
	// reject any entry that is not. When absent, the chat inherits the full
	// session set. Forked chats (those whose `source.kind` is `"fork"`) inherit
	// the source chat's `workingDirectories`; this field is ignored for forks.
	//
	// A client MUST NOT supply this field unless the agent advertises
	// {@link AgentCapabilities.multipleWorkingDirectories}.
	WorkingDirectories []URI `json:"workingDirectories,omitempty"`
	// Client-selected initial display title for the new chat.
	Title *string `json:"title,omitempty"`
	// Agent provider ID for the new chat. Absent means the session's agent
	// provider.
	//
	// Requires {@link InitializeResult.multipleChatProviders}. Hosts reject with
	// `InvalidParams` an agent provider that is not in the root state's `agents`
	// or that does not advertise `multipleChats`. Forks and side chats
	// (`source` present) continue the source chat's history, so they always use
	// the source chat's agent provider: absent means that agent provider, and a
	// different value is rejected. Agent capability checks for this request use
	// the chat's agent provider.
	//
	// Stability: 1.0 - Early development.
	Provider *string `json:"provider,omitempty"`
}

// Disposes a chat and cleans up server-side resources.
type DisposeChatParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// Moves a chat within or into an existing session.
type ChatMoveToSessionDestination struct {
	// Discriminant
	Kind ChatMoveDestinationKind `json:"kind"`
	// Destination session URI.
	Session URI `json:"session"`
	// Chat after which to place the requested chat.
	//
	// The anchor MUST be a different chat in the destination session. When
	// omitted, the requested chat is placed at the beginning of the catalog.
	After *URI `json:"after,omitempty"`
}

// Moves a top-level chat subtree into a newly allocated session.
type ChatMoveToNewSessionDestination struct {
	// Discriminant
	Kind ChatMoveDestinationKind `json:"kind"`
}

// Atomically moves a host-authorized chat within or between sessions.
//
// The source is the chat named by `channel`. When a `session` destination is
// the source's current session, only the requested entry is repositioned in
// that session's public chat catalog. When it names another session, the host
// transfers the requested chat and its complete host-managed descendant
// hierarchy. The optional `after` anchor positions the requested chat in the
// destination catalog; when omitted, the requested chat is placed first.
//
// A `newSession` destination allocates a session, transfers the complete
// hierarchy, and makes the requested chat that session's non-movable default
// chat. The host owns descendant relationships; AHP does not expose them as
// chat state.
//
// Clients MUST only request a move when the source chat advertises
// `movable: true` in its `ChatState` or `ChatSummary`. This is structural
// eligibility, not a guarantee that request-specific validation will succeed.
//
// The host MUST validate the complete operation before committing it and MAY
// reject unsupported destinations or transient source conditions. At minimum,
// the source MUST exist and advertise `movable: true`; the destination and
// optional anchor MUST resolve; and the source MUST NOT anchor itself.
// Rejection leaves ownership, catalog order, chat state, and root summaries
// unchanged.
//
// A moved chat keeps its agent provider. After the move the host reports
// {@link ChatState.provider | `provider`} on the chat whenever it differs from
// the destination session's agent provider, including when the chat had none
// because it matched its old session. Hosts MAY refuse, as an unsupported
// destination, a move they cannot support, such as one that changes whether
// the chat's agent provider matches its session's.
//
// A moved chat's `config.values` move with it unchanged. If a move changes
// whether the chat needs its own `config.schema`, the host sets or clears it,
// or refuses the move as an unsupported destination. After a cross-session
// move the host dispatches `chat/moved` on the chat's channel with its new
// session, `provider` and `config.schema`.
//
// On success every moved chat keeps its URI, state, and immutable
// `ChatOrigin`. The host commits ownership and catalog order before publishing
// `session/chatRemoved`, `session/chatAdded`, `session/chatsReordered`, and
// root summary updates as applicable. Session and root snapshots are the
// durable recovery path after reconnect or an uncertain response.
type MoveChatParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Atomic move destination.
	Destination ChatMoveDestination `json:"destination"`
}

// Result of an atomic chat move.
type MoveChatResult struct {
	// Authoritative owning session URI after the move.
	Session URI `json:"session"`
}

// Requests the full responses of a range of {@link DeferredTurn | deferred
// turns} in a chat state.
//
// The range runs from `turnId` through `endTurnId`, inclusive, in
// {@link ChatState.turns | `ChatState.turns`} order. The command result does
// not carry turns. Instead, before responding, the host MUST dispatch
// `chat/turnsMaterialized` to replace every deferred turn in the range in place
// with its full {@link MaterializedTurn}. Full turns in the range are left unchanged.
//
// The host MUST reject the request with `InvalidParams` if `turnId` or
// `endTurnId` is not in the chat state, or if `endTurnId` precedes `turnId`.
// Hosts MAY also reject ranges that exceed an implementation-defined size limit
// with `InvalidParams`.
//
// Requires {@link ClientCapabilities.deferredTurns | `deferredTurns`}.
//
// Stability: 1.0 - Early development.
type FetchDeferredTurnsParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// ID of the first turn in the range.
	TurnId string `json:"turnId"`
	// ID of the last turn in the range, inclusive. Omit to request only `turnId`.
	EndTurnId *string `json:"endTurnId,omitempty"`
}

// Result of the `fetchDeferredTurns` command.
type FetchDeferredTurnsResult struct {
}

// Returns a list of session summaries. Used to populate session lists and sidebars.
//
// The session list is **not** part of the state tree because it can be arbitrarily
// large. Clients fetch it imperatively and maintain a local cache updated by
// `root/sessionAdded` and `root/sessionRemoved` notifications.
//
// A large catalogue can be fetched incrementally via the {@link PaginatedParams}
// `limit`/`cursor` inputs (see that type for the full pagination contract). The
// server SHOULD return most-recently-modified entries first, so the first page
// is the immediately useful one. The `root/session*` notifications keep an
// already-fetched page live; pagination governs only the initial and backfill
// fetches.
type ListSessionsParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Maximum number of entries to return in this page. The server SHOULD respect
	// this bound but MAY return fewer entries and MAY impose its own upper cap.
	// Omit to let the server choose the page size.
	Limit *int64 `json:"limit,omitempty"`
	// Opaque pagination cursor from a previous {@link PaginatedResult.nextCursor}.
	// Omit to fetch the first page. Cursors are server-defined and MUST be treated
	// as opaque — do not parse, modify, or persist them across connections. An
	// unrecognised cursor SHOULD be rejected with an `InvalidParams` error.
	Cursor *string `json:"cursor,omitempty"`
}

// Result of the `listSessions` command.
type ListSessionsResult struct {
	// Opaque cursor for the next page. Present when more entries exist beyond the
	// returned page; absent signals the end of the collection. Pass it back as
	// {@link PaginatedParams.cursor} to fetch the following page.
	NextCursor *string `json:"nextCursor,omitempty"`
	// The list of session summaries. The server SHOULD order them
	// most-recently-modified first.
	Items []SessionSummary `json:"items"`
}

// Reads the content of a resource by URI.
//
// Content references keep the state tree small by storing large data (images,
// long tool outputs) by reference rather than inline.
//
// Binary content (images, etc.) MUST use `base64` encoding. Text content MAY
// use `utf-8` encoding.
//
// Like all `resource*` methods, `resourceRead` is symmetrical and MAY be
// sent in either direction. Hosts use it to fetch content from a
// client-published URI (e.g. `virtual://my-client/...` plugins); clients
// use it to read host-side files. The receiver enforces access via the
// same permission/`resourceRequest` flow regardless of which peer initiated.
//
// A peer SHOULD serve reads of the URIs that it publishes as content, such as
// content references and canvas sources. This includes HTTP(S) URLs that the
// other peer might not be able to reach, such as a development server on the
// host's loopback interface.
//
// A sender MAY read part of a resource by including
// {@link ResourceReadParams.position | `position`} and/or
// {@link ResourceReadParams.length | `length`}.
//
//   - A receiver that honors the range SHOULD return only the requested bytes
//     and MUST include {@link ResourceReadResult.size | `size`}, the total size
//     of the resource in bytes.
//   - A receiver that does not honor the range ignores `position` and `length`
//     and returns the whole resource without `size`. A sender MUST treat a
//     result without `size` as the whole resource.
//   - A ranged result MUST NOT split a UTF-8 sequence, if returned with `utf-8` encoding.
//   - A `position` at or past the end of the resource returns empty `data`.
type ResourceReadParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Content URI to read, such as one from a `ContentRef`
	Uri string `json:"uri"`
	// Preferred encoding for the returned data (default: server-chosen)
	Encoding *ContentEncoding `json:"encoding,omitempty"`
	// Byte offset to start reading at. Defaults to `0`. A receiver that does
	// not honor byte ranges ignores it and returns the whole resource.
	Position *int64 `json:"position,omitempty"`
	// Maximum number of bytes to return from {@link position}. Defaults to the
	// rest of the resource. A receiver that does not honor byte ranges ignores
	// it and returns the whole resource.
	Length *int64 `json:"length,omitempty"`
}

// Result of the `resourceRead` command.
//
// The server SHOULD honor the `encoding` requested in the params. If the
// server cannot provide the requested encoding, it MUST fall back to either
// `base64` or `utf-8`.
//
// Unless {@link size} is present, the result contains the whole resource.
type ResourceReadResult struct {
	// Content encoded as a string
	Data string `json:"data"`
	// How `data` is encoded
	Encoding ContentEncoding `json:"encoding"`
	// Content type (e.g. `"image/png"`, `"text/plain"`)
	ContentType *string `json:"contentType,omitempty"`
	// Total size of the resource in bytes. Present if and only if the receiver
	// honored the byte range in {@link ResourceReadParams.position} and
	// {@link ResourceReadParams.length}; when absent, `data` is the whole
	// resource.
	Size *int64 `json:"size,omitempty"`
}

// Writes content to a file on the server's filesystem.
//
// Binary content (images, etc.) MUST use `base64` encoding. Text content MAY
// use `utf-8` encoding.
//
// If the file does not exist, it is created. If the file already exists, the
// effect on existing bytes depends on {@link ResourceWriteParams.mode}:
// `truncate` (default) overwrites from the chosen offset onward, `append`
// preserves all existing bytes and adds `data` at a position rooted at EOF,
// and `insert` preserves all existing bytes and splices `data` in at an
// offset rooted at the start of the file.
//
// Like all `resource*` methods, `resourceWrite` is symmetrical and MAY be
// sent in either direction.
type ResourceWriteParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Target file URI on the server filesystem
	Uri URI `json:"uri"`
	// Content encoded as a string
	Data string `json:"data"`
	// How `data` is encoded
	Encoding ContentEncoding `json:"encoding"`
	// Content type (e.g. `"text/plain"`, `"image/png"`)
	ContentType *string `json:"contentType,omitempty"`
	// If `true`, the server MUST fail if the file already exists instead of
	// overwriting it. Useful for safe creation of new files.
	CreateOnly *bool `json:"createOnly,omitempty"`
	// How `data` is placed within the target file. Defaults to `'truncate'`
	// (full overwrite) when omitted. See {@link ResourceWriteMode} for the
	// meaning of each mode and how it interprets {@link position}.
	Mode *ResourceWriteMode `json:"mode,omitempty"`
	// Byte offset interpreted according to {@link mode}. Defaults to `0`.
	// - `truncate`: offset from the start of the file at which to truncate
	//   before writing.
	// - `append`: bytes back from EOF at which to insert `data`.
	// - `insert`: offset from the start of the file at which to splice in
	//   `data`.
	Position *int64 `json:"position,omitempty"`
	// Optimistic-concurrency token previously returned by
	// {@link ResourceResolveResult.etag}. When set, the server MUST fail with
	// `Conflict` if the current `etag` does not match — preventing lost
	// updates between a `resourceResolve` and a subsequent `resourceWrite`.
	IfMatch *string `json:"ifMatch,omitempty"`
}

// Result of the `resourceWrite` command.
//
// An empty object on success.
type ResourceWriteResult struct {
}

// Lists directory entries at a file URI on the server's filesystem.
//
// This is intended for remote folder pickers and similar UI that needs to let
// users navigate the server's local filesystem.
//
// The server MUST return success only if the target exists and is a directory.
// If the target does not exist, is not a directory, or cannot be accessed, the
// server MUST return a JSON-RPC error.
//
// Like all `resource*` methods, `resourceList` is symmetrical and MAY be
// sent in either direction.
type ResourceListParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Directory URI on the server filesystem
	Uri URI `json:"uri"`
}

// Result of the `resourceList` command.
type ResourceListResult struct {
	// Entries directly contained in the requested directory
	Entries []DirectoryEntry `json:"entries"`
}

// Directory entry returned by `resourceList`.
type DirectoryEntry struct {
	// Base name of the entry
	Name string `json:"name"`
	// Whether the entry is a file or directory.
	//
	// For a symbolic link (`isSymlink: true`), this reports the resolved target
	// kind when known and permitted by the receiver's access policy, or `'file'`
	// as a non-expandable fallback when the target was not inspected or could
	// not be resolved or accessed.
	Type string `json:"type"`
	// Whether the entry is a symbolic link. Callers that need target resolution
	// or canonical URIs SHOULD use `resourceResolve`.
	IsSymlink *bool `json:"isSymlink,omitempty"`
}

// Copies a resource from one URI to another on the server's filesystem.
//
// If the destination already exists, it is overwritten unless `failIfExists`
// is set.
//
// Like all `resource*` methods, `resourceCopy` is symmetrical and MAY be
// sent in either direction.
type ResourceCopyParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Source URI to copy from
	Source URI `json:"source"`
	// Destination URI to copy to
	Destination URI `json:"destination"`
	// If `true`, the server MUST fail if the destination already exists instead
	// of overwriting it.
	FailIfExists *bool `json:"failIfExists,omitempty"`
}

// Result of the `resourceCopy` command.
//
// An empty object on success.
type ResourceCopyResult struct {
}

// Deletes a resource at a URI on the server's filesystem.
//
// Like all `resource*` methods, `resourceDelete` is symmetrical and MAY be
// sent in either direction.
type ResourceDeleteParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// URI of the resource to delete
	Uri URI `json:"uri"`
	// If `true` and the target is a directory, delete it and all its contents
	// recursively. If `false` (default), deleting a non-empty directory MUST fail.
	Recursive *bool `json:"recursive,omitempty"`
}

// Result of the `resourceDelete` command.
//
// An empty object on success.
type ResourceDeleteResult struct {
}

// Moves (renames) a resource from one URI to another on the server's filesystem.
//
// If the destination already exists, it is overwritten unless `failIfExists`
// is set.
//
// Like all `resource*` methods, `resourceMove` is symmetrical and MAY be
// sent in either direction.
type ResourceMoveParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Source URI to move from
	Source URI `json:"source"`
	// Destination URI to move to
	Destination URI `json:"destination"`
	// If `true`, the server MUST fail if the destination already exists instead
	// of overwriting it.
	FailIfExists *bool `json:"failIfExists,omitempty"`
}

// Result of the `resourceMove` command.
//
// An empty object on success.
type ResourceMoveResult struct {
}

// Resolves a resource — the combination of POSIX `stat` and `realpath`.
//
// `resourceResolve` returns metadata about the resource together with its
// canonical URI after symlink resolution. Use this in place of any
// `resourceExists` shim: a missing resource MUST surface as a `NotFound`
// JSON-RPC error rather than a success with a sentinel value. Callers that
// truly need a boolean check should attempt `resourceResolve` and treat
// `NotFound` as "does not exist".
//
// Like all `resource*` methods, `resourceResolve` is symmetrical and MAY be
// sent in either direction.
type ResourceResolveParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// URI to resolve
	Uri URI `json:"uri"`
	// When `true` (default), follow symlinks and report the metadata of the
	// link target — and set `uri` in the result to the canonical (realpath)
	// URI. When `false`, stat the link itself (lstat semantics) and report
	// `type: 'symlink'`.
	FollowSymlinks *bool `json:"followSymlinks,omitempty"`
}

// Result of the `resourceResolve` command.
type ResourceResolveResult struct {
	// Canonical URI after symlink resolution. Equal to the requested URI when
	// `followSymlinks` is `false` or the URI does not traverse a symlink.
	Uri URI `json:"uri"`
	// Resource kind.
	Type ResourceType `json:"type"`
	// Size in bytes. Omitted for directories when the provider cannot
	// cheaply compute it.
	Size *int64 `json:"size,omitempty"`
	// Last-modified time in ISO 8601 format, when known.
	Mtime *string `json:"mtime,omitempty"`
	// Creation time in ISO 8601 format, when known.
	Ctime *string `json:"ctime,omitempty"`
	// Sniffed MIME type, when known (e.g. `"text/plain"`, `"image/png"`).
	ContentType *string `json:"contentType,omitempty"`
	// Opaque per-provider version token. When present, pass it as
	// {@link ResourceWriteParams.ifMatch} on a subsequent `resourceWrite` to
	// detect concurrent modifications.
	Etag *string `json:"etag,omitempty"`
}

// Creates a directory on the server's filesystem with `mkdir -p` semantics.
//
// The server MUST create any missing parent directories. Creating a
// directory that already exists is a no-op success. If `uri` already
// exists but is **not** a directory, the server MUST fail with
// `AlreadyExists`.
//
// Like all `resource*` methods, `resourceMkdir` is symmetrical and MAY be
// sent in either direction.
type ResourceMkdirParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Directory URI to create (parents created as needed).
	Uri URI `json:"uri"`
}

// Result of the `resourceMkdir` command.
//
// An empty object on success.
type ResourceMkdirResult struct {
}

// Requests permission to access a resource on the receiver's filesystem.
//
// `resourceRequest` is symmetrical and MAY be sent in either direction: a
// client asks the server to grant access to a server-side resource, or a
// server asks the client to grant access to a client-side resource. The
// receiver decides whether to allow, deny, or prompt the user for the
// requested access.
//
// If the receiver denies access, it MUST respond with `PermissionDenied`
// (-32009). The error data MAY include a `ResourceRequestParams` value
// describing the access the caller would need to be granted for the
// operation to succeed; see `PermissionDeniedErrorData` in
// `types/errors.ts`.
//
// After a successful `resourceRequest`, the caller MAY use the corresponding
// `resource*` commands (e.g. `resourceRead`, `resourceWrite`) to perform the
// operation. Receivers MAY rescind access at any time by returning
// `PermissionDenied` on subsequent operations.
//
// Either `read`, `write`, or both SHOULD be set to `true`. A request with
// neither flag set is treated as `read: true` by receivers.
type ResourceRequestParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Resource URI being requested. Typically a `file:` URI on the receiver's
	// filesystem, but any URI scheme that the receiver mediates access to is
	// allowed.
	Uri URI `json:"uri"`
	// Whether the caller needs read access to the resource.
	Read *bool `json:"read,omitempty"`
	// Whether the caller needs write access to the resource.
	Write *bool `json:"write,omitempty"`
}

// Result of the `resourceRequest` command.
//
// An empty object on success.
type ResourceRequestResult struct {
}

// Creates a resource watcher on the receiver's filesystem.
//
// The receiver allocates an `ahp-resource-watch:/<id>` channel URI and
// returns it on {@link CreateResourceWatchResult.channel}. The caller then
// [`subscribe`](/specification/subscriptions#subscribe-request)s to that channel to receive
// `resourceWatch/changed` actions over the standard action envelope.
//
// The watch lifecycle is tied to subscription: when every subscriber has
// unsubscribed (or the underlying connection drops), the receiver MUST
// release the watcher. There is no explicit dispose command — `unsubscribe`
// is the only handle the caller needs.
//
// Like the rest of the `resource*` family, `createResourceWatch` is
// symmetrical and MAY be sent in either direction. Access is gated through
// the same permission flow as `resourceRead`/`resourceWrite`.
type CreateResourceWatchParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// URI to watch.
	Uri URI `json:"uri"`
	// If `true`, the receiver MUST report changes for descendants of `uri`.
	// If `false` (default), only changes to `uri` itself — and, when `uri`
	// is a directory, its direct children — are reported.
	Recursive *bool `json:"recursive,omitempty"`
	// Glob patterns or paths relative to `uri` to exclude from reporting.
	// Wrapped in `{ items }` for forward compatibility.
	Excludes *json.RawMessage `json:"excludes,omitempty"`
	// Glob patterns or paths relative to `uri` to restrict reporting to.
	// Omit to report every change under `uri` subject to `excludes`.
	// Wrapped in `{ items }` for forward compatibility.
	Includes *json.RawMessage `json:"includes,omitempty"`
}

// Result of the `createResourceWatch` command.
type CreateResourceWatchResult struct {
	// Receiver-assigned watch channel URI (`ahp-resource-watch:/<id>`). The
	// caller subscribes to this URI to start receiving change events and
	// unsubscribes to release the watcher.
	Channel URI `json:"channel"`
}

// Starts a search on the host.
//
// The client chooses the channel URI and then subscribes to it to receive the
// search's {@link SearchState} and its results. The client replaces the query
// by dispatching {@link SearchQueryChangedAction | `search/queryChanged`},
// and cancels the search by unsubscribing.
//
// The client MUST NOT send this command unless `InitializeResult.search` is
// present, and MUST NOT include a target whose kind is not listed in
// {@link SearchCapability.targets}.
//
// Stability: 1.0 - Early development.
type CreateSearchParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// What to search for and where.
	Query SearchQuery `json:"query"`
}

// Result of the `createSearch` command.
//
// An empty object on success.
//
// Stability: 1.0 - Early development.
type CreateSearchResult struct {
}

// Who in the client asked for a model response.
//
// The client asserts it and the host can't verify it. It never changes what
// the model receives. A host uses it only to scope a continuation, to apply
// per-requester policy, and to attribute usage. It grants no access.
//
// Stability: 1.0 - Early development.
type ModelRequester struct {
	// What kind of requester this is.
	Kind ModelRequesterKind `json:"kind"`
	// A stable identifier: the feature's name for `client`, the extension's ID
	// for `extension`, or the server's name for `mcpServer`.
	Id string `json:"id"`
	// Human-readable name.
	DisplayName *string `json:"displayName,omitempty"`
}

// Runs one model call outside any chat.
//
// The client chooses the channel URI and subscribes to it to receive the
// response's {@link ModelResponseState}. Unsubscribing cancels the response.
// The command validates the call, reserves the channel, and returns; the
// model call starts once the creating connection's subscription is in place.
// A client MAY send `subscribe` without waiting for this command's result.
//
// The host sends the model the client's messages, tools, and options, and
// adds no system prompt, tools, or other context of its own. It runs no
// tools: tool calls go back to the client in the response's parts.
//
// The client MUST NOT send this command unless the model's
// {@link SessionModelInfo.modelResponses} is present, and MUST NOT send images
// unless the model's {@link SessionModelInfo.supportsVision} is `true`.
//
// The client sends this command only on a connection that negotiated protocol
// version 1.2.0 or later, which introduces model responses. A host doesn't send
// an older version the `modelResponse/*` actions, so it rejects the command on
// such a connection. Root state is shared, so a client on an older connection
// still sees `modelResponses`, and checks its negotiated version first.
//
// Stability: 1.0 - Early development.
type CreateModelResponseParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// The agent provider whose model runs the call. A model response isn't tied
	// to a session, so this is any agent in {@link RootState.agents}.
	Provider string `json:"provider"`
	// A model from the agent's `models`, and values for its `configSchema`.
	Model ModelSelection `json:"model"`
	// The conversation, oldest first. It has at least one user message, and its
	// last message is a user message. Every message has at least one part.
	Messages []ModelMessage `json:"messages"`
	// Tools the model may call.
	Tools []ToolDefinition `json:"tools,omitempty"`
	// Whether the model may, must, or must not call a tool. Defaults to `auto`.
	ToolMode *ModelToolMode `json:"toolMode,omitempty"`
	// A hint for the most tokens the model should generate. A host SHOULD pass
	// it to the model, and MAY apply a lower limit or enforce it by its own
	// count. A host that can't limit output MAY ignore it. A caller with a
	// deadline unsubscribes when it passes rather than relying on this.
	MaxOutputTokens *int64 `json:"maxOutputTokens,omitempty"`
	// Who in the client asked. It never changes what the model receives; see
	// the host rules for what the host does with it.
	Requester *ModelRequester `json:"requester,omitempty"`
}

// Result of the `createModelResponse` command.
//
// An empty object on success.
//
// Stability: 1.0 - Early development.
type CreateModelResponseResult struct {
}

// Requests that the host load older historical turns into a chat state.
//
// The command result does not carry turns. Instead, before responding, the host
// MUST dispatch `chat/turnsLoaded` to insert any loaded turns into the chat
// channel's `turns` state, ahead of the already-loaded window, and update or
// clear `turnsNextCursor`.
//
// Before applying any operation that references a turn outside the currently
// loaded window, the host MUST eagerly load enough older turns into state for
// that operation to reduce against valid state.
//
// Hosts MAY load turns as {@link DeferredTurn | deferred} for clients that
// declared {@link ClientCapabilities.deferredTurns | `deferredTurns`}.
//
// Tail-window paging is legacy. It remains supported for 1.x clients, but new
// clients SHOULD declare `deferredTurns` and read history with
// {@link FetchDeferredTurnsParams | `fetchDeferredTurns`} instead.
//
// Stability: 3 - Legacy.
type FetchTurnsParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Opaque cursor from `ChatState.turnsNextCursor`.
	//
	// The host MUST reject unrecognised cursors with `InvalidParams`. Omit only
	// when asking the host to opportunistically load its next older page for the
	// chat, if any.
	Cursor *string `json:"cursor,omitempty"`
}

// Result of the `fetchTurns` command.
//
// Stability: 3 - Legacy.
type FetchTurnsResult struct {
}

// Stop receiving updates for a channel.
type UnsubscribeParams struct {
	// Channel URI to unsubscribe from
	Channel URI `json:"channel"`
}

// Fire-and-forget action dispatch (write-ahead). The client applies actions
// optimistically to local state and the server echoes them back as an
// {@link ActionEnvelope} once accepted.
//
// The client → server method is named `dispatchAction`; the server's reply
// arrives on the server → client `action` notification (params:
// {@link ActionEnvelope}).
type DispatchActionParams struct {
	// Channel URI this action targets
	Channel URI `json:"channel"`
	// Client sequence number
	ClientSeq int64 `json:"clientSeq"`
	// The action to dispatch
	Action StateAction `json:"action"`
}

// An MCP server identified by host-published session and customization state.
type McpServerAuthenticateTarget struct {
	Kind AuthenticateTargetKind `json:"kind"`
	// Session URI whose `SessionState.customizations` contains the MCP server.
	Session URI `json:"session"`
	// The server's session-unique `McpServerCustomization.id`, echoed from the
	// customization carrying `McpServerAuthRequiredState` or from
	// `ToolCallAuthRequiredState.contributor.customizationId`.
	CustomizationId string `json:"customizationId"`
}

// A registered model source. The host applies the credential only to that
// source, and publishes the request's `accountId` as the source's
// `ModelSource.accountId`.
//
// Stability: 1.0 - Early development.
type ModelSourceAuthenticateTarget struct {
	Kind AuthenticateTargetKind `json:"kind"`
	// The source's `ModelSource.id`.
	ModelSourceId string `json:"modelSourceId"`
}

// Pushes a Bearer token for a protected resource. The `resource` field MUST
// match a protected-resource identifier the client has discovered from the
// server — whether declared statically in `AgentInfo.protectedResources`,
// or discovered dynamically from a live `McpServerAuthRequiredState.resource`
// or `ToolCallAuthRequiredState.auth.resource` (each surfaced only once the
// corresponding MCP server or tool call actually challenges for auth), or
// from a registered model source's `ModelSource.credentialResource`.
// Servers MUST accept any `resource` value they have themselves advertised
// through one of these mechanisms, subject to the `target` rules. A
// `modelSource` target takes only the source's current
// `credentialResource.resource`.
//
// Tokens are delivered using [RFC 6750](https://datatracker.ietf.org/doc/html/rfc6750)
// (Bearer Token Usage) semantics. The client obtains the token from the
// authorization server(s) listed in the resource's metadata and pushes it
// to the server via this command.
type AuthenticateParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// The protected resource identifier. MUST match a `resource` value the
	// server has advertised — via `ProtectedResourceMetadata` in
	// `AgentInfo.protectedResources`, or via a live
	// `McpServerAuthRequiredState.resource`, `ToolCallAuthRequiredState.auth.resource`,
	// or `ModelSource.credentialResource`.
	Resource string `json:"resource"`
	// Bearer token obtained from the resource's authorization server
	Token string `json:"token"`
	// The access token's remaining lifetime, in seconds, when this
	// `authenticate` request is sent. This corresponds to `expires_in` in an
	// OAuth 2.0 token response (RFC 6749 section 5.1).
	//
	// If the client retained the original token response, it MUST subtract the
	// elapsed time before forwarding this value. Omit this field when the
	// authorization server did not supply an expiry or the expiry is otherwise
	// unknown. When supplied, the value MUST be a positive integer.
	//
	// This field is irrelevant when `token` is empty to revoke authentication
	// and SHOULD be omitted in that case.
	ExpiresIn *int64 `json:"expiresIn,omitempty"`
	// OAuth scopes the token grants, when known. Lets the server determine
	// whether a specific challenge — e.g. the `requiredScopes` on a live
	// `McpServerAuthRequiredState` or `ToolCallAuthRequiredState.auth` — is
	// satisfied without decoding the (opaque, server-specific) token itself.
	// Omit when the client doesn't track granted scopes separately from the
	// token.
	Scopes []string `json:"scopes,omitempty"`
	// Optional consumer of the token. Clients SHOULD include this when answering
	// a specific MCP server's `McpServerAuthRequiredState` or
	// `ToolCallAuthRequiredState` challenge, MUST include it when delivering a
	// registered model source's credential, and omit it for provider-level
	// resources (`AgentInfo.protectedResources` or `AuthRequired` -32007 data).
	//
	// For an `mcpServer` target, the host MUST apply the token only to that MCP
	// server in that session, never to sibling servers, other sessions, or
	// agent-level resources, even if they share the resource and scopes.
	// `resource` MUST still equal that server's advertised
	// `McpAuthRequirement.resource.resource`. The host MUST reject an unknown
	// session or customization, or a customization that is not an MCP server,
	// with `InvalidParams` (-32602).
	//
	// A registered model source takes its credential only through a
	// `modelSource` target, and the host rejects an untargeted `resource` that
	// matches only model source challenges with `InvalidParams` (-32602). See
	// [Model source credentials](/specification/authentication#model-source-credentials).
	//
	// Without a target, resource/scope matching is unchanged; the token may
	// satisfy every matching pending challenge. Older hosts ignore this field.
	Target *AuthenticateTarget `json:"target,omitempty"`
	// Optional identifier for the client's selected account, sent alongside the token.
	// Hosts can compare `accountId` values to detect when the underlying account has changed.
	// Hosts MUST treat `accountId` as an opaque string.
	// see {@link /specification/authentication#account-selection-hints | Account selection hints}.
	AccountId *string `json:"accountId,omitempty"`
	// Optional OpenID Connect ID Token issued with `token`, forwarded unchanged
	// (`id_token` in an OpenID Connect token response). Lets the host read
	// identity claims that the opaque access token and `accountId` do not expose.
	// see {@link /specification/authentication#id-tokens | ID tokens}.
	IdToken *string `json:"idToken,omitempty"`
}

// Result of the `authenticate` command.
//
// An empty object on success. If the token is invalid or the resource is
// unrecognized, the server MUST return a JSON-RPC error (e.g. `AuthRequired`
// `-32007` or `InvalidParams` `-32602`).
type AuthenticateResult struct {
}

// Creates a new terminal on the server.
//
// After creation, the client should subscribe to the terminal URI to receive
// state updates. The server dispatches `root/terminalsChanged` to update the
// root terminal list.
type CreateTerminalParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Initial owner of the terminal
	Claim TerminalClaim `json:"claim"`
	// Human-readable terminal name
	Name *string `json:"name,omitempty"`
	// Initial working directory URI
	Cwd *URI `json:"cwd,omitempty"`
	// Initial terminal width in columns
	Cols *int64 `json:"cols,omitempty"`
	// Initial terminal height in rows
	Rows *int64 `json:"rows,omitempty"`
}

// Disposes a terminal and kills its process if still running.
//
// The server dispatches `root/terminalsChanged` to remove the terminal from
// the root terminal list.
type DisposeTerminalParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
}

// Iteratively resolves the session configuration schema. The client sends the
// current partial session config and any user-filled metadata values. The server
// returns a property schema describing what additional metadata is needed,
// contextual to the current selections.
//
// The client calls this command whenever the user changes a significant input
// (e.g. picks a working directory, toggles a property). Each response returns
// the full current property set (not a delta). The returned `values` contain
// server-resolved defaults to pass to `createSession`.
type ResolveSessionConfigParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Agent provider ID
	Provider *string `json:"provider,omitempty"`
	// Working directory for the session
	WorkingDirectory *URI `json:"workingDirectory,omitempty"`
	// Current user-filled configuration values
	Config map[string]json.RawMessage `json:"config,omitempty"`
}

// Result of the `resolveSessionConfig` command.
type ResolveSessionConfigResult struct {
	// JSON Schema describing available configuration properties given the current context
	Schema SessionConfigSchema `json:"schema"`
	// Current configuration values (echoed back with server-resolved defaults applied)
	Values map[string]json.RawMessage `json:"values"`
}

// Queries the server for allowed values of a dynamic session config property.
//
// Used when a property in the schema returned by `resolveSessionConfig` has
// `enumDynamic: true`. The client sends a search query and receives matching
// values with display metadata.
type SessionConfigCompletionsParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Agent provider ID
	Provider *string `json:"provider,omitempty"`
	// Working directory for the session
	WorkingDirectory *URI `json:"workingDirectory,omitempty"`
	// Current user-filled configuration values (provides context for the query)
	Config map[string]json.RawMessage `json:"config,omitempty"`
	// Property id from the schema to query values for
	Property string `json:"property"`
	// Search filter text (empty or omitted returns default/recent values)
	Query *string `json:"query,omitempty"`
}

// Result of the `sessionConfigCompletions` command.
type SessionConfigCompletionsResult struct {
	// Matching value items
	Items []SessionConfigValueItem `json:"items"`
}

// A single value item returned by `sessionConfigCompletions`.
type SessionConfigValueItem struct {
	// The value to store in config
	Value string `json:"value"`
	// Human-readable display label
	Label string `json:"label"`
	// Optional secondary description
	Description *string `json:"description,omitempty"`
}

// Requests completion items for a partially-typed input (e.g. a user message
// the user is currently composing). Used to power `@`-mention pickers,
// file/symbol references, and similar inline-completion experiences.
//
// Servers SHOULD treat this command as best-effort and return promptly. The
// client SHOULD debounce calls to avoid flooding the server with requests on
// every keystroke.
type CompletionsParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// What kind of completion is being requested.
	Kind CompletionItemKind `json:"kind"`
	// The complete text of the input being completed (e.g. the full user
	// message text typed so far).
	Text string `json:"text"`
	// The character offset within `text` at which the completion is requested,
	// measured in UTF-16 code units. MUST satisfy `0 <= offset <= text.length`.
	Offset int64 `json:"offset"`
}

// A single completion item returned by the `completions` command.
//
// When the user accepts an item, the client SHOULD:
//  1. Replace the range `[rangeStart, rangeEnd)` in the input with `insertText`
//     (or insert `insertText` at the cursor when the range is omitted).
//  2. Associate the item's `attachment` with the resulting {@link Message}.
type CompletionItem struct {
	// The text inserted into the input when this item is accepted.
	InsertText string `json:"insertText"`
	// If defined, the start of the range in the input's `text` that is replaced
	// by `insertText`. The range is the half-open interval
	// `[rangeStart, rangeEnd)` of character offsets, measured in UTF-16 code
	// units.
	//
	// When omitted, the client SHOULD insert `insertText` at the cursor.
	//
	// Note: this range refers to positions in the *current* input. The
	// attachment's own `rangeStart`/`rangeEnd` (when present) refer to
	// positions in the final {@link Message.text} after the item is
	// accepted.
	RangeStart *int64 `json:"rangeStart,omitempty"`
	// The end of the range in the input's `text` that is replaced by
	// `insertText`. See {@link rangeStart}.
	RangeEnd *int64 `json:"rangeEnd,omitempty"`
	// The attachment associated with this completion item.
	Attachment MessageAttachment `json:"attachment"`
}

// Result of the `completions` command.
type CompletionsResult struct {
	// The completion items, in the order the server suggests displaying them.
	Items []CompletionItem `json:"items"`
}

// Invokes a server-defined {@link ChangesetOperation} against a changeset,
// a single file, or a line range.
//
// The server validates that `operationId` exists in the changeset's
// current `operations` list and that the requested `target.kind` is
// contained in the operation's `scopes`. Invalid combinations result in a
// JSON-RPC error.
//
// State changes resulting from invocation flow back through the normal
// `changeset/*` action stream on the relevant changeset URIs. Clients
// SHOULD NOT synthesise local optimistic changes for invocations unless
// the server explicitly opts in via a future capability.
type InvokeChangesetOperationParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Matches {@link ChangesetOperation.id} from the changeset's `operations` list.
	OperationId string `json:"operationId"`
	// Target of the operation. Required iff the chosen scope is
	// `'resource'` or `'range'`. Omit for changeset-scoped operations.
	Target *ChangesetOperationTarget `json:"target,omitempty"`
}

// Result of the {@link InvokeChangesetOperationParams | `invokeChangesetOperation`}
// command.
//
// Success is implicit: the server returns this result when it accepted
// the operation. Failure is signalled by rejecting the JSON-RPC request
// with an appropriate error code, not by any field on this result. The
// operation MAY still produce subsequent failure feedback through the
// {@link ChangesetStatusChangedAction | `changeset/statusChanged`} stream.
type InvokeChangesetOperationResult struct {
	// Optional human-readable message describing the result.
	Message *StringOrMarkdown `json:"message,omitempty"`
	// Optional follow-up: a URI to open (e.g. a PR), a content ref, etc.
	FollowUp *ChangesetOperationFollowUp `json:"followUp,omitempty"`
}

// Optional follow-up surfaced by the server after an operation completes —
// a {@link ContentRef} the client can fetch and display.
//
// Set `external` to `true` to open the content in the user's preferred
// external handler (e.g. browser); otherwise the client is expected to
// surface it inline.
type ChangesetOperationFollowUp struct {
	Content ContentRef `json:"content"`
	// When `true`, open in an external handler rather than inline.
	External *bool `json:"external,omitempty"`
}

// Discover event-trigger types available for a prospective session template.
//
// Hosts may vary definitions by provider, workspace, and session
// configuration. Schedule triggers are protocol-defined and therefore do not
// appear in this result. The result describes current authoring and validation
// choices. Saved {@link AutomationEventTrigger} values retain their selected
// event descriptors for display but do not establish current availability.
type ListAutomationTriggerDefinitionsParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Prospective provider id matching {@link AgentInfo.provider}, or omitted for the host default.
	Provider *string `json:"provider,omitempty"`
	// Prospective {@link AutomationSessionTemplate.workingDirectories}.
	WorkingDirectories []URI `json:"workingDirectories,omitempty"`
	// Prospective resolved {@link AutomationSessionTemplate.config}.
	SessionConfig map[string]json.RawMessage `json:"sessionConfig,omitempty"`
}

// Host-defined event trigger types available for the supplied context.
type ListAutomationTriggerDefinitionsResult struct {
	// Available event trigger definitions.
	Items []AutomationTriggerDefinition `json:"items"`
}

// Start a manual run of an automation.
//
// Manual execution is independent of {@link AutomationDefinition.enabled}.
// The host persists the run before beginning session side effects.
type RunAutomationParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Target {@link AutomationEntry.resource}.
	Automation URI `json:"automation"`
	// Durable client-generated idempotency key. Retrying with the same key and
	// automation MUST return the original run URI rather than create another
	// run.
	RequestId string `json:"requestId"`
}

// Result identifying the existing or newly created run.
type RunAutomationResult struct {
	// Subscribable `ahp-automation-run:` URI matching {@link AutomationRunState.resource}.
	Resource URI `json:"resource"`
}

// Load one older page into a catalogued automation's run-history state.
//
// The response only acknowledges the request. The updated full state arrives
// through {@link AutomationSetAction | `automation/set`} on the
// `ahp-automations://` channel, keeping all catalogue subscribers synchronized
// through the normal action stream.
type FetchAutomationRunsParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Target {@link AutomationEntry.resource}.
	Automation URI `json:"automation"`
	// Cursor previously received as {@link AutomationEntry.runsNextCursor}.
	// Omit to request the first page not already included by the snapshot.
	Cursor *string `json:"cursor,omitempty"`
}

// Empty acknowledgement; the updated automation state is delivered by action.
type FetchAutomationRunsResult struct {
}

// A single validation finding reported by
// {@link ValidateAutomationParams | `validateAutomation`}.
type AutomationProblem struct {
	// Optional RFC 6901 JSON Pointer into {@link ValidateAutomationResult.definition},
	// for example `"/triggers/1/config/labels"`. Omitted when the problem applies
	// to the definition as a whole rather than a specific field.
	Path *string `json:"path,omitempty"`
	// User-facing explanation of the problem.
	Message StringOrMarkdown `json:"message"`
	// Whether this finding blocks saving or is advisory.
	Severity AutomationProblemSeverity `json:"severity"`
}

// Validate and normalize a prospective automation definition without side
// effects.
//
// Clients call this command only when the host advertises
// {@link AutomationCapabilities.validate}. Validation persists nothing,
// captures no {@link AutomationSessionTemplate.customizations | customizations},
// and creates no runs.
//
// Hosts SHOULD run the same normalization and validation checks they run for
// {@link AutomationCreateRequestedAction | `automation/createRequested`} and
// {@link AutomationUpdateRequestedAction | `automation/updateRequested`}, so a
// definition with no {@link AutomationProblemSeverity.Error | error} problems
// is accepted unless underlying state changes in between. When
// {@link ValidateAutomationParams.automation | `automation`} is provided and
// does not exist, the host MUST return `NotFound`.
type ValidateAutomationParams struct {
	// Channel URI this command targets.
	Channel URI `json:"channel"`
	// Optional JSON-serializable metadata associated with this request.
	// Receivers MUST ignore keys they do not understand.
	Meta map[string]json.RawMessage `json:"_meta,omitempty"`
	// Complete prospective automation definition to validate.
	Definition AutomationDefinition `json:"definition"`
	// Existing {@link AutomationEntry.resource} being edited, if any.
	// Omit when validating a definition for a new automation.
	Automation *URI `json:"automation,omitempty"`
}

// Normalized definition and validation findings returned by
// {@link ValidateAutomationParams | `validateAutomation`}.
type ValidateAutomationResult struct {
	// The definition as the host would store it, after applying the same
	// normalization it applies on create or update (for example, normalizing
	// event-trigger titles and descriptions or updating
	// {@link AutomationChatTarget.session}).
	Definition AutomationDefinition `json:"definition"`
	// Validation findings for {@link ValidateAutomationResult.definition}.
	// Empty when the host would accept the definition without warnings.
	Problems []AutomationProblem `json:"problems"`
}

func (v *ForkChatSource) UnmarshalJSON(data []byte) error {
	disc, ok, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	if !ok {
		return missingDiscriminatorError("ForkChatSource", "kind")
	}
	if disc != "fork" {
		return unknownDiscriminatorError("ForkChatSource", "kind", disc)
	}
	type wire ForkChatSource
	var raw wire
	if err := json.Unmarshal(data, &raw); err != nil {
		return err
	}
	*v = ForkChatSource(raw)
	v.Kind = ChatSourceKindFork
	return nil
}

func (v ForkChatSource) MarshalJSON() ([]byte, error) {
	type wire ForkChatSource
	raw := wire(v)
	raw.Kind = ChatSourceKindFork
	return json.Marshal(raw)
}

func (v *SideChatSource) UnmarshalJSON(data []byte) error {
	disc, ok, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	if !ok {
		return missingDiscriminatorError("SideChatSource", "kind")
	}
	if disc != "sideChat" {
		return unknownDiscriminatorError("SideChatSource", "kind", disc)
	}
	type wire SideChatSource
	var raw wire
	if err := json.Unmarshal(data, &raw); err != nil {
		return err
	}
	*v = SideChatSource(raw)
	v.Kind = ChatSourceKindSideChat
	return nil
}

func (v SideChatSource) MarshalJSON() ([]byte, error) {
	type wire SideChatSource
	raw := wire(v)
	raw.Kind = ChatSourceKindSideChat
	return json.Marshal(raw)
}

func (v *ChatMoveToSessionDestination) UnmarshalJSON(data []byte) error {
	disc, ok, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	if !ok {
		return missingDiscriminatorError("ChatMoveToSessionDestination", "kind")
	}
	if disc != "session" {
		return unknownDiscriminatorError("ChatMoveToSessionDestination", "kind", disc)
	}
	type wire ChatMoveToSessionDestination
	var raw wire
	if err := json.Unmarshal(data, &raw); err != nil {
		return err
	}
	*v = ChatMoveToSessionDestination(raw)
	v.Kind = ChatMoveDestinationKindSession
	return nil
}

func (v ChatMoveToSessionDestination) MarshalJSON() ([]byte, error) {
	type wire ChatMoveToSessionDestination
	raw := wire(v)
	raw.Kind = ChatMoveDestinationKindSession
	return json.Marshal(raw)
}

func (v *ChatMoveToNewSessionDestination) UnmarshalJSON(data []byte) error {
	disc, ok, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	if !ok {
		return missingDiscriminatorError("ChatMoveToNewSessionDestination", "kind")
	}
	if disc != "newSession" {
		return unknownDiscriminatorError("ChatMoveToNewSessionDestination", "kind", disc)
	}
	type wire ChatMoveToNewSessionDestination
	var raw wire
	if err := json.Unmarshal(data, &raw); err != nil {
		return err
	}
	*v = ChatMoveToNewSessionDestination(raw)
	v.Kind = ChatMoveDestinationKindNewSession
	return nil
}

func (v ChatMoveToNewSessionDestination) MarshalJSON() ([]byte, error) {
	type wire ChatMoveToNewSessionDestination
	raw := wire(v)
	raw.Kind = ChatMoveDestinationKindNewSession
	return json.Marshal(raw)
}

// ─── ChatSource Union ─────────────────────────────────────────────────

// ChatSource identifies how a new chat uses a source chat.
type ChatSource struct {
	Value isChatSource
}

// isChatSource is the marker interface implemented by every
// concrete variant of ChatSource.
type isChatSource interface{ isChatSource() }

func (*ForkChatSource) isChatSource() {}
func (*SideChatSource) isChatSource() {}

// ChatSourceUnknown carries an unrecognized ChatSource variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ChatSourceUnknown struct {
	Raw json.RawMessage
}

func (*ChatSourceUnknown) isChatSource() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *ChatSource) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "fork":
		var value ForkChatSource
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "sideChat":
		var value SideChatSource
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ChatSourceUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ChatSource) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ChatSourceUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// ─── ChatMoveDestination Union ────────────────────────────────────────

// Destination of an atomic chat move.
type ChatMoveDestination struct {
	Value isChatMoveDestination
}

// isChatMoveDestination is the marker interface implemented by every
// concrete variant of ChatMoveDestination.
type isChatMoveDestination interface{ isChatMoveDestination() }

func (*ChatMoveToSessionDestination) isChatMoveDestination()    {}
func (*ChatMoveToNewSessionDestination) isChatMoveDestination() {}

// ChatMoveDestinationUnknown carries an unrecognized ChatMoveDestination variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type ChatMoveDestinationUnknown struct {
	Raw json.RawMessage
}

func (*ChatMoveDestinationUnknown) isChatMoveDestination() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *ChatMoveDestination) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "session":
		var value ChatMoveToSessionDestination
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "newSession":
		var value ChatMoveToNewSessionDestination
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &ChatMoveDestinationUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ChatMoveDestination) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*ChatMoveDestinationUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(u.Value)
}

// ─── AuthenticateTarget Union ─────────────────────────────────────────

// AuthenticateTarget identifies the consumer of an authentication token.
type AuthenticateTarget struct {
	Value isAuthenticateTarget
}

// isAuthenticateTarget is the marker interface implemented by every
// concrete variant of AuthenticateTarget.
type isAuthenticateTarget interface{ isAuthenticateTarget() }

func (*McpServerAuthenticateTarget) isAuthenticateTarget()   {}
func (*ModelSourceAuthenticateTarget) isAuthenticateTarget() {}

// AuthenticateTargetUnknown carries an unrecognized AuthenticateTarget variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.
type AuthenticateTargetUnknown struct {
	Raw json.RawMessage
}

func (*AuthenticateTargetUnknown) isAuthenticateTarget() {}

// UnmarshalJSON decodes the variant indicated by the "kind" discriminator.
func (u *AuthenticateTarget) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "mcpServer":
		var value McpServerAuthenticateTarget
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "modelSource":
		var value ModelSourceAuthenticateTarget
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		raw := make(json.RawMessage, len(data))
		copy(raw, data)
		u.Value = &AuthenticateTargetUnknown{Raw: raw}
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u AuthenticateTarget) MarshalJSON() ([]byte, error) {
	if unk, ok := u.Value.(*AuthenticateTargetUnknown); ok {
		if len(unk.Raw) == 0 {
			return []byte("null"), nil
		}
		return unk.Raw, nil
	}
	if u.Value == nil {
		return []byte("null"), nil
	}
	data, err := json.Marshal(u.Value)
	if err != nil {
		return nil, err
	}
	var object map[string]json.RawMessage
	if err := json.Unmarshal(data, &object); err != nil {
		return nil, err
	}
	if object == nil {
		return data, nil
	}
	switch u.Value.(type) {
	case *McpServerAuthenticateTarget:
		object["kind"] = json.RawMessage("\"mcpServer\"")
	case *ModelSourceAuthenticateTarget:
		object["kind"] = json.RawMessage("\"modelSource\"")
	}
	return json.Marshal(object)
}

// ─── ReconnectResult Union ────────────────────────────────────────────

// ReconnectResult is the result of the `reconnect` command.
type ReconnectResult struct {
	Value isReconnectResult
}

// isReconnectResult is the marker interface implemented by every
// concrete variant of ReconnectResult.
type isReconnectResult interface{ isReconnectResult() }

func (*ReconnectReplayResult) isReconnectResult()   {}
func (*ReconnectSnapshotResult) isReconnectResult() {}

// UnmarshalJSON decodes the variant indicated by the "type" discriminator.
func (u *ReconnectResult) UnmarshalJSON(data []byte) error {
	disc, ok, err := readDiscriminator(data, "type")
	if err != nil {
		return err
	}
	if !ok {
		return missingDiscriminatorError("ReconnectResult", "type")
	}
	switch disc {
	case "replay":
		var value ReconnectReplayResult
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	case "snapshot":
		var value ReconnectSnapshotResult
		if err := json.Unmarshal(data, &value); err != nil {
			return err
		}
		u.Value = &value
	default:
		return unknownDiscriminatorError("ReconnectResult", "type", disc)
	}
	return nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u ReconnectResult) MarshalJSON() ([]byte, error) {
	if u.Value == nil {
		return []byte("null"), nil
	}
	data, err := json.Marshal(u.Value)
	if err != nil {
		return nil, err
	}
	var object map[string]json.RawMessage
	if err := json.Unmarshal(data, &object); err != nil {
		return nil, err
	}
	if object == nil {
		return data, nil
	}
	switch u.Value.(type) {
	case *ReconnectReplayResult:
		object["type"] = json.RawMessage("\"replay\"")
	case *ReconnectSnapshotResult:
		object["type"] = json.RawMessage("\"snapshot\"")
	}
	return json.Marshal(object)
}

// ─── Changeset Operation Unions ───────────────────────────────────────

// ChangesetOperationTarget identifies the file or range a
// ChangesetOperation should act on.
type ChangesetOperationTarget struct {
	Value isChangesetOperationTarget
}

// isChangesetOperationTarget is the marker interface for the two variants.
type isChangesetOperationTarget interface{ isChangesetOperationTarget() }

// ChangesetOperationResourceTarget targets an entire resource.
type ChangesetOperationResourceTarget struct {
	Kind     string  `json:"kind"`
	Resource URI     `json:"resource"`
	Side     *string `json:"side,omitempty"`
	Nonce    *string `json:"nonce,omitempty"`
}

func (*ChangesetOperationResourceTarget) isChangesetOperationTarget() {}

// ChangesetOperationRangeTarget targets a range within a resource.
type ChangesetOperationRangeTarget struct {
	Kind     string    `json:"kind"`
	Resource URI       `json:"resource"`
	Side     *string   `json:"side,omitempty"`
	Range    TextRange `json:"range"`
	Nonce    *string   `json:"nonce,omitempty"`
}

func (*ChangesetOperationRangeTarget) isChangesetOperationTarget() {}

// UnmarshalJSON dispatches on the `kind` discriminator.
func (t *ChangesetOperationTarget) UnmarshalJSON(data []byte) error {
	disc, _, err := readDiscriminator(data, "kind")
	if err != nil {
		return err
	}
	switch disc {
	case "resource":
		var v ChangesetOperationResourceTarget
		if err := json.Unmarshal(data, &v); err != nil {
			return err
		}
		t.Value = &v
	case "range":
		var v ChangesetOperationRangeTarget
		if err := json.Unmarshal(data, &v); err != nil {
			return err
		}
		t.Value = &v
	default:
		return &json.UnmarshalTypeError{Value: "ChangesetOperationTarget"}
	}
	return nil
}

// MarshalJSON encodes the active variant.
func (t ChangesetOperationTarget) MarshalJSON() ([]byte, error) {
	if t.Value == nil {
		return []byte("null"), nil
	}
	return json.Marshal(t.Value)
}
