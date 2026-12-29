# Model Responses

> A proposal to let a client ask an agent host to run one model call outside any chat, on a model from the host's catalog, and stream the result back. It starts as a non-standard `x-` extension; this document records the design, the rules, and the case for adopting it into core.

## Status

Implemented by [#751](https://github.com/microsoft/agent-host-protocol/pull/751) as the non-standard [`ext-model-responses`](https://github.com/microsoft/agent-host-protocol/tree/main/types/extensions/ext-model-responses) extension, not as part of the core protocol. The extension has no JSON Schema, stability index, reference docs, or generated client code, and peers use it by prior agreement. Its types, reducer, and README live in `types/extensions/ext-model-responses/`.

The rules in [§4](#_4-proposed-surface) through [§6](#_6-lifecycle) apply to the extension, with these differences:

- **Names.** The channel scheme is `x-model-response:`, the command is `x-createModelResponse`, and the actions are `x-modelResponse/part`, `x-modelResponse/delta`, `x-modelResponse/reasoning`, and `x-modelResponse/lifecycleChanged`.
- **Discovery.** Hosts advertise support in `_meta` instead of new fields: `SessionModelInfo._meta['x-modelResponses']` instead of `modelResponses`, `SessionModelInfo._meta['x-isHidden']` instead of `isHidden`, and `AgentInfo._meta['x-utilityModel']` instead of `utilityModel`.
- **Errors.** The well-known `errorType` values in [§4.7](#_4-7-failures) are the extension's `ModelResponseErrorType`, rather than values documented on every core `ErrorInfo`.
- **Versions.** `x-` names aren't in the core version registry. A host that doesn't implement the extension rejects `x-createModelResponse` with `MethodNotFound`. A host doesn't filter the `x-modelResponse/*` actions by negotiated protocol version, so the version rule in [§4.6](#_4-6-host-rules) applies only once model responses are in core.

The type sketches below show the shape model responses would take in core. Adopting them into core is a later decision ([§9](#_9-open-questions)).

### Terminology

- A **model response** is one model call that a client asks the host to run outside any chat, and the channel its output streams into.
- A **model message** is one entry in the conversation a client sends: a role and a list of parts.
- A **part** is one typed piece of a model message: text, inline data, reasoning, a tool call, or a tool result.
- A **continuation** is opaque provider state that a host returns with a response, and that a client sends back to continue the conversation.
- The **requester** is whoever inside the client asked for the response, such as a client feature, an extension, or an MCP server.
- An **agent provider**, a **model source**, and a **principal** keep their meanings from the [naming dictionary](https://github.com/microsoft/agent-host-protocol/blob/main/skills/protocol-authoring/naming.md).

---

## 1. Problem

Clients make model calls that aren't part of any chat turn. An editor, for example, makes these calls:

- **Utility requests.** It titles a thinking section, summarizes a goal, checks a tool call's risk, explains an edit, cleans up dictation, or suggests an issue title. Each is one user message plus an optional system message, text only, sent in bursts with a budget of a few seconds.
- **MCP sampling.** MCP servers that the client itself runs send `sampling/createMessage`: multi-turn, sometimes with images and tools. MCP deprecated sampling in its `2026-07-28` release, but it stays in MCP for at least a year and existing servers still send it, so a client keeps answering it.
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

**Where the agent loop is.** In a turn, AHP sits above the agent loop. The client dispatches `chat/turnStarted`, and the host hands the message to the agent's harness, which runs the loop: it calls the model, runs tools, and manages context. The host maps what the harness reports to chat actions. A client takes part in the loop only through those actions, for example by running a tool it contributed in `SessionActiveClient.tools` when the host asks with a `toolClientExecution` request. AHP never sees an individual model call. A model response sits on the other side of that line: one model call, and no loop at the host. The caller runs its own loop, as an extension using `vscode.lm` or an MCP server asking for sampling already does.

**What AHP already carries.** The catalog, model sources, model options, and model credentials are all AHP state or AHP commands today. They serve turns only.

**What this adds.** One way to use a model the catalog already lists, with credentials the host already holds, for work around the agent experience. The host adds nothing of its own to the call and runs no tools. How the host reaches the endpoint, the provider's wire format, retries, and billing stay with the host, as they do for turns. It's optional per model.

**What's reused, and what's new.**

- **Reused.** The channel lifecycle comes from the search and TCP channels: a client-chosen URI, subscription, cancellation by `unsubscribe`, and a `lifecycle` union. Assistant output is chat's `MarkdownResponsePart` and `ReasoningResponsePart`, streamed with actions shaped like `chat/responsePart`, `chat/delta`, and `chat/reasoning`. The model comes from the catalog, with `ModelSelection`, its `configSchema`, model sources, and their credentials. Tools use `ToolDefinition`, tool results reuse two `ToolResultContent` variants, and usage and failures use `UsageInfo`, `ErrorInfo`, and existing error codes.
- **New.** A small, provider-neutral message format: three roles, three input part kinds, a tool call request, and a continuation token. That's the real growth in scope, because model APIs keep adding features, and until now AHP has kept model calls below the host. This proposal keeps it as small as the three consumers need:
  - Per-request options use the model's existing `configSchema`, so there are no sampling fields.
  - Provider state is one opaque string, so AHP doesn't model each provider's reasoning or signatures.
  - Part kinds are `@nonexhaustive`, so features can be added one at a time.

**What MCP's sampling teaches.** MCP deprecated sampling in its `2026-07-28` release ([SEP-2577](https://modelcontextprotocol.io/seps/2577-deprecate-roots-sampling-and-logging)): new MCP implementations shouldn't adopt it, and existing ones should call model providers directly. Its reasons apply here as warnings, and this design answers each:

- **Gaps to model APIs.** Sampling takes model-preference hints instead of a model, has no system role, doesn't stream, and added tool use late. A model response names its model and has a system role, streaming, tools, reasoning, and a continuation from the start.
- **Implementation burden.** Correct sampling needs human approval, model selection, and a tool loop in the client, which held back adoption. Here the host selects no model and runs no tool loop, and consent stays with the client, which already asks before code in it uses a model.
- **Security.** Sampling lets a remote server spend the user's model and steer its prompt, which invites prompt injection and data exfiltration. A model response comes from the client itself, the host authorizes it separately from turns, and `requester` lets the host attribute and limit the code in the client that asks.
- **Adoption.** MCP's maintainers suggested that an improved version return as an experimental extension first. Model responses start that way, as an `x-` extension ([Status](#status)).

MCP's advice to call model providers directly is what a model response gives a client whose only route to the user's models is its host.

**The cheaper path.** If only one client and one host ever need this, an `x-` method between them costs less, and the doctrine suggests starting with an escape hatch. Model responses start that way, as the `ext-model-responses` extension ([Status](#status)). The case for adopting them into core is that an editor's language model API, backed by the host, needs one contract that works on every host the editor connects to, including hosts its vendor didn't build.

---

## 3. Existing patterns this builds on

- **The [search channel](/specification/search-channel).** The client picks a URI and sends `createSearch`, then subscribes. Results stream into channel state through host actions, a `lifecycle` union reports progress, and unsubscribing cancels.
- **The [TCP channel](/specification/tcp-channel).** It's private to the client and the connection that created it, a client closes one it hasn't subscribed to by sending `unsubscribe`, and it doesn't survive the loss of the connection.
- **Chat response parts.** A chat turn's output is `MarkdownResponsePart`s and `ReasoningResponsePart`s, added with `chat/responsePart` and streamed into by ID with `chat/delta` and `chat/reasoning`. A model response's text and reasoning are the same types, streamed the same way.
- **Model selection.** `ModelSelection` names a model by `id`, unique and stable within its agent, with `config` values for the model's `configSchema`. The host never runs work on a model other than the one selected, and work on an unavailable model source fails with `ModelSourceUnavailable`.
- **Per-model facts.** `SessionModelInfo` already says what each model supports, with `supportsVision`, `maxOutputTokens`, and `configSchema`. Model response support is declared there too, and images follow `supportsVision`.
- **Tool and content types.** `ToolDefinition` describes a tool, `ToolResultContent` carries tool results, embedded resources carry inline binary data as `data` plus `contentType`, and `UsageInfo` and `ErrorInfo` report usage and failures.
- **Principals.** The [model source registry](/guide/model-sources) lets a host restrict sources by principal, and tells relays that carry each client's own sign-in not to let one client use another's source.
- **MCP App sampling.** Hosts already run one-off model calls for clients, on behalf of MCP App views, through the `mcp://` channel.

---

## 4. Proposed surface

Everything here is additive and optional. It adds one per-model capability, one command, one channel with its state, and four host-only actions. There are no new error codes, notifications, or client-dispatchable actions.

### 4.1 Capability

```ts
// types/channels-root/state.ts

export interface AgentInfo {
  // …existing…
  /**
   * The model, and options, this agent recommends for small, fast utility
   * requests, such as titles and summaries. It names a model in `models` that
   * has `modelResponses`. Advice only: a client still names a model in each
   * call, and the host never substitutes one.
   *
   * @stability 1.0
   */
  utilityModel?: ModelSelection;
}

export interface SessionModelInfo {
  // …existing…
  /**
   * Present when the host can run model responses on this model, with
   * tools. The model takes images when `supportsVision` is `true`.
   *
   * @stability 1.0
   */
  modelResponses?: ModelResponsesCapability;
  /**
   * Clients don't list this model in model pickers. Hosts still accept it
   * wherever a model is selected, such as turns and model responses. For
   * example, a host can offer a small model for utility requests without it
   * appearing in every picker.
   *
   * @stability 1.0
   */
  isHidden?: boolean;
}

/**
 * Presence-only capability for {@link SessionModelInfo.modelResponses}.
 *
 * @stability 1.0
 */
export interface ModelResponsesCapability {}
```

On the wire, a model that supports model responses carries `"modelResponses": {}`. The empty object can take options later without a new field.

Support is on the model rather than in `AgentCapabilities`, because every call names one model and a host may reach some models only through its agent's harness. It's one presence flag rather than a set of options. A model with `modelResponses`:

- **Always accepts tools.** The host passes `tools` to the model and returns its tool calls. A host omits `modelResponses` for any model it can't call with tools, for example a model from a registered model source that is configured without tool calling. Such a model can't serve model responses at all, even text-only ones, which is an acceptable loss: MCP sampling with tools and `vscode.lm` need tools, and a host that dropped them would change what the caller gets back, text instead of a tool call. A separate tool flag would leave every caller to check for that case.
- **Takes images when its `supportsVision` is `true`.** A host MAY still reject an image content type it can't pass to the model, with `InvalidParams`. A separate list of image types would have to agree with `supportsVision`, so the catalog doesn't have one, and occasional rejections are acceptable.

Accepting tools doesn't mean a host can force the model to call one, so `toolMode: required` has its own rule: a host that can't enforce it rejects it ([§4.6](#_4-6-host-rules)). Streaming has no flag: a host SHOULD stream output as the model produces it, and MAY add each part whole when it can't, which every caller can handle.

A host may offer a model that's meant for model responses, such as a small model for utility requests, without it appearing in every model picker. It marks the model `isHidden`, which only affects pickers: the model is still listed in `AgentInfo.models`, and a client may name it for a turn as well as for a model response. `isHidden` applies to any model, not only ones with `modelResponses`.

An agent recommends a model for utility requests in `AgentInfo.utilityModel`, so a client doesn't have to guess from model IDs which model is small and fast. It's a `ModelSelection`, so it can carry `config` too, for example to turn thinking off. It names a model in `models` that has `modelResponses`, hidden or not, and an agent has at most one. It's advice: the client copies it into `createModelResponse` or picks another model, and the host runs whichever model the call names.

### 4.2 Messages and parts

```ts
// types/channels-model-response/state.ts

/** @nonexhaustive */
export const enum ModelMessageRole {
  System = 'system',
  User = 'user',
  Assistant = 'assistant',
}

export interface ModelSystemMessage {
  role: ModelMessageRole.System;
  parts: ModelTextPart[];
}

export interface ModelUserMessage {
  role: ModelMessageRole.User;
  parts: ModelUserPart[];
}

export interface ModelAssistantMessage {
  role: ModelMessageRole.Assistant;
  parts: ModelAssistantPart[];
  /** The `continuation` of the response these parts came from, if any. */
  continuation?: string;
}

/**
 * One message in the conversation a client sends.
 *
 * These describe the exchange between a client's own logic and a model, not
 * display data, so they aren't the chat channel's `Message` and turns. The
 * client owns the history and resends all of it on each call, a system role
 * is needed, and a tool call is a request for the caller to run rather than a
 * run the host tracks. Assistant output reuses chat's response parts where
 * they match.
 */
export type ModelMessage = ModelSystemMessage | ModelUserMessage | ModelAssistantMessage;

// ─── Assistant parts: the chat channel's response parts ─────────────────────

/**
 * What the model produced. Text and reasoning are the chat channel's own
 * `MarkdownResponsePart` and `ReasoningResponsePart`. A tool call has the same
 * envelope as chat's `ToolCallResponsePart`, but carries a request for the
 * caller to run instead of a `ToolCallState`.
 */
export type ModelAssistantPart =
  | MarkdownResponsePart
  | ReasoningResponsePart
  | ModelToolCallResponsePart;

export interface ModelToolCallResponsePart {
  kind: ResponsePartKind.ToolCall;
  toolCall: ModelToolCall;
}

/** A tool call the model made. The caller runs the tool. */
export interface ModelToolCall {
  toolCallId: string;
  toolName: string;
  /** The tool's arguments: a JSON object that matches the tool's `inputSchema`. */
  input: Record<string, unknown>;
}

// ─── User and system parts ───────────────────────────────────────────────────

/** @nonexhaustive */
export const enum ModelInputPartKind {
  Text = 'text',
  Data = 'data',
  ToolResult = 'toolResult',
}

export interface ModelTextPart {
  kind: ModelInputPartKind.Text;
  text: string;
}

/** Inline binary content, such as an image. */
export interface ModelDataPart {
  kind: ModelInputPartKind.Data;
  /** Base64-encoded data. */
  data: string;
  /** Content type, for example `image/png`. */
  contentType: string;
}

/** The result of a tool call, sent back by the caller. */
export interface ModelToolResultPart {
  kind: ModelInputPartKind.ToolResult;
  /** The `toolCallId` of the call this answers. */
  toolCallId: string;
  content: ModelToolResultContent[];
  /** The tool failed. */
  isError?: boolean;
}

/** The kinds of tool result content a model takes. */
export type ModelToolResultContent = ToolResultTextContent | ToolResultEmbeddedResourceContent;

export type ModelUserPart = ModelTextPart | ModelDataPart | ModelToolResultPart;
```

Assistant parts are the chat channel's response parts, so a client can share rendering and streaming code with chat:

- **Text and reasoning** are `MarkdownResponsePart` and `ReasoningResponsePart`, with the same `id`, `content`, `startedAt`, and `duration`.
- **A tool call** keeps chat's `{ kind: "toolCall", toolCall }` envelope, with a `ModelToolCall` inside instead of a `ToolCallState`. Chat's state tracks a run that the host confirms and executes, with display fields such as `displayName`, `invocationMessage`, and `confirmed`. A model response returns a request for the caller to run, which has none of those. `ModelToolCall` keeps chat's `toolCallId` and `toolName`.
- **One discriminant.** Every assistant part uses chat's `ResponsePartKind`, because a generated union takes one discriminant enum. A model response uses only its `markdown`, `reasoning`, and `toolCall` values.

User and system parts have no chat counterpart, because a chat turn starts from a `Message` rather than a list of parts, so they use their own `ModelInputPartKind`. Data and tool results take the field names of chat's embedded resources and tool results.

Rules:

- **System messages first.** System messages come before every other message. A host whose model takes one system prompt joins them in order.
- **Conversation shape.** Every message has at least one part. The conversation has at least one user message, and its last message is a user message, so every call asks the model for a new assistant message. A host rejects anything else with `InvalidParams`. A response can complete with no parts, for example when a content filter stops it at once; a client leaves such a response out of later history.
- **Tool calls are answered.** `toolCallId`s are unique within a call. Every tool call part in an assistant message is answered by exactly one `toolResult` with the same `toolCallId`, in the message that immediately follows, which is a user message. That message lists its `toolResult` parts before any other parts. A `toolResult` answers only a call from the assistant message just before it.
- **Tools.** `toolMode` `required` needs at least one tool. A host passes each tool's `inputSchema` to the model as given. Generated clients carry it as raw JSON, so keywords beyond `properties` and `required` survive.
- **Images.** `data` parts, and `embeddedResource` tool result content, carry images, and need a model whose `supportsVision` is `true`. A host MAY reject a content type it can't pass to the model with `InvalidParams`. The catalog doesn't list image types, so a client learns that one isn't supported from the rejection.
- **Part boundaries.** Each part is one piece of a message as the model produced it or the caller wrote it, and its boundaries are part of the conversation. Clients and hosts never merge or split parts, for example by joining two adjacent markdown parts for display, and a client sends a response's parts back in history as it received them. That keeps the history exact, so the provider's prompt cache and a continuation still match. The rule covers parts in the channel's state and in the messages a client sends. When a host translates the call into a provider format that has one text per message, it MAY join a message's parts there, as long as it joins them the same way on every call.
- **Part IDs.** Markdown and reasoning part `id`s are unique within a message. In history they're opaque: a client that builds an assistant message from its own API, such as `vscode.lm`, assigns any IDs, and a host doesn't depend on them, including when it checks a continuation.
- **Portable history.** A host MUST accept any history that follows these rules, including messages it didn't produce, assistant messages from another model, and assistant messages without a `continuation`. It adapts the call as its provider requires, for example by leaving out reasoning it can't send back without the provider's state.

### 4.3 Creating a model response

```ts
// types/channels-model-response/commands.ts

/**
 * Runs one model call outside any chat. The client chooses the channel URI and
 * subscribes to it to receive the response. Unsubscribing cancels it.
 *
 * The client MUST NOT send this command unless the model's `modelResponses`
 * is present.
 *
 * @method createModelResponse
 * @direction Client → Server
 * @messageType Request
 * @stability 1.0
 */
export interface CreateModelResponseParams extends BaseParams {
  /** The client-chosen URI for the new channel, for example `ahp-model-response:/<uuid>`. */
  channel: URI;
  /**
   * The agent provider whose model runs the call. A model response isn't tied
   * to a session, so this is any agent in `RootState.agents`.
   */
  provider: string;
  /** A model from the agent's `models`, and values for its `configSchema`. */
  model: ModelSelection;
  /** The conversation, oldest first. It ends with a user message ([§4.2](#_4-2-messages-and-parts)). */
  messages: ModelMessage[];
  /** Tools the model may call. */
  tools?: ToolDefinition[];
  /** Whether the model may, must, or must not call a tool. Defaults to `auto`. */
  toolMode?: ModelToolMode;
  /**
   * A hint for the most tokens the model should generate. A host SHOULD pass it
   * to the model, and MAY apply a lower limit or enforce it by its own count. A
   * host that can't limit output MAY ignore it.
   * @integer
   * @minimum 1
   */
  maxOutputTokens?: number;
  /** Who in the client asked. See [§4.6](#_4-6-host-rules) for what the host does with it. */
  requester?: ModelRequester;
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

The command validates the call, reserves the channel, and returns. The model call starts once the client subscribes ([§4.6](#_4-6-host-rules)). On failure, the command returns one of these errors:

| Error | Cause |
| --- | --- |
| `InvalidParams` (`-32602`) | The params break a rule in [§4.2](#_4-2-messages-and-parts), the model isn't in the agent's `models` or has no `modelResponses`, `config` doesn't match the model's `configSchema`, the call sends images to a model whose `supportsVision` isn't `true` or in a content type the host can't pass to the model, or `toolMode` is `required` and the host can't make the model call a tool. |
| `MethodNotFound` (`-32601`) | The connection negotiated a protocol version older than the one that introduces model responses ([§4.6](#_4-6-host-rules)). |
| `ProviderNotFound` (`-32002`) | No agent has `provider`. |
| `AuthRequired` (`-32007`) | The host has no credential for one of the agent's protected resources. `data` lists them, as for any command. |
| `ModelSourceUnavailable` (`-32013`) | The model's registered source can't serve it now. |
| `PermissionDenied` (`-32009`) | Host policy refuses model responses to this connection, principal, or requester, or on this model or its source, or the model's `policyState` is `disabled`. |
| `AlreadyExists` (`-32010`) | The channel URI is already in use. The host MUST NOT replace the existing response. |

### 4.4 The model response channel

`ahp-model-response:/<id>` carries one model response. It belongs to the connection that created it.

```ts
// types/channels-model-response/state.ts

export interface ModelResponseState {
  /** The assistant's output so far, in order. */
  parts: ModelAssistantPart[];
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
  /**
   * Opaque provider state for continuing the conversation. The client sends it
   * back on the assistant message it builds from `parts`.
   */
  continuation?: string;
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
  /** The model reached an output limit: `maxOutputTokens`, a host limit, or its own. */
  MaxOutputTokens = 'maxOutputTokens',
  /** The model stopped to call tools. Only when `parts` has a tool call. */
  ToolCalls = 'toolCalls',
  /** The provider stopped the output with a content filter. */
  ContentFiltered = 'contentFiltered',
}
```

The host dispatches every action on the channel. Clients dispatch none.

| Action | Payload | Effect |
| --- | --- | --- |
| `modelResponse/part` | `part` | Appends `part`, as `chat/responsePart` does. |
| `modelResponse/delta` | `partId`, `content` | Appends `content` to the markdown part whose `id` is `partId`, as `chat/delta` does. |
| `modelResponse/reasoning` | `partId`, `content`, `startedAt?`, `duration?` | Appends `content` to the reasoning part whose `id` is `partId`, and records `startedAt` and `duration` when given, as `chat/reasoning` does. |
| `modelResponse/lifecycleChanged` | `lifecycle` | Replaces `lifecycle`. |

The payloads are chat's without `turnId`, because a model response has one output, and without `_meta`, because no consumer needs per-event metadata: a host's diagnostics for a response fit in `UsageInfo._meta` and `ErrorInfo._meta`. A client can share chat's reducer logic for parts.

A new response starts with no parts and a `running` lifecycle. The host adds each part with `modelResponse/part` before it streams into it, and part IDs are unique within the response. Deltas target a part by ID, so a provider that interleaves reasoning and text can stream both. Content that has streamed never changes, so a client can pass it on as it arrives. A tool call is added whole, once its `input` is complete.

`completed` and `failed` are final. After either, the host dispatches nothing more, and the reducer ignores the streaming actions. As in chat, a delta for a part ID that doesn't exist, or whose kind doesn't match, does nothing.

### 4.5 Continuation

Some providers need state from a response to continue the conversation, such as signed or encrypted reasoning, or signatures on tool calls. The host returns it as `continuation`, an opaque string, when the response completes. The client sends it back as `continuation` on the assistant message it builds from the response's parts.

- It's opaque to clients. Clients treat it like the conversation's content, because it can encode the model's reasoning.
- It's valid only for the same provider, model, principal, and `requester`, and only while the content of the assistant message's parts is unchanged. A host SHOULD bind it to those, so it can tell, and ignores a continuation it can't use.
- Without a valid continuation, the host uses portable history ([§4.2](#_4-2-messages-and-parts)).
- A client whose own API can't carry it, such as `vscode.lm`, may keep it itself and add it back when the assistant message returns in history. Two independent calls can return the same parts with different continuations, and a continuation can carry hidden reasoning from the conversation that produced it. So the client:
  - keeps each continuation scoped to the provider, model, and requester of the response it came from, and never adds it to a call for another requester, model, or provider;
  - adds it back only when exactly one kept response, within that scope, has the assistant message's parts, comparing their kinds and content and ignoring `id`, `startedAt`, and `duration`, and otherwise omits it;
  - limits how many continuations it keeps, and drops them with the conversation's other content.

### 4.6 Host rules

- **Negotiated version.** A client sends `createModelResponse` only on a connection that negotiated the protocol version that introduces model responses. A host rejects it on a connection that negotiated an older version with `MethodNotFound`, because it doesn't send that version newer actions, so the response would never reach the client. Root state is shared, so such a client still sees `modelResponses` on models, and checks its negotiated version before using it. Clients offer the newest version they support since [#771](https://github.com/microsoft/agent-host-protocol/pull/771). The extension isn't versioned ([Status](#status)).
- **Output limit.** `maxOutputTokens` is a hint. A host SHOULD pass it to the model, MAY enforce it by its own count when the provider takes no limit, and MAY ignore it when it can't do either. A caller with a deadline doesn't rely on it: it unsubscribes when the deadline passes. When an output limit stops the model, the response completes with `maxOutputTokens`.
- **No additions.** The host sends the model the client's messages, tools, and options. It adds no system prompt, tools, customizations, files, or memory of its own, and it doesn't run tools: tool calls go back to the client, which sends their results in a later call. It MAY translate the call into the provider's format. Policy can reject or filter a call, for example with a content filter, but never adds to it or changes its tools.
- **The named model only.** The host runs the model `model.id` names, with `model.config`, and never another. If the model's source becomes unavailable, the call fails with `ModelSourceUnavailable`. When a client removes the source or revokes its credential, the host fails running responses that use it, as it does turns.
- **`toolMode` as asked.** A host that can't make the model call a tool rejects `toolMode: required` with `InvalidParams`. It never treats `required` as `auto`, because the caller would get text instead of a tool call, the same failure that makes tools part of `modelResponses`. With `none`, the response has no tool calls.
- **Well-formed tool calls.** A tool call names a tool in `tools`, and its `toolCall.input` is a complete JSON object. If the model stops partway through a call, the host leaves the call out and completes with `maxOutputTokens` or `contentFiltered`. If the model calls a tool that isn't in `tools`, or its arguments aren't a JSON object, the host fails the response with `invalidToolCall` ([§4.7](#_4-7-failures)).
- **Ordered admission.** When the host receives `createModelResponse`, it reserves the URI before any other work, and handles each later `subscribe` or `unsubscribe` for that URI on the same connection in order against that reservation.
  - The model call starts only once the creating connection's subscription is in place. A client that sends both together still pays about one round trip.
  - A `subscribe` that arrives while the host is still validating waits for the result, and fails if the creation fails.
  - An `unsubscribe` before the subscription releases the reservation, and the model call never starts. `createModelResponse` still returns its own result.
- **Cancellation.** After an `unsubscribe`, the host stops the model call, discards any output that arrives later, and never restarts it. Stopping the upstream call is best effort, and tokens already generated may still be billed.
- **Private channel.** Only the creating connection can subscribe to its model response, and only that connection's `unsubscribe` cancels it. A host MUST reject a `subscribe` from any other connection. Knowing the URI or the `clientId` gives no access.
- **Nothing kept.** A model response creates no session or chat, and doesn't appear in `listSessions`, root state, or any other list. It changes no other channel's state, except that the host may update a model source's status when a call finds it unavailable, as a turn would. Once the host releases the channel, it keeps none of the call's messages, parts, or continuation, including in replay buffers. It MAY keep records without that content, such as the model, `requester`, usage, and timing, for attribution. Logs and telemetry treat the content as the host treats chat content. What the model's provider keeps is outside AHP.
- **Same credentials as a turn.** The host uses the credentials it would use for a turn by the same client on the same model. When it restricts model sources by principal, it applies the same restriction. A relay that carries each client's own sign-in uses the requesting client's.
- **Authorized separately.** The host decides which connections or principals may run model responses, on which models and sources. Permission to start turns doesn't imply it, because a model response runs any prompt with the model's credentials, outside any session. A host that limits a client to particular sessions, for example, SHOULD NOT let it run model responses unless its policy says so. It refuses with `PermissionDenied`.
- **What `requester` does.** The client asserts it, and the host can't verify it, like `clientInfo`. It never changes what the model receives. A host uses it only to:
  - scope a continuation to the requester it was issued for ([§4.5](#_4-5-continuation));
  - apply per-requester policy, such as rate limits, or refuse a requester with `PermissionDenied`;
  - attribute usage in its records, logs, and telemetry.

  It grants no access and doesn't identify who pays, and clients don't have to show it. Consent stays with the client: it asks the user before an extension or MCP server uses a model, as it would for any model access.
- **Limits.** A host SHOULD limit the size of a call and of its output, the number of running and of retained model responses for each client, how long one runs, and how long it waits for a subscription.
- **Execution is the host's choice.** A host MAY call the provider directly, or run the call inside its agent runtime, for example in a short-lived harness session, as long as the rules above hold. Billing is the host's concern.

### 4.7 Failures

Problems with the call itself fail `createModelResponse` ([§4.3](#_4-3-creating-a-model-response)). Once it succeeds, failures are reported in state: the lifecycle becomes `failed`, with an `ErrorInfo`. Its `errorCode` is set when an AHP code applies, and its `errorType` is one of these well-known values when one fits. They're well-known for every `ErrorInfo`, so a turn's error part can use them too:

| `errorType` | Meaning | What a client does |
| --- | --- | --- |
| `rateLimited` | The host or the provider is over a rate or capacity limit. | Retries later, with backoff. |
| `quotaExceeded` | The account's quota for the model is used up. | Doesn't retry until the user acts. |
| `timeout` | The host's time limit for a response passed. | May retry. |
| `invalidToolCall` | The model called a tool that isn't in `tools`, or with arguments that aren't a JSON object. | May retry. |

A host over its limit for running responses MAY queue a call, with its lifecycle `running` until it starts, or fail it with `rateLimited`.

When the failure's `errorCode` is set, the client recovers as it would for a turn, then creates a new model response:

- **`AuthRequired`**, when a credential expired during the call. `ErrorInfo` doesn't carry the resources, so the client reads them from the agent's `protectedResources` and delivers a token with `authenticate`.
- **`ModelSourceUnavailable`.** The client waits until the source's state in `RootState.modelSources` is `ready` again.

### 4.8 Change table

What adopting model responses into core would touch. The extension touches none of these ([Status](#status)):

| Symbol | File | Kind |
| --- | --- | --- |
| `SessionModelInfo.modelResponses`, `ModelResponsesCapability` | `channels-root/state.ts` | added (presence-only capability) |
| `SessionModelInfo.isHidden` | `channels-root/state.ts` | added; clients leave the model out of model pickers |
| `AgentInfo.utilityModel` | `channels-root/state.ts` | added; the agent's recommended model and options for utility requests |
| `ModelMessage` and its three variants, `ModelMessageRole`, `ModelInputPartKind`, `ModelTextPart`, `ModelDataPart`, `ModelToolResultPart`, `ModelUserPart`, `ModelToolResultContent` | `channels-model-response/state.ts` | added |
| `ModelAssistantPart`, `ModelToolCallResponsePart`, `ModelToolCall` | `channels-model-response/state.ts` | added; reuses `MarkdownResponsePart`, `ReasoningResponsePart`, and `ResponsePartKind` from the chat channel |
| `ModelResponseState`, `ModelResponseLifecycleStatus`, three lifecycle states, `ModelStopReason` | `channels-model-response/state.ts` | added (lifecycle union) |
| `createModelResponse`, `CreateModelResponseParams`, `CreateModelResponseResult`, `ModelToolMode`, `ModelRequester`, `ModelRequesterKind` | `channels-model-response/commands.ts`, `common/messages.ts`, `version/message-checks.ts` | added |
| `modelResponse/part`, `modelResponse/delta`, `modelResponse/reasoning`, `modelResponse/lifecycleChanged` | `channels-model-response/actions.ts`, `common/actions.ts`, `version/registry.ts` | added (host-only) |
| Model response reducer | `channels-model-response/reducer.ts`, `reducers.ts` | append, delta, reasoning, lifecycle, and the no-ops after a final lifecycle or for an unknown part ID, with fixtures for every branch. Part updates can share the chat reducer's helper. |
| `Snapshot.state` | `common/state.ts` | widened with `ModelResponseState` |
| Well-known `ErrorInfo.errorType` values | `common/state.ts` docs | `rateLimited`, `quotaExceeded`, `timeout`, `invalidToolCall`, for every `ErrorInfo`, including turns |
| Client reducers and state mirrors | `clients/{typescript,go,rust,kotlin,swift,dotnet}/` | apply the four actions, so they pass the shared fixtures, and route the new channel |
| Generator registration | `scripts/generate-{csharp,go,kotlin,rust,swift}.ts` | new enums, structs, and union variants, including `ModelAssistantPart`, a union over chat's `ResponsePartKind` with its own tool call variant, and `ModelToolResultContent`, a subset of `ToolResultContent` |
| Model response channel spec, channel tables, versioning table | `docs/specification/` | added, updated |

---

## 5. Flow

```mermaid
sequenceDiagram
    participant C as Client
    participant H as Agent host
    participant M as Model endpoint

    C->>H: subscribe ahp-root:// (the model has modelResponses)
    C->>H: createModelResponse { channel: "ahp-model-response:/r1", provider, model, messages }
    C->>H: subscribe ahp-model-response:/r1 (sent without waiting)
    H-->>C: {}
    H-->>C: snapshot { parts: [], lifecycle: running }
    H->>M: model call (host credentials)
    M-->>H: streamed output
    H-->>C: modelResponse/part (markdown, id p1)
    H-->>C: modelResponse/delta (p1, more text)
    H-->>C: modelResponse/lifecycleChanged (completed, endTurn, usage)
    C->>H: unsubscribe ahp-model-response:/r1
    Note over H: response released
```

1. The client picks a model whose `modelResponses` is present, and whose `supportsVision` is `true` if the call sends images.
2. It sends `createModelResponse` with a new URI, and then `subscribe` for that URI without waiting for the result.
3. The host validates the call, reserves the channel, and returns `{}`. Once the subscription is in place, it starts the model call.
4. The host streams parts and deltas, then completes or fails the lifecycle.
5. The client reads the parts and unsubscribes, and the host releases the channel.

**Cancelling.** The client sends `unsubscribe` for the channel at any time, before or after subscribing. A client with a deadline, such as a utility request's few seconds, unsubscribes when it passes.

**Tool loops.** When a response completes with `toolCalls`, the client runs the tools. It then creates a new model response with the earlier messages, an assistant message with the response's parts and `continuation`, and a user message with a `toolResult` for each call.

---

## 6. Lifecycle

- **Release.** The host releases a model response when its client unsubscribes, or when the client doesn't subscribe within a time the host chooses. A completed or failed response keeps its state until the client unsubscribes.
- **Connection loss.** A model response doesn't survive the loss of its connection, as with a TCP channel. The host stops the model call and releases it. A client MUST NOT include model response channels in `reconnect`. If it does, the host lists them in `missing` in a replay result, and leaves them out of a snapshot result. The client can send the same call again, with a new URI, when it decides that's worth paying for again.
- **Host restart.** Model responses are never persisted, so a restart releases them.

---

## 7. Consumers

How each consumer maps onto a model response. None of this is normative.

**Utility requests.** A system message and a user message, with text parts. The client names a model from the agent's `models`, for example the one the agent recommends in `utilityModel`, with its `config`, sets a small `maxOutputTokens` as a hint, and sets `requester` to `{ kind: "client", id: "<feature>" }`. It waits for the lifecycle to complete and unsubscribes at its deadline. Once the client has the root state, a short call costs about one round trip plus the model's time. AHP doesn't promise a time. If the connection drops, the client reports the failure rather than resending the call on its own.

**MCP sampling.** The client is the MCP client for its own MCP servers, so it answers their `sampling/createMessage` with a model response. MCP has deprecated sampling ([§2](#_2-does-this-belong-in-ahp)), so this mapping serves existing servers, and the design doesn't follow MCP's shapes. It covers a subset of MCP sampling, listed below. The client rejects what it can't map, with the error MCP specifies for invalid params.

| MCP `CreateMessageRequest` | Model response |
| --- | --- |
| `modelPreferences` | The client picks `model` from the catalog, as MCP leaves model selection to the client. |
| `systemPrompt` | A `system` message |
| `messages[].content` `text`, `image` | In user messages, `text` and `data` parts. In assistant messages, `text` becomes a markdown part. For a request with images, the client picks a model whose `supportsVision` is `true`. |
| `audio` | Rejected |
| `tool_use`, `tool_result` | Tool call parts (`input` maps to `toolCall.input`), and `toolResult` parts |
| `tools`, `toolChoice` | `tools`, `toolMode`. Every model with `modelResponses` accepts tools, so the client declares MCP's `sampling.tools` whenever it answers sampling with model responses. A host that can't make the model call a tool rejects `required` with `InvalidParams`. |
| `maxTokens` | `maxOutputTokens`. It's a hint, so a host that can't limit output may return more than MCP asked for. |
| `temperature` | Set through `model.config` when the model's `configSchema` offers it, and dropped otherwise |
| `stopSequences` | Dropped. `ModelSelection.config` holds only JSON primitives, so a list can't be passed. |
| `includeContext` other than `none` | Rejected |

The completed lifecycle's `reason` maps to MCP's `stopReason` (`endTurn`, `maxTokens`, `toolUse`), and the parts map back to MCP content blocks. An MCP server sends history back without the continuation, so the client keeps it, scoped to that server as the requester ([§4.5](#_4-5-continuation)), or relies on portable history. `requester` is `{ kind: "mcpServer", id: "<server name>" }`. MCP's human-in-the-loop review stays in the client.

**A host-backed language model API.** For VS Code's `vscode.lm`:

| `vscode.lm` | Model response |
| --- | --- |
| Models | Each agent's models with `modelResponses`. `toolCalling` is always `true`, and `imageInput` follows `supportsVision`. |
| `User`, `Assistant`, and `System` (proposed) messages | `user`, `assistant`, and `system` messages |
| `LanguageModelTextPart` | A `text` part in user and system messages, and a markdown part in assistant messages and output |
| `LanguageModelDataPart` | `data` part |
| `LanguageModelToolCallPart`, `LanguageModelToolResultPart` | Tool call parts (`input` maps to `toolCall.input`), `toolResult` parts |
| `LanguageModelThinkingPart` (proposed) | Reasoning part |
| `options.tools`, `toolMode` | `tools`, `toolMode`. A host that can't make the model call a tool rejects `Required` with `InvalidParams`. |
| `modelOptions` | `model.config`, for keys in the model's `configSchema` with primitive values |
| The requesting extension | `requester: { kind: "extension", id: "<extension ID>" }`. VS Code's own provider knows it from the proposed `requestInitiator`. The stable provider API doesn't expose it. |
| Streamed response parts | `modelResponse/part`, `modelResponse/delta`, and `modelResponse/reasoning` |
| The cancellation token | `unsubscribe` |
| `continuation` | `vscode.lm` messages have no place for it, so VS Code keeps it, scoped to the requesting extension, provider, and model, and adds it back only when exactly one kept response matches the message ([§4.5](#_4-5-continuation)). |

The editor asks for the user's consent before an extension uses a model, as it does today. `provideTokenCount` has no AHP counterpart; see [§9](#_9-open-questions).

---

## 8. Out of scope

- How a host runs the call, the provider's wire format, endpoint routing, retries, and model fallback.
- Choosing a model for the client. The client always names one.
- Sampling options as protocol fields, such as `temperature` or stop sequences. A model offers the options it supports through its `configSchema`, limited to the JSON primitives `ModelSelection.config` holds.
- Embeddings, image or audio output, and structured output against a schema.
- Token counting.
- Prompt caching controls.
- Resuming a model response after a reconnect.
- Usage limits, quotas, and billing.

---

## 9. Open questions

- **Adopting into core.** Model responses start as an `x-` extension ([Status](#status)), as [§2](#_2-does-this-belong-in-ahp)'s cheaper path suggests. Once a second client and host pair uses them, they can move into core with the names and fields in [§4](#_4-proposed-surface). That change decides how peers move from the extension's names and `_meta` keys to the core ones.
- **Token counting.** `vscode.lm` asks providers to count tokens. A client can estimate, but only the host knows the model's tokenizer. Should a host offer a token count, for example in a command, or is an estimate enough?
- **Discovering `toolMode: required`.** A host that can't make the model call a tool rejects `required` with `InvalidParams`, so a client learns from the rejection. A later option in `ModelResponsesCapability`, such as `requiredToolMode`, could let a client know in advance, without breaking anything.
- **Streaming tool calls.** The host adds tool calls whole. Is streaming a tool call's arguments, as `chat/toolCallDelta` does, worth an extra action?
- **Resuming.** A long response is lost when its connection drops. Is resuming worth a way to prove the new connection belongs to the same client?
- **Follow-ups and chat context.** Two additions could come later, without breaking anything, once a consumer needs them. A client could send follow-ups in the same channel while the host keeps the conversation, each follow-up carrying its own options such as `toolMode` and `maxOutputTokens`, as chat's `Message` carries its model. And a `chat` input part, like `MessageChatAttachment`, could have the host add a chat's transcript, for a side question about a chat.

---

## 10. Compatibility

- **Extension first.** As an `x-` extension, model responses change nothing in core. Peers that don't implement it ignore the `_meta` keys, and a host that doesn't implement it rejects `x-createModelResponse` with `MethodNotFound`. The rest of this section applies once model responses are in core.
- **Additive.** `SessionModelInfo.modelResponses` is an optional field, and `createModelResponse` is a new command.
- **Capability-gated.** Clients send `createModelResponse` only for models with `modelResponses`, and send images only to models whose `supportsVision` is `true`.
- **New channel.** `ahp-model-response:` is a new scheme with a new state. Clients MUST NOT fail on a snapshot state they don't recognize, and only clients that create model responses subscribe to one.
- **New actions.** The four actions are host-only, and are introduced with model responses. A client creates a model response only on a connection that negotiated that version ([§4.6](#_4-6-host-rules)).
- **Hidden models.** `SessionModelInfo.isHidden` is an optional field. A client that doesn't know it lists the model in its pickers, as before.
- **Utility model.** `AgentInfo.utilityModel` is an optional field. A client that doesn't know it picks a model itself, as before.
- **Stability.** The channel, the command, and the capability start at stability 1.0, Early development.

---

## 11. Alternatives considered

- **MCP sampling as the request.** A root request could wrap MCP's `CreateMessageRequest`. MCP's shape is built for a server asking its client for a sample: it takes model-preference hints rather than a named model, doesn't stream, adds tool use as an extension, and has no reasoning or provider options and no notion of who's asking. A host-backed language model API needs all of those, and MCP has since deprecated sampling for these gaps among others ([§2](#_2-does-this-belong-in-ahp)). MCP sampling becomes one consumer that the client maps onto a model response ([§7](#_7-consumers)).
- **One request with streaming notifications.** `createModelResponse` could return the final response, stream partial output in notifications keyed by a client-chosen ID, as `root/progress` does, and cancel with a new notification. That needs no new state or reducer, but it adds a cancellation mechanism and puts streamed output outside state. The channel reuses subscription and cancellation by `unsubscribe` from the search and TCP channels, at the cost of a reducer in each client.
- **Chat types for all of the conversation.** History could be chat turns: a `Message` per user message and `ResponsePart`s per answer. Text and reasoning do reuse chat's parts ([§4.2](#_4-2-messages-and-parts)). The rest doesn't fit: chat's `ToolCallResponsePart` carries a `ToolCallState`, a run that the host confirms and executes, with presentation fields such as `displayName`, `invocationMessage`, and `confirmed` that a request returned to the caller doesn't have. A user `Message` has no system role, and carries images as attachments with labels and tool results inside tool calls. Tool call arguments are an object, as MCP and `vscode.lm` have them, rather than chat's JSON text in `toolInput`.
- **A detached chat.** `createModelResponse` could create a one-off chat channel that belongs to no session, so model responses reuse `ChatState` and its actions. Chat's reducer cancels unfinished tool calls when a turn ends, so it would need a new tool call status for calls returned to the caller, and turns would need a stop reason and a continuation, in every client's chat reducer. Chat would also gain chats without a session that are private to one connection and released on disconnect, a way to seed a chat with history, and a system role, and hosts would reject the chat actions clients can usually dispatch. That changes a stable channel for about the client work a new channel costs. A host may still run a model response in a short-lived session of its own runtime ([§4.6](#_4-6-host-rules)). That session stays below the host, and AHP sees only the model response.
- **The client's `SessionActiveClient` instead of `tools`.** Its `tools` are already `ToolDefinition[]`, the same as `tools` here. Its `customizations`, such as MCP servers, would have the host add tools or context to the call, or run tools itself, which makes it a turn rather than a model response.
- **A `session` field.** The request could name the session it's for. Neither `vscode.lm` nor MCP sampling has one, so it's left out. A later optional field could let a host that limits a client to particular sessions allow model responses for one of them.
- **A chat with a flag.** A chat created for utility work would still run the agent, persist, and run tools itself.
- **A model endpoint on the host.** The host could serve a provider-format HTTP endpoint that clients reach through an `ahp-tcp:` channel. AHP would stay thinner, but every client would need an HTTP stack over a forwarded connection and a provider format, discovery and authorization would live outside AHP, and there'd be no place for the requester.
- **Letting the host choose the model.** A request without `model` could let the host pick one suited to small calls. That would spare clients a choice, but it adds model routing to AHP, and the caller wouldn't know which model ran. The client always names the model. An agent can still recommend one in `utilityModel`, which the client copies or ignores.
- **Provider state in `_meta`.** Signatures could ride in each part's `_meta`, with a rule that clients send parts back unchanged. The naming dictionary keeps `_meta` free of protocol meaning, and adapters such as `vscode.lm` and MCP can't carry per-part metadata anyway. One opaque `continuation` per response is simpler to keep, and the history stays portable without it.
- **Resuming by `clientId`.** A host could keep a response across a reconnect, for a connection with the same `clientId` and principal. `clientId` isn't verified, and a principal can have several clients, so that wouldn't prove the new connection is the same client.
- **A text-only first version.** Text messages, a text output, and nothing else would serve utility requests and simple sampling with less protocol. It wouldn't serve tool calls, images, or reasoning, which MCP sampling with tools and `vscode.lm` need, so it would need a second design round for the main consumer.

---

## 12. Doctrine design tests

Applying the [doctrine's design tests](/guide/doctrine#design-tests):

- **Can a minimal client ignore this and still render a coherent session?** Yes. Nothing about sessions or chats changes.
- **Is the durable, user-visible result represented in state?** The streamed output is in the channel's state, so a client reads it from a snapshot. A model response has no durable result: it's private to one connection and released when that client is done.
- **Does the host remain the authority?** Yes. The host validates the call, runs it, and dispatches every action.
- **Does this expose an agent implementation detail?** No. The host's prompts, tools, and runtime stay hidden, and the host adds none of them to the call. The parts describe the model's input and output in provider-neutral terms, and provider state stays opaque.
- **Does it fit an existing channel?** It needs a new channel, like search, because each response is its own stream of state for one connection. Its text and reasoning parts are the chat channel's.
- **Can clients discover support through capabilities or optional state?** Yes, through each model's `modelResponses` and `supportsVision`.
- **Is provider-specific metadata an enhancement rather than a requirement?** Yes. `continuation` is optional, and a host accepts history without it.

It also respects the anti-goal of "a required model provider, model router, or credential flow": the capability is optional, the client names the model, and credentials use the flows AHP already has.
