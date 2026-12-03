# Model Responses

> A proposal to let a client ask an agent host to run one model call outside any chat, on a model from the host's catalog, and stream the result back. Docs only: nothing here changes `types/`.

## Status

Proposal. The type sketches below show the intended shape. A follow-up pull request would add them to `types/`, the generated clients, and the specification once the design is agreed.

### Terminology

- A **model response** is one model call that a client asks the host to run outside any chat, and the channel its output streams into.
- A **model message** is one entry in the conversation a client sends: a role and a list of parts.
- A **part** is one typed piece of a model message: text, inline data, reasoning, a tool call, or a tool result.
- The **requester** is whoever inside the client asked for the response, such as a client feature, an extension, or an MCP server.
- An **agent provider**, a **model source**, and a **principal** keep their meanings from the [naming dictionary](https://github.com/microsoft/agent-host-protocol/blob/main/skills/protocol-authoring/naming.md).

---

## 1. Problem

Clients make model calls that aren't part of any chat turn. An editor, for example, makes these calls:

- **Utility requests.** It titles a thinking section, summarizes a goal, checks a tool call's risk, explains an edit, cleans up dictation, or suggests an issue title. Each is one user message plus an optional system message, text only, sent in bursts with a budget of a few seconds.
- **MCP sampling.** MCP servers that the client itself runs send `sampling/createMessage`: multi-turn, sometimes with images and tools.
- **A language model API for extensions.** VS Code's `vscode.lm` lets extensions call models. Backed by the host, it needs a named model, streaming, tool calls returned to the caller, multi-turn history, images, cancellation, and the identity of the extension asking.

The agent host already lists the models the user can use in `AgentInfo.models`, the sources they come from in `RootState.modelSources`, and each model's options in `configSchema`. It also holds the credentials, from `authenticate` or its own configuration. For some clients, the host is the only place those models can be reached:

- an editor window whose host runs on a remote machine;
- a browser client;
- a model source the host registered from its own configuration.

AHP has no construct for a model call outside a chat:

- **`createChat` and a turn** runs the agent, with its own system prompt, tools, and customizations. It persists a chat that every client sees, returns presentation parts rather than model output, and runs tools itself rather than returning tool calls to the caller.
- **`sampling/createMessage` on an [`mcp://` channel](/specification/mcp-channel)** is scoped to one MCP server customization in one session and exists for MCP App views. It takes MCP's model-preference hints rather than a named model and doesn't stream.
- **An `x-` method** works between one client and one host, and every pair invents its own.

---

## 2. Does this belong in AHP?

AHP calls itself a client-facing presentation model, and its [doctrine](/guide/doctrine#anti-goals) excludes "a required model provider, model router, or credential flow". A model call is model access rather than presentation, so the added scope needs a case.

**What AHP already carries.** The catalog, model sources, model options, and model credentials are all AHP state or AHP commands today. They serve turns only.

**What this adds.** One way to use a model the catalog already lists, with credentials the host already holds, for work around the agent experience. The host adds nothing of its own to the call and runs no tools, so there's no agent loop. How the host reaches the endpoint, the provider's wire format, retries, and billing stay with the host, as they do for turns. It's optional per agent: a host without model access doesn't advertise it.

**What it costs.** AHP gains a small, provider-neutral message format: three roles and five part kinds. That's the real growth in scope, because model APIs keep adding features. This proposal keeps it small:

- Parts use AHP's existing field names and types where they fit.
- Provider state that must survive a round trip, such as a reasoning signature, rides in `_meta`.
- Per-request options use the model's existing `configSchema`, so there are no sampling fields.
- Part kinds are `@nonexhaustive`, so features can be added one at a time.

**The cheaper path.** If only one client and one host ever need this, an `x-` method between them costs less, and the doctrine suggests starting with an escape hatch. The case for standardizing now is that an editor's language model API, backed by the host, needs one contract that works on every host the editor connects to, including hosts its vendor didn't build. [§9](#_9-open-questions) keeps this as the first open question.

---

## 3. Existing patterns this builds on

- **The [search channel](/specification/search-channel).** The client picks a URI and sends `createSearch`, then subscribes. Results stream into channel state through host actions, a `lifecycle` union reports progress, unsubscribing cancels, and a host MAY keep the channel across a reconnect.
- **The [TCP channel](/specification/tcp-channel).** It's private to the client and the connection that created it, and a client closes one it hasn't subscribed to by sending `unsubscribe`.
- **Chat streaming.** `chat/responsePart` appends a part and `chat/delta` appends text to it. Model responses use the same pair.
- **Model selection.** `ModelSelection` names a model by `id`, unique and stable within its agent, with `config` values for the model's `configSchema`. The host never runs work on a model other than the one selected, and work on an unavailable model source fails with `ModelSourceUnavailable`.
- **Tool and content types.** `ToolDefinition` describes a tool, `ToolResultContent` carries tool results, embedded resources carry inline binary data as `data` plus `contentType`, and `UsageInfo` and `ErrorInfo` report usage and failures.
- **Preserving `_meta`.** A client that sends an accepted completion back MUST preserve the attachment's `_meta` as the host returned it. Parts that a client sends back follow the same rule.
- **Principals.** The [model source registry](/guide/model-sources) lets a host restrict sources by principal, and tells relays that carry each client's own sign-in not to let one client use another's source.
- **MCP App sampling.** Hosts already run one-off model calls for clients, on behalf of MCP App views, through the `mcp://` channel.

---

## 4. Proposed surface

Everything here is additive and optional. It adds one agent capability, one command, one channel with its state, and three host-only actions. There are no new error codes, notifications, or client-dispatchable actions.

### 4.1 Capability

```ts
// types/channels-root/state.ts

export interface AgentCapabilities {
  // …existing…
  /**
   * The agent runs model responses: single model calls outside any chat,
   * on models in its `models`.
   *
   * @stability 1.0
   */
  modelResponses?: ModelResponsesCapability;
}

/** @stability 1.0 */
export interface ModelResponsesCapability {
  /**
   * The agent passes `tools` to the model and returns the model's tool calls.
   * Without it, clients MUST NOT send `tools`, `toolCall` parts, or
   * `toolResult` parts.
   */
  tools?: ModelResponseToolsCapability;
}

/** @stability 1.0 */
export interface ModelResponseToolsCapability {}
```

Tools have their own capability because a host that dropped them would change what the caller gets back: a caller that asked for a tool call would get text instead. It's per agent, like the rest of `AgentCapabilities`: the models an agent lists serve its turns, which call tools, so an agent that passes tools through can do so for each of them. Images don't need one: a host that advertises `modelResponses` accepts image data for models whose `supportsVision` is `true`. Streaming doesn't either, because a host that can't stream adds whole parts.

### 4.2 Messages and parts

```ts
// types/channels-model-response/state.ts

/** @nonexhaustive */
export const enum ModelMessageRole {
  System = 'system',
  User = 'user',
  Assistant = 'assistant',
}

/** One message in the conversation a client sends. */
export interface ModelMessage {
  role: ModelMessageRole;
  parts: ModelPart[];
}

/** @nonexhaustive */
export const enum ModelPartKind {
  Text = 'text',
  Data = 'data',
  Reasoning = 'reasoning',
  ToolCall = 'toolCall',
  ToolResult = 'toolResult',
}

/** @preserveUnknownMembers */
export interface ModelTextPart {
  kind: ModelPartKind.Text;
  text: string;
  _meta?: Record<string, unknown>;
}

/**
 * Inline binary content, such as an image.
 * @preserveUnknownMembers
 */
export interface ModelDataPart {
  kind: ModelPartKind.Data;
  /** Base64-encoded data. */
  data: string;
  /** Content type, for example `image/png`. */
  contentType: string;
  _meta?: Record<string, unknown>;
}

/**
 * The model's reasoning. `text` may be empty when the provider doesn't show it.
 * @preserveUnknownMembers
 */
export interface ModelReasoningPart {
  kind: ModelPartKind.Reasoning;
  text: string;
  _meta?: Record<string, unknown>;
}

/**
 * A tool call the model made. The caller runs the tool.
 * @preserveUnknownMembers
 */
export interface ModelToolCallPart {
  kind: ModelPartKind.ToolCall;
  toolCallId: string;
  toolName: string;
  /** The tool's arguments as JSON text, as the model produced them. */
  toolInput: string;
  _meta?: Record<string, unknown>;
}

/**
 * The result of a tool call, sent back by the caller.
 * @preserveUnknownMembers
 */
export interface ModelToolResultPart {
  kind: ModelPartKind.ToolResult;
  /** The `toolCallId` of the call this answers. */
  toolCallId: string;
  content: ToolResultContent[];
  /** The tool failed. */
  isError?: boolean;
  _meta?: Record<string, unknown>;
}

export type ModelPart =
  | ModelTextPart
  | ModelDataPart
  | ModelReasoningPart
  | ModelToolCallPart
  | ModelToolResultPart;
```

Which parts each role holds:

| Role | Parts |
| --- | --- |
| `system` | `text` only. System messages come before every other message. A host whose model takes one system prompt joins them in order. |
| `user` | `text`, `data`, and `toolResult` |
| `assistant` | `text`, `reasoning`, and `toolCall` |

Rules:

- **Tool calls are answered.** `toolCallId`s are unique within a call. Every `toolCall` in an assistant message is answered by exactly one `toolResult` with the same `toolCallId`, in the message that immediately follows, which is a user message. That message lists its `toolResult` parts before any other parts. A `toolResult` answers only a call from the assistant message just before it.
- **Tool results.** A host accepts `text` and `embeddedResource` entries in `ToolResultContent`, and MAY reject other kinds with `InvalidParams`.
- **Data.** A host accepts image content types for models whose `supportsVision` is `true`, and MAY reject other content types with `InvalidParams`.
- **Round trips.** A host MAY put provider state that a later request needs in a part's `_meta`, for example a reasoning or tool call signature. A client that sends a response's parts back as an assistant message MUST send them unchanged, including `_meta`, members it doesn't recognize, and parts of kinds it doesn't recognize. The part types carry `@preserveUnknownMembers` so generated clients keep newer members. A host MUST accept history it didn't produce, such as parts from another model or parts without `_meta`, as far as its model allows, and ignores `_meta` it doesn't recognize. It MUST NOT depend on `toolInput` keeping its exact bytes, because a client may parse and serialize it again.

### 4.3 Creating a model response

```ts
// types/channels-model-response/commands.ts

/**
 * Runs one model call outside any chat. The client chooses the channel URI and
 * subscribes to it to receive the response. Unsubscribing cancels it.
 *
 * The client MUST NOT send this command unless the agent named by `provider`
 * advertises `modelResponses`.
 *
 * @method createModelResponse
 * @direction Client → Server
 * @messageType Request
 * @stability 1.0
 */
export interface CreateModelResponseParams extends BaseParams {
  /** The client-chosen URI for the new channel, for example `ahp-model-response:/<uuid>`. */
  channel: URI;
  /** The agent provider whose model runs the call. */
  provider: string;
  /** A model from the agent's `models`, and values for its `configSchema`. */
  model: ModelSelection;
  /** The conversation, oldest first. */
  messages: ModelMessage[];
  /** Tools the model may call. Requires `modelResponses.tools`. */
  tools?: ToolDefinition[];
  /** Whether the model may, must, or must not call a tool. Defaults to `auto`. */
  toolMode?: ModelToolMode;
  /**
   * The most tokens the model may generate. The host MAY apply a lower limit.
   * @integer
   * @minimum 1
   */
  maxOutputTokens?: number;
  /** Who in the client asked. Informational. */
  requester?: ModelRequester;
  /** The session the call is for, if any. Informational. */
  session?: URI;
}

/** An empty object on success. */
export interface CreateModelResponseResult {}

/** @nonexhaustive */
export const enum ModelToolMode {
  Auto = 'auto',
  Required = 'required',
  /** The model doesn't call tools, even though `tools` describes them. */
  None = 'none',
}

/** @nonexhaustive */
export const enum ModelRequesterKind {
  /** A feature of the client itself. */
  Client = 'client',
  /** An extension or plugin running in the client. */
  Extension = 'extension',
  /** An MCP server the client runs, asking for sampling. */
  McpServer = 'mcpServer',
}

export interface ModelRequester {
  kind: ModelRequesterKind;
  /**
   * A stable identifier: the feature's name for `client`, the extension's
   * ID for `extension`, or the server's name for `mcpServer`.
   */
  id: string;
  /** Human-readable name. */
  displayName?: string;
}
```

The command validates the call and returns. The model call then runs and streams into the channel. On failure, the command returns one of these errors:

| Error | Cause |
| --- | --- |
| `InvalidParams` (`-32602`) | The params break a rule in [§4.2](#_4-2-messages-and-parts) or [§4.5](#_4-5-host-rules), the model isn't in the agent's `models`, `config` doesn't match the model's `configSchema`, the agent doesn't advertise a capability the params need, or `toolMode` is `required` and the host can't make the model call a tool. |
| `ProviderNotFound` (`-32002`) | No agent has `provider`. |
| `AuthRequired` (`-32007`) | The host has no credential for one of the agent's protected resources. `data` lists them, as for any command. |
| `ModelSourceUnavailable` (`-32013`) | The model's registered source can't serve it now. |
| `PermissionDenied` (`-32009`) | Host policy refuses this client, requester, or principal, or the model's `policyState` is `disabled`. |
| `AlreadyExists` (`-32010`) | The channel URI is already in use. The host MUST NOT replace the existing response. |

### 4.4 The model response channel

`ahp-model-response:/<id>` carries one model response. It is private to the client that created it.

```ts
// types/channels-model-response/state.ts

export interface ModelResponseState {
  /** The assistant's output so far, in order. */
  parts: ModelPart[];
  lifecycle: ModelResponseLifecycleState;
}

/** @nonexhaustive */
export const enum ModelResponseLifecycleStatus {
  Running = 'running',
  Completed = 'completed',
  Failed = 'failed',
}

export interface ModelResponseRunningLifecycleState {
  status: ModelResponseLifecycleStatus.Running;
}

export interface ModelResponseCompletedLifecycleState {
  status: ModelResponseLifecycleStatus.Completed;
  /** Why the model stopped. */
  reason: ModelStopReason;
  /** Token usage, when the host knows it. */
  usage?: UsageInfo;
}

/** Parts produced before the failure remain. */
export interface ModelResponseFailedLifecycleState {
  status: ModelResponseLifecycleStatus.Failed;
  error: ErrorInfo;
}

export type ModelResponseLifecycleState =
  | ModelResponseRunningLifecycleState
  | ModelResponseCompletedLifecycleState
  | ModelResponseFailedLifecycleState;

/** @nonexhaustive */
export const enum ModelStopReason {
  /** The model finished its answer. */
  EndTurn = 'endTurn',
  /** The model reached `maxOutputTokens` or its own limit. */
  MaxOutputTokens = 'maxOutputTokens',
  /** The model stopped to call tools. */
  ToolCalls = 'toolCalls',
  /** The provider stopped the output with a content filter. */
  ContentFiltered = 'contentFiltered',
}
```

The host dispatches every action on the channel. Clients dispatch none.

| Action | Effect |
| --- | --- |
| `modelResponse/part` | Appends `part`. With `replace: true`, replaces the last part instead. With no parts yet, it appends. |
| `modelResponse/delta` | Appends `text` to the last part's `text` when that part is a `text` or `reasoning` part. Otherwise it does nothing. The host first adds the part with `modelResponse/part`. |
| `modelResponse/lifecycleChanged` | Replaces `lifecycle`. |

Content that has streamed doesn't change, so a client can pass it on as it arrives. A host uses `replace` only to update the last part's `_meta`, for example to add a signature once a reasoning part ends: the replacement keeps the part's kind, `text`, `toolCallId`, `toolName`, and `toolInput`. A host adds a tool call whole, once its arguments are complete.

A new response starts with no parts and a `running` lifecycle. `completed` and `failed` are final: after either, the host dispatches nothing more on the channel. A host that can't stream adds each part whole, then completes.

### 4.5 Host rules

- **No additions.** The host sends the model the client's messages, tools, and options. It adds no system prompt, tools, customizations, files, or memory of its own, and it doesn't run tools: tool calls go back to the client, which sends their results in a later call. It MAY translate the call into the provider's format, and apply changes the provider or its own policy requires, such as joining system messages or a content filter.
- **The named model only.** The host runs the model `model.id` names, with `model.config`, and never another. If the model's source becomes unavailable, the call fails with `ModelSourceUnavailable`. When a client removes the source or revokes its credential, the host fails running responses that use it, as it does turns.
- **`toolMode` as asked.** A host that can't make the model call a tool rejects `toolMode: required` with `InvalidParams`. It never treats `required` as `auto`, because the caller would get text instead of a tool call, the same failure that gives `tools` its own capability.
- **Nothing kept.** A model response creates no session or chat, changes no other channel's state, and doesn't appear in `listSessions`, root state, or any other list. Each call carries its whole conversation. Once the host releases the channel, it keeps none of the call's messages, parts, or `_meta`. It MAY keep records without that content, such as the model, `requester`, `session`, usage, and timing, for attribution. Logs and telemetry treat the content as the host treats chat content. What the model's provider keeps is outside AHP.
- **Same credentials as a turn.** The host uses the credentials it would use for a turn by the same client on the same model. When it restricts model sources by principal, it applies the same restriction. A relay that carries each client's own sign-in uses the requesting client's.
- **Who may call.** Any client that may start a turn on the model may create a model response on it, unless host policy says otherwise. A host MAY refuse model responses to some clients, such as relayed clients or clients it limits to particular sessions, with `PermissionDenied`.
- **Private channel.** A model response belongs to the connection that created it. Only that connection can subscribe to it, and only that connection's `unsubscribe` cancels it. A host MUST reject a `subscribe` from any other connection, including in `initialSubscriptions` and `reconnect`. Knowing the URI or the `clientId` gives no access, because `clientId` isn't verified. The one exception is resuming after a reconnect ([§6](#_6-lifecycle)).
- **Creation is ordered.** The host MUST handle a `subscribe` or `unsubscribe` for the channel that arrives after `createModelResponse` on the same connection as if the response already exists, even while it's still validating the call. A `subscribe` waits until the creation succeeds, and fails if it fails. An `unsubscribe` cancels the response, and the host doesn't start the model call.
- **The requester is informational.** The client asserts `requester`, and the host can't verify it, like `clientInfo`. A host MAY use it to attribute usage, in logs and telemetry, and for policy such as rate limits, and MAY refuse a requester with `PermissionDenied`. Consent stays with the client: it asks the user before an extension or MCP server uses a model, as it would for any model access.
- **`session` is informational.** It names the session the call is for, so a host can attribute usage. It doesn't change the session.
- **Limits.** A host SHOULD limit the number of running model responses for each client, how long one runs, and how long it waits for a subscription.
- **Execution is the host's choice.** A host MAY call the provider directly, or run the call inside its agent runtime, for example in a short-lived harness session, as long as the rules above hold. Billing is the host's concern.

After `createModelResponse` succeeds, failures are reported in state: the lifecycle becomes `failed`, with an `ErrorInfo` whose `errorCode` is set when an AHP code applies, such as `ModelSourceUnavailable`, or `AuthRequired` for a credential that expired mid-call.

### 4.6 Change table

What a follow-up implementation would touch:

| Symbol | File | Kind |
| --- | --- | --- |
| `AgentCapabilities.modelResponses`, `ModelResponsesCapability`, `ModelResponseToolsCapability` | `channels-root/state.ts` | added (capability) |
| `ModelMessage`, `ModelMessageRole`, `ModelPart`, `ModelPartKind`, five part types | `channels-model-response/state.ts` | added; the part types carry `@preserveUnknownMembers` because clients send them back |
| `ModelResponseState`, `ModelResponseLifecycleStatus`, three lifecycle states, `ModelStopReason` | `channels-model-response/state.ts` | added (lifecycle union) |
| `createModelResponse`, `CreateModelResponseParams`, `CreateModelResponseResult`, `ModelToolMode`, `ModelRequester`, `ModelRequesterKind` | `channels-model-response/commands.ts`, `common/messages.ts`, `version/message-checks.ts` | added |
| `modelResponse/part`, `modelResponse/delta`, `modelResponse/lifecycleChanged` | `channels-model-response/actions.ts`, `common/actions.ts`, `version/registry.ts` | added (host-only, introduced in the development version) |
| Model response reducer | `channels-model-response/reducer.ts`, `reducers.ts` | append, replace, delta, and lifecycle, with fixtures for every branch |
| `Snapshot.state` | `common/state.ts` | widened with `ModelResponseState` |
| Client reducers and state mirrors | `clients/{typescript,go,rust,kotlin,swift,dotnet}/` | apply the three actions, so they pass the shared fixtures, and route the new channel |
| Generator registration | `scripts/generate-{csharp,go,kotlin,rust,swift}.ts` | new enums, structs, and union variants |
| Model response channel spec, channel tables, versioning table | `docs/specification/` | added, updated |

---

## 5. Flow

```mermaid
sequenceDiagram
    participant C as Client
    participant H as Agent host
    participant M as Model endpoint

    C->>H: subscribe ahp-root:// (agent advertises modelResponses)
    C->>H: createModelResponse { channel: "ahp-model-response:/r1", provider, model, messages }
    C->>H: subscribe ahp-model-response:/r1 (sent without waiting)
    H-->>C: {}
    H->>M: model call (host credentials)
    H-->>C: snapshot { parts: [], lifecycle: running }
    M-->>H: streamed output
    H-->>C: modelResponse/part (text)
    H-->>C: modelResponse/delta (more text)
    H-->>C: modelResponse/lifecycleChanged (completed, endTurn, usage)
    C->>H: unsubscribe ahp-model-response:/r1
    Note over H: response released
```

1. The client checks that the agent advertises `modelResponses`, and picks a model from its `models`.
2. It sends `createModelResponse` with a new URI, and then `subscribe` for that URI without waiting for the result. The host handles the subscription after the creation ([§4.5](#_4-5-host-rules)), so a short call costs about one round trip plus the model's time.
3. The host validates the call and returns `{}`. The subscription's snapshot holds the parts produced so far.
4. The host streams parts and deltas, then completes or fails the lifecycle.
5. The client reads the parts and unsubscribes, and the host releases the channel.

**Cancelling.** The client sends `unsubscribe` for the channel at any time, before or after subscribing. The host stops the model call and releases the channel. A client with a deadline, such as a utility request's few seconds, unsubscribes when it passes.

**Tool loops.** When a response completes with `toolCalls`, the client runs the tools, and creates a new model response with the earlier messages, the assistant's parts, and a user message with a `toolResult` for each call.

---

## 6. Lifecycle

- **Release.** The host releases a model response when its client unsubscribes, or when the client doesn't subscribe within a time the host chooses, which also stops the call. A completed or failed response keeps its state until the client unsubscribes.
- **Connection loss.** The host releases a model response when the connection that created it closes, and stops its model call. A host that verifies principals MAY instead keep it, running or finished, for a time it chooses, and let a connection with the same `clientId` and the same principal resume it with `reconnect` or `subscribe`. Otherwise `reconnect` lists the channel in `missing`, and `subscribe` fails. The client can then send the same call again with a new URI.
- **Host restart.** Model responses are never persisted, so a restart releases them.

---

## 7. Consumers

How each consumer maps onto a model response. None of this is normative.

**Utility requests.** A system message and a user message, with text parts. The client names a model it considers suitable from the agent's `models`, sets a small `maxOutputTokens`, sets `requester` to `{ kind: "client", id: "<feature>" }`, and sets `session` when the request is about one. It waits for the lifecycle to complete and unsubscribes at its deadline.

**MCP sampling.** The client is the MCP client for its own MCP servers, so it answers their `sampling/createMessage` with a model response:

| MCP `CreateMessageRequest` | Model response |
| --- | --- |
| `modelPreferences` | The client picks `model` from the catalog, as MCP leaves model selection to the client. |
| `systemPrompt` | A `system` message |
| `messages[].content` `text`, `image` | `text` and `data` parts |
| `audio` | Not supported |
| `tool_use`, `tool_result` | `toolCall` parts (with `input` as JSON text), and `toolResult` parts |
| `tools`, `toolChoice` | `tools`, `toolMode` (requires `modelResponses.tools`). A host that can't make the model call a tool rejects `required` with `InvalidParams`. |
| `maxTokens` | `maxOutputTokens` |
| `temperature` | Dropped, or set through `model.config` when the model's `configSchema` offers it |
| `stopSequences` | Dropped. `ModelSelection.config` holds only JSON primitives, so a list can't be passed. |
| `includeContext` | Not supported, as `none` |

The completed lifecycle's `reason` maps to MCP's `stopReason` (`endTurn`, `maxTokens`, `toolUse`), and the response's parts map back to MCP content blocks. `requester` is `{ kind: "mcpServer", id: "<server name>" }`. MCP's human-in-the-loop review stays in the client.

**A host-backed language model API.** For VS Code's `vscode.lm`:

| `vscode.lm` | Model response |
| --- | --- |
| Models | Each agent's `models`, when it advertises `modelResponses`. `imageInput` follows `supportsVision`, and `toolCalling` follows `modelResponses.tools`. |
| `User`, `Assistant`, and `System` (proposed) messages | `user`, `assistant`, and `system` messages |
| `LanguageModelTextPart`, `LanguageModelDataPart` | `text`, `data` parts |
| `LanguageModelToolCallPart`, `LanguageModelToolResultPart` | `toolCall`, `toolResult` parts. `LanguageModelToolCallPart` has no metadata, so the editor keeps each tool call's `_meta` itself, keyed by `toolCallId`, and adds it back when the call returns in history. |
| `LanguageModelThinkingPart` (proposed) | `reasoning` part, with its metadata in `_meta` |
| `options.tools`, `toolMode` | `tools`, `toolMode`. A host that can't make the model call a tool rejects `Required` with `InvalidParams`. |
| `modelOptions` | `model.config`, for keys in the model's `configSchema` with primitive values |
| The requesting extension | `requester: { kind: "extension", id: "<extension ID>" }` |
| Streamed response parts | `modelResponse/part` and `modelResponse/delta` |
| The cancellation token | `unsubscribe` |

The editor asks for the user's consent before an extension uses a model, as it does today. `provideTokenCount` has no AHP counterpart; see [§9](#_9-open-questions).

---

## 8. Out of scope

- How a host runs the call, the provider's wire format, endpoint routing, retries, and model fallback.
- Choosing a model for the client. The client always names one.
- Sampling options as protocol fields, such as `temperature` or stop sequences. A model offers the options it supports through its `configSchema`, limited to the JSON primitives `ModelSelection.config` holds.
- Embeddings, image or audio output, and structured output against a schema.
- Token counting.
- Prompt caching controls.
- Usage limits, quotas, and billing.

---

## 9. Open questions

- **AHP, or an `x-` method first?** [§2](#_2-does-this-belong-in-ahp) argues for standardizing now. If reviewers expect only one client and one host to use this for a while, an `x-` method between them could come first, and graduate when a second pair needs it.
- **Token counting.** `vscode.lm` asks providers to count tokens. A client can estimate, but only the host knows the model's tokenizer. Should a host offer a token count, for example in a command, or is an estimate enough?
- **Provider state.** This proposal carries reasoning signatures and similar state in `_meta`, with a rule that clients send it back unchanged. Would a named, opaque field be clearer?
- **Tool support per model.** `modelResponses.tools` applies to every model an agent lists, because those models serve turns that call tools. If a catalog lists models that can't call tools, should `SessionModelInfo` say so, as `supportsVision` does for images?
- **Streaming tool calls.** The host adds tool calls whole. Is streaming a tool call's arguments, as `chat/toolCallDelta` does, worth the extra action?
- **Rate limits and quota.** A burst of utility requests can hit a host's limits. Should AHP name well-known `ErrorInfo.errorType` values, such as `rateLimited` and `quotaExceeded`, so clients can back off, and should `createModelResponse` have a way to refuse a call that's over a limit?
- **Images without a flag.** A host that advertises `modelResponses` must accept images for vision models. Is that enough, or should images have a capability like tools, for hosts that can't send images outside a turn?
- **`session`.** Is the session hint worth its field, or should attribution beyond `requester` go in `_meta`?

---

## 10. Compatibility

- **Additive.** `AgentCapabilities.modelResponses` is an optional field, and `createModelResponse` is a new command.
- **Capability-gated.** Clients send `createModelResponse` only for agents that advertise `modelResponses`, and use tools only with `modelResponses.tools`.
- **New channel.** `ahp-model-response:` is a new scheme with a new state. Clients MUST NOT fail on a snapshot state they don't recognize, and only clients that create model responses subscribe to one.
- **New actions.** The three actions are host-only and introduced in the development protocol version, like any new action. No extra version bump is needed.
- **Stability.** The channel, the command, and the capability start at stability 1.0, Early development.

---

## 11. Alternatives considered

- **MCP sampling as the request.** An earlier draft wrapped MCP's `CreateMessageRequest` in a root request. MCP's shape is built for a server asking its client for a sample: it takes model-preference hints rather than a named model, doesn't stream, adds tool use as an extension, and has no reasoning or provider options and no notion of who's asking. A host-backed language model API needs all of those. MCP sampling becomes one consumer that the client maps onto a model response ([§7](#_7-consumers)).
- **One request with streaming notifications.** `createModelResponse` could return the final response, stream partial output in notifications keyed by a client-chosen ID, as `root/progress` does, and cancel with a new notification. That needs no new state or reducer, but it adds a cancellation mechanism and puts streamed output outside state. The channel reuses subscription and cancellation by `unsubscribe` from the search and TCP channels, and lets a host that verifies principals resume a response after a reconnect, at the cost of a reducer in each client.
- **Chat types for the conversation.** History could be chat turns: a `Message` per user message and `ResponsePart`s per answer. Those types carry presentation fields a model call doesn't have, such as an attachment's `label` and a tool call's `displayName`, `invocationMessage`, and confirmation lifecycle. Model messages use their own small parts, with the field names those types use: `toolCallId`, `toolName`, `toolInput`, `data`, and `contentType`. Tool results reuse `ToolResultContent` as is.
- **A chat with a flag.** A chat created for utility work would still run the agent, persist, and run tools itself.
- **A model endpoint on the host.** The host could serve a provider-format HTTP endpoint that clients reach through an `ahp-tcp:` channel. AHP would stay thinner, but every client would need an HTTP stack over a forwarded connection and a provider format, discovery and authorization would live outside AHP, and there'd be no place for the requester.
- **Letting the host choose the model.** A request without `model` could let the host pick one suited to small calls, or the catalog could mark such models. Either would spare clients a choice, but it adds model routing to AHP. The client always names the model.

---

## 12. Doctrine design tests

Applying the [doctrine's design tests](/guide/doctrine#design-tests):

- **Can a minimal client ignore this and still render a coherent session?** Yes. Nothing about sessions or chats changes.
- **Is the durable, user-visible result represented in state?** The streamed output is in the channel's state, so a client reads it from a snapshot. A model response has no durable result: it's private to one connection and released when that client is done.
- **Does the host remain the authority?** Yes. The host validates the call, runs it, and dispatches every action.
- **Does this expose an agent implementation detail?** No. The host's prompts, tools, and runtime stay hidden, and the host adds none of them to the call. The parts describe the model's input and output in provider-neutral terms.
- **Does it fit an existing channel?** It needs a new channel, like search, because each response is its own stream of state for one client.
- **Can clients discover support through capabilities or optional state?** Yes, through the agent's `modelResponses` capability and its `tools` option.
- **Is provider-specific metadata an enhancement rather than a requirement?** Yes. `_meta` carries provider state that a client returns without reading it, and a host accepts history without it.

It also respects the anti-goal of "a required model provider, model router, or credential flow": the capability is optional, the client names the model, and credentials use the flows AHP already has.
