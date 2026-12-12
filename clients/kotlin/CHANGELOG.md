# Changelog — `com.microsoft.agenthostprotocol:agent-host-protocol` (Kotlin)

All notable changes to the Kotlin/JVM client library are documented here. See
[`../../CHANGELOG.md`](../../CHANGELOG.md) for the protocol spec changelog and
[`release-metadata.json`](release-metadata.json) for the machine-readable
mapping between the current source tree and protocol versions.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and the package follows [SemVer](https://semver.org).

The `clients/kotlin/pipeline.yml` ADO publish pipeline refuses to publish a `kotlin/vX.Y.Z` tag
whose matching `## [X.Y.Z]` heading is missing from this file. Snapshot
versions (`*-SNAPSHOT`) are explicitly rejected by the publish pipeline; bump
`VERSION_NAME` in `gradle.properties` to a non-SNAPSHOT value before tagging.

## [Unreleased]

## [1.1.0] — 2026-11-12

Implements AHP 1.1.0.

### Added

- Add optional `InitializeResult.environment.pathStyle` (`posix` or `windows`) so clients can parse and format host paths using the host's native path grammar instead of guessing locally.
- Add optional `CreateChatParams.title` so clients can choose an initial display title when creating a chat.
- Add optional `SessionModelInfo.vendor` so clients can display the model vendor reported by the provider separately from the owning agent provider. ([#503](https://github.com/microsoft/agent-host-protocol/issues/503))
- Add experimental windowed delivery for subscriptions so fast producers do not overwhelm slow clients: peers negotiate soft `windowBytes` and hard `maxFrameBytes` limits using UTF-16 JSON-RPC message sizes, split large messages with `channel/frame`, return cumulative credit with `channel/credit`, renegotiate fresh zero-based windows in `reconnect.windows`, and expose generated `@windowExempt` helpers (`WINDOW_EXEMPT_METHODS` and `countsAgainstWindow`) for control notifications that do not count against the window. ([#492](https://github.com/microsoft/agent-host-protocol/issues/492))
  ```ts
  // Offer windowed delivery on subscribe
  await client.request('subscribe', {
    channel: 'ahp-terminal:/t1',
    flowControl: { receive: { windowBytes: 262144, maxFrameBytes: 16384 } },
  });
  // Return cumulative UTF-16 byte credit after processing incoming data
  client.notify('channel/credit', { channel: 'ahp-terminal:/t1', consumedBytes });
  ```
  Read more in [Windowed Delivery](https://microsoft.github.io/agent-host-protocol/specification/windowed-delivery).
- Add `EmptyState` (`{}`) to `Snapshot.state` for channels with no state fields, such as telemetry and TCP channels. Windowed subscriptions always start with `channel/snapshot`, whereas ordinary subscriptions may send or omit an `EmptyState` snapshot; clients must accept both and ignore unrecognized snapshot shapes.
  Read more in [Channels and Subscriptions](https://microsoft.github.io/agent-host-protocol/specification/subscriptions).
- Add an experimental TCP channel (`createTcpConnection`, `tcp/data`, `tcp/eof`, and `tcp/reset`, gated by `InitializeResult.tcpConnections`) so clients can forward TCP connections opened on the host's network over a windowed subscription; connections close if the AHP transport drops. ([#488](https://github.com/microsoft/agent-host-protocol/issues/488))
  ```ts
  const channel = 'ahp-tcp:/t1';
  await client.request('createTcpConnection', { channel, host: 'localhost', port: 3000 });
  await client.request('subscribe', {
    channel,
    flowControl: { receive: { windowBytes: 262144, maxFrameBytes: 16384 } },
  });
  client.notify('tcp/data', { channel, data: base64Bytes });
  ```
  Read more in [TCP Channel](https://microsoft.github.io/agent-host-protocol/specification/tcp-channel).
- Add per-chat configuration (`ChatState.config`, `chat/configChanged`, and `SessionConfigPropertySchema.chatMutable`) so settings like tool auto-approval can be changed for one chat without affecting sibling chats; `ChatConfigState.values` does not inherit from the session (missing keys use the schema default), and optional `ChatConfigState.schema` overrides the session schema when a chat uses a different agent provider.
  ```ts
  client.notify('dispatchAction', {
    channel: chatUri,
    clientSeq: 1,
    action: { type: 'chat/configChanged', config: { autoApprove: true } },
  });
  ```
  Read more in [Chat Channel — Per-chat configuration](https://microsoft.github.io/agent-host-protocol/specification/chat-channel#per-chat-configuration).
- Add per-chat agent providers (`CreateChatParams.provider` and `provider` on `ChatSummary`, `ChatState`, and `SessionChatSummary`, gated by `InitializeResult.multipleChatProviders`) so a single session can mix chats backed by different agent providers; omitting `provider` uses the session's provider, and forks and side chats keep their source chat's provider.
  ```ts
  await client.request('createChat', {
    channel: sessionUri,
    chat: 'ahp-chat:/<uuid>',
    provider: 'claude',
  });
  ```
  Read more in [Chat Channel — Chat providers](https://microsoft.github.io/agent-host-protocol/specification/chat-channel#chat-providers).
- Add optional `ChangesetFile.status` (a bitset of `ChangesetFileStatus` flags, starting with `Editing`) so hosts can report ongoing per-file edits in changeset snapshots and actions without provider-specific metadata. ([#538](https://github.com/microsoft/agent-host-protocol/issues/538))
  Read more in [Changesets — Per-file Editing Activity](https://microsoft.github.io/agent-host-protocol/guide/changesets#per-file-editing-activity).
- Add optional optimistic-concurrency nonces (`ChangesetFile.nonce` and `ChangesetOperationTarget.nonce`) so hosts can reject `invokeChangesetOperation` calls targeting superseded file edits with `Conflict` without requiring a capability or breaking clients that omit nonces. ([#538](https://github.com/microsoft/agent-host-protocol/issues/538))
- Add the `chat/moved` action, dispatched on a chat's channel after a cross-session `moveChat` to notify subscribers of its new `session` URI and updated relative `provider` and `config.schema`.
  Read more in [Chat Channel — Moving chats](https://microsoft.github.io/agent-host-protocol/specification/chat-channel#moving-chats).
- Add optional producer-recorded `startedAt` and `duration` fields to `ReasoningResponsePart` and `chat/reasoning` actions so each contiguous reasoning run's timing is preserved across snapshots, reconnects, and history restoration.
  Read more in [Chat Channel — Reasoning timing](https://microsoft.github.io/agent-host-protocol/specification/chat-channel#reasoning-timing).
- Add optional `ToolCallResult.resultMetadata` to carry MCP `CallToolResult._meta` separately from host/provider tool-call metadata and preserve it through result confirmation.
- Add optional byte-range parameters (`position` and `length`) to `resourceRead` and a total-size indicator (`ResourceReadResult.size`) so callers can read slices of large resources without splitting UTF-8 sequences; a response without `size` contains the whole resource. ([#554](https://github.com/microsoft/agent-host-protocol/issues/554))
  ```ts
  const slice = await client.request('resourceRead', {
    channel: 'ahp-root://',
    uri: 'file:///workspace/logo.png',
    position: 0,
    length: 16,
  });
  // slice.size is present iff the receiver honored the byte range
  ```
- Document that peers should serve `resourceRead` requests for URIs they publish as content, including HTTP(S) URLs that the other peer cannot reach directly (such as a loopback dev server).
- Add optional `McpServerCustomization.children` to surface MCP-served skills (SEP-2640) inside MCP server customizations, toggleable by ID via `session/customizationToggled`.
  Read more in [Customizations](https://microsoft.github.io/agent-host-protocol/guide/customizations).
- Add optional `AuthenticateParams.accountId` to carry an opaque client-local account hint alongside tokens so hosts can detect account switches without changing token validation.
  Read more in [Authentication — Account selection hints](https://microsoft.github.io/agent-host-protocol/specification/authentication#account-selection-hints).

### Changed

- Unify steering and queued input in `ChatState.queuedMessages` with an optional `PendingMessage.kind` (`steering` or `queued`, defaulting to `queued`) using existing per-ID pending actions; new IDs append, kind changes replace in place, UIs group steering first without mutating raw order, and the latest steering entry is mirrored to the deprecated `steeringMessage` slot for older clients.
  ```ts
  client.notify('dispatchAction', {
    channel: chatUri,
    clientSeq: 1,
    action: { type: 'chat/pendingMessageSet', kind: 'steering', id: 'p1', message },
  });
  ```
- Add a `provider` parameter to `ChatState`, `ChatSummary`, and `SessionChatSummary`, which shifts their positional constructor arguments and `componentN` destructuring (prefer named arguments).
- Allow non-`user` message origins (such as `automation` or `systemNotification`) in client-submitted `chat/turnStarted` and `chat/pendingMessageSet` actions. ([#542](https://github.com/microsoft/agent-host-protocol/issues/542))
- Rename experimental `CanvasState.url` to `CanvasState.uri` to hold an absolute content URI (typically HTTP(S)); clients that cannot load the URI directly can fetch it and its relative references via `resourceRead`.
- Preserve unknown JSON members on automation patch objects and nested shared types via an `extra` property so newer fields survive round-trips; Kotlin consumers must recompile against the updated data classes. ([#592](https://github.com/microsoft/agent-host-protocol/issues/592))
- Standardize annotations channel URIs on `ahp-annotations:/<uuid>` using the owning session's ID; clients should read `AnnotationsSummary.resource` rather than constructing the URI manually.

### Fixed

- Fix snapshot decoding so unrecognized channel states no longer fail; unknown states are preserved as an `Unknown` variant with their raw JSON and ignored by state mirrors.

### Security

- Add optional `AuthenticateParams.target` to bind a pushed OAuth token to a specific MCP server by session URI and customization ID, preventing credentials from leaking to other consumers that share a protected resource and scopes.
  ```ts
  await client.request('authenticate', {
    channel: 'ahp-root://',
    resource: 'https://mcp.example.com',
    token: accessToken,
    target: {
      kind: 'mcpServer',
      session: sessionUri,
      customizationId: 'mcp-server-1',
    },
  });
  ```
  Read more in [Authentication — Token Delivery](https://microsoft.github.io/agent-host-protocol/specification/authentication#token-delivery).

## [1.0.0] — 2026-10-02

Implements AHP 1.0.0.

### Added

- `AuthenticateParams.expiresIn` carries an OAuth access token's remaining lifetime in seconds.
- `SessionSummary.chats`, `SessionChatSummary.interactivity`, and `SessionSummary.defaultChat` expose lightweight chat navigation data without requiring a session subscription.
- `chat/isArchivedChanged` action for archiving a chat independently of its session.
- `ChatState.changesets` and `chat/changesetsChanged` expose each chat's changeset catalogue through the subscribed chat channel.
- `AutomationDefinition.disableConditions` supports `afterRuns` (`max`) and `afterDate` (`date`) rules combined with logical OR, with at most one condition per kind. Host-owned `AutomationEntry.runCount` tracks the current scheduled-run allowance. Edit conditions through `automation/updateRequested`: omission leaves them unchanged, an array replaces them, and `[]` removes all conditions without re-enabling the automation.
- `ChangesetStatus.Recomputing` distinguishes refreshes of a completed result from initial changeset computation.
- `ConfigPropertySchema.minItems` and `ConfigPropertySchema.maxItems` express array cardinality for `type: "array"` config properties. ([#432](https://github.com/microsoft/agent-host-protocol/issues/432))
- `McpServerStartingState.blocking` flag indicating that message processing may be held on the server, and the client-dispatchable `session/mcpServerBackgroundRequested` action asking the host to background such a startup.
- `AutomationSessionTemplate.customizations` lets automations carry client plugins (skills, agents, prompts, rules) that the host captures when the definition is saved, with the host-owned copies reported in `AutomationEntry.customizations` and support advertised by `AutomationCapabilities.customizations`.
- Hosts can advertise chat-owned canvas channel references and synchronize live presentation metadata and source URLs on experimental per-canvas channels.
- Atomic stable-URI `moveChat` transfer and same-session ordering for host-authorized chats, with per-chat `movable` discovery and durable authoritative catalogs.
- Expose chat-owned background work (background shells and subagents) in chat state, with `chat/backgroundWorkSet` and `chat/backgroundWorkRemoved` actions independent of turn lifetime.
- `ChatSummary.changes` and `ChatState.changes` provide aggregate file-change counts without requiring a changeset subscription.
- `SessionChatSummary.status` exposes per-chat archived state via `SessionStatus.IsArchived` in the lightweight chat catalog without requiring a session subscription.
- `chat/isReadChanged` action and optional `SessionChatSummary.status` projection for independently tracking the status of any known chat, including the default chat; the status bitset replaces the unreleased `isRead` and `archived` catalog fields.
- `SessionChatSummary.changes` exposes per-chat change counts in the lightweight chat catalog without requiring a session subscription.

### Changed

- Historical `ToolResultTerminalContent.resource` subscriptions return lazily reconstructed exited terminal state with retained output.
- `FileEdit` and preview `edits` now use named models in generated SDKs. This breaks affected SDK APIs but keeps JSON shapes unchanged.
- Advertise only the 1.0.0 and 0.9.0 protocol compatibility baselines independently of the development version. Host-side negotiation helpers select the highest client-offered version within either caret-compatible range and report malformed offers explicitly.

## [0.9.0] — 2026-08-28

Implements AHP 0.9.0.

### Added

- Automation catalogue and automation-run channels, including self-contained host-defined event triggers and automation-origin messages, for shared trigger-based agent session workflows.
- Turn errors are durable response parts, and resumable errors can reopen the same turn through `chat/turnResume`.
- `InitializeResult._meta` for hosts to advertise implementation-specific extension capabilities in initialize responses.

### Changed

- Annotations now carry an `origin` with a required session URI and optional chat URI and turn ID.
- Renamed the failed session lifecycle value from `creationFailed` to `failed`.
- `TerminalSessionClaim` now requires the chat URI that owns the terminal.
- Terminal state now uses an explicit `running`/`exited` lifecycle that preserves exits without an exit code.
- Generated clients now preserve unknown values for nonexhaustive protocol enums and their discriminated unions.
- `SessionToolClientExecutionRequest.toolCall` is narrowed to a running tool-call state.
- Automation catalogue snapshots now use `AutomationState.entries`, whose items are named `AutomationEntry`.

### Removed

- Removed `error` from `changeset/contentChanged`; changeset failures are represented by `changeset/statusChanged`.
- Removed session-level forking from `createSession`; use chat forking instead.
- `ContentNotFound` is no longer an exported AHP error code; `-32006` remains reserved and unassigned.

### Fixed

- Chat reducers now derive `modifiedAt` from turn action data instead of local wall clocks.

## [0.8.0] — 2026-08-17

Implements AHP 0.8.0.

### Added

- Optional `_meta` request metadata on all command parameters.
- `ClientPluginCustomization` can publish child enablement decisions.
- Reserve the `x-` prefix for implementation-defined channel URI schemes, commands, notifications, and actions. ([#367](https://github.com/microsoft/agent-host-protocol/issues/367))
- `session/workingDirectoryReplaced` atomically replaces a working-directory entry, including a replaceable primary. ([#392](https://github.com/microsoft/agent-host-protocol/issues/392))

### Changed

- Renamed `ResourceReponsePart` to `ResourceResponsePart`, correcting a misspelling. The Rust and Go clients already exposed the corrected name via generator-level renames; the TypeScript, Kotlin and Swift clients previously carried the typo, so the type now has one consistent name across all five clients.
- `SessionState.inputNeeded` entries of kind `toolClientExecution` no longer raise `SessionStatus.InputNeeded`. Such an entry is work delegated to a client, not a user prompt, so a session stays `InProgress` while a client tool runs.
- `Customization` enablement now carries scoped host-published provenance, and `session/customizationToggled` replaces its complete decision set.
- `auth/required` now carries complete `ProtectedResourceMetadata` in its required `resource` field.

### Fixed

- `session/workingDirectoryReplaced` retains an earlier duplicate replacement so a later replacement cannot move a protected primary, and `primaryReplacement` may accompany `immutablePrimary` for safe legacy-client compatibility.

## [0.7.0] — 2026-07-31

Implements AHP 0.7.0.

### Added

- Capability-gated side chats can start from a chat turn and return bounded chat transcripts as message attachments.
- Multiroot session support: `AgentCapabilities.multipleWorkingDirectories` capability (with `immutablePrimary`, which pins `workingDirectories[0]` as a fixed primary root that clients MUST NOT remove or reorder), `CreateSessionParams.workingDirectories` and `SessionMetadata.workingDirectories` (equal-peer set, mirrored onto `SessionState`/`SessionSummary`), `CreateChatParams.workingDirectories` and `ChatState`/`ChatSummary.workingDirectories` (a subset of the session's set), and the client-dispatchable `session/workingDirectorySet` / `session/workingDirectoryRemoved` and `chat/workingDirectorySet` / `chat/workingDirectoryRemoved` actions for mutating those sets. ([#337](https://github.com/microsoft/agent-host-protocol/issues/337))
- `result` on `ToolResultTerminalContent` (`exitCode`, `preview`, `truncated`), present once the command exits. ([#323](https://github.com/microsoft/agent-host-protocol/issues/323))
- Optional `isPty` metadata on `ToolResultTerminalContent` and `TerminalState` indicating whether a terminal resource is PTY-backed. ([#322](https://github.com/microsoft/agent-host-protocol/issues/322))
- Side-chat sources and origins can now carry an immutable selected-text snapshot with optional response-part provenance.

### Changed

- Side-chat sources and origins now carry stable `turnId` references instead of nested active/completed turn snapshots.
- `MessageChatAttachment.endTurn` is optional; hosts pin the latest completed turn when it is omitted, and chat attachments may reference chats in other sessions.
- `chat/toolCallReady` may finalize a tool call's provisional contributor and intention without changing client execution ownership.
- Final tool input may be inline or a lazy `ContentRef`, and streaming deltas may include partial parameters.

### Removed

- `ToolResultTerminalCompleteContent`; command completion data now lives on `ToolResultTerminalContent`. ([#322](https://github.com/microsoft/agent-host-protocol/issues/322), [#323](https://github.com/microsoft/agent-host-protocol/issues/323))
- Non-standard `resource_encryption_alg_values_supported` and `resource_encryption_enc_values_supported` fields from `ProtectedResourceMetadata`. ([#368](https://github.com/microsoft/agent-host-protocol/issues/368))

### Fixed

- `createChat.source` is once again a fully discriminated union: fork and side-chat sources both require a `kind`, and missing or unknown kinds are rejected.
- Restored authentication documentation in the `authenticate` command and `McpAuthRequirement` that a secret-scanner had redacted, including a corrupted `WWW-Authenticate: Bearer scope="…"` header example.

## [0.6.0] — 2026-07-20

Implements AHP 0.6.0.

### Added

- `Changeset.capabilities` with a `review` presence flag (`ChangesetCapabilities`) so a changeset can advertise support for the per-file review workflow up-front on the session's changeset list. ([#328](https://github.com/microsoft/agent-host-protocol/issues/328))
- Optional `_meta` slot on `SystemNotificationResponsePart`, following the MCP `_meta` convention. A host MAY attach a machine-readable descriptor of what triggered the notification so clients can categorize, icon, group, filter, or localize it without parsing `content`. ([#308](https://github.com/microsoft/agent-host-protocol/issues/308))
- `chat/turnStarted` carries a `startedAt` timestamp, `chat/turnComplete`/`chat/turnCancelled`/`chat/error` carry an elapsed `duration` (milliseconds, producer's own clock), and completed turns expose their start time and duration.
- Asynchronous tool-call risk assessments with a model-provided explanation and normalized safety score.
- `ToolCallStatus.AuthRequired` tool call state and `chat/toolCallAuthRequired` / `chat/toolCallAuthResolved` actions so a running MCP-contributed tool call can pause mid-execution on an OAuth challenge (`McpAuthRequirement`) and resume once the client authenticates; surfaced at the session level via a new `toolAuthentication` `SessionInputRequest` variant, and `AuthenticateParams` gained an optional `scopes` field and now accepts resources discovered from a live `McpServerAuthRequiredState` or `ToolCallAuthRequiredState` in addition to `AgentInfo.protectedResources`. `chat/toolCallComplete` now also accepts a failed result while a tool call is `auth-required`, letting a client cancel that invocation without completing the authentication challenge.
- `AhpCommands.ping(id)` request factory for protocol-level connection liveness, mirroring the TypeScript client's `AhpClient.ping()`.
- `McpAuthRequirement.oauthClient` metadata for pre-registered public and confidential OAuth clients.

### Changed

- Renamed the changeset review action `changeset/filesReviewedChanged` to `changeset/filesReviewChanged` (field `fileIds` → `files`) and made it client-dispatchable, so a reviewer can toggle a file's `reviewed` flag directly through the write-ahead reducer. ([#328](https://github.com/microsoft/agent-host-protocol/issues/328))
- Input requests now live in turn `responseParts`, with an optional `response` until `chat/inputCompleted` submits the result. ([#327](https://github.com/microsoft/agent-host-protocol/issues/327))

## [0.5.2] — 2026-07-09

Implements AHP 0.5.2.

### Added

- `ToolResultTerminalCompleteContent` for terminal-style completion metadata in tool
  results.
- Optional `enabled` field on the child customization types
  (`AgentCustomization`, `SkillCustomization`, `PromptCustomization`,
  `RuleCustomization`, `HookCustomization`).
- `disableUserInvocation` on `SkillCustomization`, plus `disableModelInvocation`
  and `disableUserInvocation` on `AgentCustomization`.
- Optional `reviewed` field on `ChangesetFile`. Omitting it (or setting it to
  `null`) signals that the server does not support the file "review"
  functionality.
- `changeset/filesReviewedChanged` action for servers to update the `reviewed`
  flag of one or more changeset files.
- Optional `meta` (wire `_meta`) provider-metadata field on every customization
  type, moved from `AgentCustomization` up to the shared customization base so
  `PluginCustomization`, `ClientPluginCustomization`, `DirectoryCustomization`,
  `SkillCustomization`, `PromptCustomization`, `RuleCustomization`,
  `HookCustomization`, and `McpServerCustomization` all carry it.
- Optional `serverInfo` on `InitializeResult` and `clientInfo` on
  `InitializeParams`, each an `Implementation` (`name`, optional `version`,
  optional `title`), identifying the implementation and build behind either side
  of the handshake. Informational only — MUST NOT be used for feature detection.
- Optional `terminalCommandPrefix` on `InitializeResult` for hosts that support
  interpreting `!`-prefixed user messages as terminal commands.
- Optional `version` field on `PluginCustomization` (inherited by
  `ClientPluginCustomization`), carrying the plugin's semver sourced from the
  Open Plugins manifest. Provenance / display only.
- `session/mcpServerStartRequested` and `session/mcpServerStopRequested`
  actions for clients to ask the host to start or stop MCP servers; stopping
  moves an `authRequired` server to `stopped` so it no longer waits on
  authentication.
- `InputRequestResponsePart` and the `ResponsePartInputRequest` variant. The
  reducer now records a resolved input request in the active turn's
  `responseParts` on `StateActionChatInputCompleted` — embedding the resolved
  `ChatInputRequest` (final `answers`) and the `response` (`accept`, `decline`,
  or `cancel`) — so the outcome persists after the live request is removed.
  Abandoned requests still record nothing ([#324](https://github.com/microsoft/agent-host-protocol/issues/324)).

### Changed

- The `session/customizationToggled` reducer now toggles any top-level
  customization (`plugin`, `directory`, or top-level `mcpServer`) or an
  individual child by `id`, setting that entry's `enabled`.

## [0.5.1] — 2026-07-02

Implements AHP 0.5.1.

### Added

- Optional `nonce` field on `ContentRef`.
- `SubscribeParams.delivery.maxLatencyMs` for clients to request a maximum
  subscription delivery latency, including `0` for no intentional coalescing.
- Optional `capabilities` field on `AgentInfo` (`AgentCapabilities` with a
  nested `multipleChats` capability carrying `fork`) so clients gate multi-chat
  and fork via advertised capabilities instead of provider-id switches.
- Cursor-based pagination for `listSessions`, via new shared `PaginatedParams`
  (`limit` + `cursor`) and `PaginatedResult` (`nextCursor`) types:
  `ListSessionsParams` and `ListSessionsResult` now carry these fields, letting
  clients page through a large session catalogue. Fully additive — omitting the
  fields preserves prior behaviour.
- `SubscribeParams.view.turns`, `ChatState.turnsNextCursor`, and the
  `chat/turnsLoaded` action so clients can subscribe to a bounded tail of chat
  history and page older turns into the reduced chat state on demand.
- `SessionState.inputNeeded` — a session-level aggregate of outstanding input
  requests across all chats (`SessionInputRequest` sealed interface with
  `SessionChatInputRequest`, `SessionToolConfirmationRequest`, and
  `SessionToolClientExecutionRequest`), plus the `SessionInputNeededSetAction` /
  `SessionInputNeededRemovedAction` actions and the `ToolCallConfirmationState`
  union. The session reducer maintains the `SessionStatus.INPUT_NEEDED` activity
  bit from the queue, clearing it (falling back to `IN_PROGRESS`) when the last
  entry is removed.
- Optional `intention` field on `ChatToolCallStartAction` and every tool-call
  lifecycle state.
- Optional `model` and `tools` fields on `AgentCustomization` for a custom
  agent's pinned model and tool allowlist.

### Changed

- `fetchTurns` now accepts `cursor` from `ChatState.turnsNextCursor` and returns
  an empty result after the host has loaded older turns into chat state, instead
  of returning a detached `{ turns, hasMore }` page.
- Generated clients now advertise only protocol `0.5.1`, since the `fetchTurns`
  contract is not wire-compatible with `0.5.0`.

### Removed

- `filter` field from `ListSessionsParams`. It was an untyped placeholder with
  no defined semantics; it will return with a concrete shape once session
  filtering/sorting is specified.

### Fixed

- `SnapshotState` now decodes the `Chat` variant. Its serializer previously never
  matched `ChatState`, so chat snapshots decoded as the `Root` catch-all. Variant
  disambiguation also no longer relies on the removed `summary` field (a leftover
  from before `SessionState` was flattened); sessions are now matched on
  `lifecycle`.

## [0.5.0] — 2026-06-26

Implements AHP 0.5.0.

### Added

- `ChatDraftChangedAction` (`StateActionChatDraftChanged`, wire
  `chat/draftChanged`) and `ChatState.draft` (`Message?`) for syncing a chat's
  in-progress input draft; `chatReducer` sets or clears `draft` without stamping
  `modifiedAt`.
- `Message.model` and `Message.agent` optional fields recording the model /
  agent selection a message was composed with.
- `ChatActivityChangedAction` (`StateActionChatActivityChanged`, wire
  `chat/activityChanged`) for updating a chat's current activity description
  independently of the session summary.
- `ProgressParams` data class (wire `root/progress`) — a generic progress
  notification correlated by a `progressToken` (added on `CreateSessionParams`).
  Used today for the lazy first-use download of an agent's native SDK.
- `SessionModelInfo.maxOutputTokens` and `SessionModelInfo.maxPromptTokens`
  optional fields for communicating model token limits.
- `SessionSummary.meta` (`_meta` on the wire) optional provider metadata field
  for lightweight session-list presentation hints.
- `SessionActiveClientRemovedAction` (`StateActionSessionActiveClientRemoved`,
  wire `session/activeClientRemoved`) to release a single active client by
  `clientId`.

### Changed

- `SessionState` no longer embeds a `summary` sub-object; its metadata fields
  (`provider`, `title`, `status`, `activity`, `project`, `workingDirectory`,
  `annotations`) are inlined directly on `SessionState`, which no longer carries
  `model`, `agent`, `createdAt`, or `modifiedAt`. `sessionReducer` reads and
  writes these flat fields and no longer stamps a session `modifiedAt`.
- `SessionSummary` is now a root-only catalog type (introduced via a shared
  `SessionMetadata` base); its `createdAt` / `modifiedAt` are ISO-8601 strings
  (previously numeric) and it no longer carries `model` / `agent`.
- `ChatState` and `ChatSummary` no longer carry `model` / `agent`.
- `SessionState.activeClients` (`List<SessionActiveClient>`, required) replaces
  the single nullable `SessionState.activeClient`; `sessionReducer` upserts and
  removes entries keyed by `clientId`.
- `StateActionSessionActiveClientChanged` is renamed to
  `StateActionSessionActiveClientSet` (wire `session/activeClientSet`) with
  upsert-by-`clientId` semantics; it no longer unsets the active client
  (dispatch `session/activeClientRemoved` instead).
- `ConfigPropertySchema.enum` field is now `List<JsonElement>?` instead of
  `List<String>?`, allowing numeric, boolean, and null enum values.
- `ModelSelection.config` values are now `JsonElement` instead of `String`,
  allowing numeric, boolean, and null configuration values.

### Removed

- `StateActionSessionModelChanged` (`session/modelChanged`) and
  `StateActionSessionAgentChanged` (`session/agentChanged`). There is no longer
  a session-level model/agent selection — selection lives on each `Message` (and
  a chat's `draft`). The `model` / `agent` params were also removed from the
  `createSession` and `createChat` commands; pass them on the (initial) message
  instead.
- `SessionActiveClientToolsChangedAction`. An active client now updates its
  published tools by re-dispatching `StateActionSessionActiveClientSet` with its
  full, updated entry.

### Fixed

- `chatReducer` now updates the matching turn in `turns` when a
  `StateActionChatUsage` targets a completed (non-active) turn, rather than
  ignoring the action.

## [0.4.0] — 2026-06-19

Implements AHP 0.4.0.

### Added

- `MessageOrigin` data class now types `Message.origin` (previously an untyped
  `JsonElement`), and `MessageKind` gains `AGENT` and `TOOL` values for turns
  initiated by the agent or a tool rather than the user (e.g. a tool seeding the
  first message of a worker chat it spawned).
- `ConfigPropertySchema.additionalProperties` — optional field describing the
  schema for object-typed config properties beyond those in `properties`.
- `ChangesetContentChangedAction` for full-replacement changeset file
  snapshots with optional operations and error details.
- `ChangesetOperationStatus.Disabled` — new enum value for changeset
  operations that are currently unavailable and cannot be invoked.
- `ChangesetOperation.group` — optional identifier for grouping related
  changeset operations together in the UI.
- `_meta` (`meta`) field on the per-turn chat actions (`chat/turnStarted`,
  `chat/delta`, `chat/responsePart`, `chat/reasoning`, `chat/usage`,
  `chat/turnComplete`, `chat/turnCancelled`, `chat/error`) — optional
  provider-specific metadata so hosts can carry portable per-event context,
  such as attributing an event to a specific agent (e.g. a sub-agent acting
  within the turn).

### Changed

- `ToolResultSubagentContent.resource` is now specified as the spawned worker
  **chat** URI (`ahp-chat:/<cid>`), not a session URI — a tool-spawned
  sub-agent is a chat. Its doc now describes the correspondence with the worker
  chat's `ChatOrigin.Tool` record (matching `toolCallId`), which remains the
  canonical representation of the spawn relationship.
- **BREAKING:** `SessionStatus.rawValue` is now a `UInt` (was `Int`), and the
  named flag constants are `UInt` literals. `SessionStatus` is an unsigned
  32-bit bitset on the wire; a signed `Int` could not hold a forward-compat bit
  at or above `2^31` (`UInt` holds the full 32-bit range).
- **BREAKING:** `ChangesetOperationTarget`'s range target now carries a nested
  `TextRange` (`{start: {line, character}, end: {line, character}}`) instead of
  a flat `{start, end}` integer pair.

### Fixed

- `SessionStatus` decode fidelity: an unknown forward-compat bit at or above
  `2^31` (e.g. `2147483720`) now round-trips as a plain JSON integer instead of
  throwing `JsonDecodingException` and dropping the bit.
- `sessionReducer` now applies `_meta` (`meta`) updates from every
  tool-call-scoped action, not only `session/toolCallStart`.

### Added

- New annotations channel (`ahp-session:/<uuid>/annotations`): `AnnotationsState`,
  `Annotation`, `AnnotationEntry`,
  `AnnotationsSummary`; the `annotationsReducer` top-level function and
  `AnnotationsReducer` object; and the client-dispatchable `annotations/set`,
  `annotations/removed`, `annotations/entrySet`, and `annotations/entryRemoved`
  action variants — clients drive every annotation mutation by dispatching
  these directly (assigning the `Annotation.id` / `AnnotationEntry.id`
  themselves); and `SnapshotState.Annotations`.
  `SessionSummary.annotations` surfaces the per-session `AnnotationsSummary`.
- `MessageAnnotationsAttachment` (`annotations` `MessageAttachment` variant)
  referencing annotations on a session's annotations channel by `resource`
  URI, optionally narrowed to an `annotationIds` array.
- `AnnotationsUpdatedAction` (`annotations/updated`) — partially updates an
  existing annotation's `turnId` / `resource` / `range` / `resolved` without
  resending its entries. Handled by the annotations reducer (no-op on unknown
  id).

- `ahp-chat:` channel for per-chat conversation state; `SessionState.chats[]` catalog; `SessionState.defaultChat?` input-routing hint; `ChatOrigin` provenance union; `createChat` / `disposeChat` commands.
- `ChatSummary.workingDirectory` — optional per-chat working directory. Falls back to the session's `workingDirectory` when absent.
- `ChatInteractivity` enum (`Full` / `ReadOnly` / `Hidden`) and the optional `ChatSummary.interactivity` / `ChatState.interactivity` property describing how the user can interact with a chat. Absent defaults to `Full`.
- Three discrete chat-catalog actions on the session channel — `SessionChatAddedAction` (upsert by `summary.resource`), `SessionChatRemovedAction`, and `SessionChatUpdatedAction` (partial-update payload).
- `SessionDefaultChatChangedAction` (`session/defaultChatChanged`) — updates `SessionState.defaultChat` to steer new input to the designated chat; absent value clears the hint.
- `ErrorInfo.meta: Map<String, JsonElement>?` — optional provider-specific metadata bag on error payloads (serialized as `_meta`), mirroring the existing `meta` field on `UsageInfo` and other protocol types. Clients MAY inspect well-known keys here for richer, localised error UI.
- `RootState` now exposes an optional `_meta` property bag (`meta: Map<String,
  JsonElement>?`) for implementation-defined agent-host metadata, such as a
  well-known `hostBuild` key carrying the host's build version/commit/date.

### Changed

- `ChatState` is now flat — the previous embedded `summary` has been replaced with inlined `resource` / `title` / `status` / `activity` / `modifiedAt` / `model` / `agent` / `origin` / `workingDirectory` properties. `ChatSummary` remains as the standalone catalog entry on `SessionState.chats`.
- `ChatSummary.modifiedAt` and `ChatState.modifiedAt` are now ISO 8601 `String` values instead of `Long` milliseconds.

### Removed

- `SessionChatsChangedAction` (replaced by the three discrete chat-catalog actions above).

## [0.3.0] — 2026-06-05

Implements AHP 0.3.0.

### Added

- `McpServerCustomization` now exposes the full MCP lifecycle: `enabled`,
  the discriminated `McpServerState` sealed interface
  (`Starting`/`Ready`/`AuthRequired`/`Error`/`Stopped`), optional
  `channel` URI for the `mcp://` side-channel, and optional `mcpApp`
  block carrying `AhpMcpUiHostCapabilities` for MCP Apps.
- `McpServerAuthRequiredState` variant carries `ProtectedResourceMetadata`
  plus `reason` / `requiredScopes` / `description` so the existing
  `authenticate` command can drive per-server auth.
- `Customization.McpServer` top-level variant — hosts MAY surface bare
  MCP servers directly rather than only inside a plugin or directory.
- `SessionMcpServerStateChangedAction` — narrow upsert of
  `state` + `channel` on an existing MCP server customization
  by id.
- `ClientCapabilities` data class on `InitializeParams.capabilities`
  with first entry `mcpApps`.
- `changeKind` field on `Changeset` (well-known values: `'session'`,
  `'branch'`, `'uncommitted'`, `'turn'`, `'compare-turns'`).
- `status` and `error` fields on `ChangesetOperation` and the
  `changeset/operationStatusChanged` action, tracking the
  `idle → running → error` lifecycle of a changeset operation.
- `AgentCustomization._meta` provider metadata field.
- Optional `changes` field on `SessionSummary` (`ChangesSummary` with optional `additions`, `deletions`, and `files` counts) summarising a session's file-change footprint.


### Changed

- `fetchTurns` and `completions` now target an `ahp-chat:` channel; `PROTOCOL_VERSION` bumped to `0.4.0`.
- Renamed the `ChangesetSummary` type to `Changeset`. The on-the-wire shape is unchanged.
- Moved the `changesets` catalogue from `SessionSummary` to `SessionState`. The `session/changesetsChanged` action now updates `state.changesets` directly instead of `state.summary.changesets`.

### Removed

- `SessionState.turns`, `SessionState.activeTurn`, `SessionState.steeringMessage`, `SessionState.queuedMessages`, `SessionState.inputRequests` (moved to `ChatState`).
- Removed the `additions`, `deletions`, and `files` fields from `ChangesetSummary`. Aggregate counts now live on `SessionSummary.changes`; per-changeset views derive their own totals from `ChangesetState.files`.

### Changed

- `ToolCallBase.toolClientId: String?` replaced by
  `ToolCallBase.contributor: ToolCallContributor?` (sealed interface
  with `Client(clientId)` and `Mcp(customizationId)` variants).
  `SessionToolCallStartAction` carries the new `contributor` field as
  well.

## [0.2.0] — 2026-05-28

Implements AHP `0.2.0`.

First Maven Central release of the Kotlin/JVM client (`com.microsoft.agenthostprotocol:agent-host-protocol`).
Includes:

- Wire types generated from the canonical TypeScript protocol definitions in
  `types/`, including the extended `resource*` family (`resourceResolve`,
  `resourceMkdir`, `createResourceWatch`, the new `ahp-resource-watch:/`
  channel with the `resourceWatch/changed` action), `ResourceWriteParams`'s
  `mode` / `position` / `ifMatch` fields, and the new `Conflict` (`-32011`)
  error code. The whole content-bearing `resource*` family is bidirectional
  (it appears in both `CommandMap` and `ServerCommandMap`).
- `com.microsoft.agenthostprotocol.Ahp.json` — pre-configured
  `kotlinx.serialization.json.Json` instance suitable for AHP encoding /
  decoding.
- Per-channel action types and discriminated-union sealed interfaces.
- Forward-compat `Unknown` variants on every generated discriminated-union
  sealed interface (including `StateActionUnknown`, which captures the full
  raw JSON envelope), so a client built against this version round-trips and
  reducer-processes wire payloads emitted by a server speaking a newer
  protocol version without throwing.
- `UserMessage.meta` optional `Map<String, JsonElement>?` field (serialized
  as `_meta`), exposing the new spec-level provider metadata channel on user
  messages.
- Generated `PROTOCOL_VERSION` and `SUPPORTED_PROTOCOL_VERSIONS` constants in
  `com.microsoft.agenthostprotocol.generated`.
