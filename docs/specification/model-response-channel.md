# Model Response Channel

<StabilityIndex level="1.0" />

A model response channel runs one model call on the host, outside any chat,
and streams the model's output into the channel's state. The client names a
model from the host's catalog and sends the whole conversation: system
instructions, user input, earlier model output, and tool results. The host
sends the call to the model with the credentials it already holds, adds
nothing of its own, and runs no tools. Tool calls come back to the client,
which runs them and sends their results in a later call.

A client uses model responses for model calls that aren't part of a chat turn,
for example to title a conversation, to answer an MCP server's sampling
request, or to back a language model API that it offers to its own
extensions. A model response creates no session or chat, belongs to the
connection that created it, and is released when the client unsubscribes.

## Capability

A model that supports model responses carries `modelResponses` in its
`SessionModelInfo`, in the agent's `models`:

```json
{ "id": "small-model", "provider": "copilot", "name": "Small", "supportsVision": true, "modelResponses": {} }
```

`modelResponses` is an empty object; its presence means the host can run
model responses on the model. A model with `modelResponses`:

- **Accepts tools.** The host passes `tools` to the model and returns its tool
  calls. A host omits `modelResponses` for any model that it can't call with
  tools.
- **Takes images when its `supportsVision` is `true`.** A host MAY still reject
  an image content type that it can't pass to the model, with `InvalidParams`.

A client MUST NOT send `createModelResponse` for a model without
`modelResponses`, and MUST NOT send images to a model whose `supportsVision`
isn't `true`. It also needs a connection that negotiated protocol version 1.2.0
or later. Root state is shared, so a client on an older connection still sees
`modelResponses`, and checks its negotiated version before using it. See
[Negotiated version](#host-rules).

A host can offer a model meant for model responses, such as a small model for
utility requests, without it appearing in every model picker, by marking it
[`isHidden`](/specification/root-channel#hidden-models). The model is still
listed in the agent's `models`, and a client can name it for a turn as well as
for a model response.

An agent can recommend a model, and its options, for small, fast utility
requests such as titles and summaries in
[`AgentInfo.utilityModel`](/specification/root-channel#utility-model). The
client copies that `ModelSelection` into `createModelResponse` or picks
another model, and the host runs whichever model the call names.

## Creating a Model Response

The client chooses a URI for the new channel and sends `createModelResponse`.
It can send `subscribe` for the channel right after, without waiting for the
result:

```json
{
  "jsonrpc": "2.0",
  "id": 51,
  "method": "createModelResponse",
  "params": {
    "channel": "ahp-model-response:/r1",
    "provider": "copilot",
    "model": { "id": "small-model" },
    "messages": [
      { "role": "system", "parts": [{ "kind": "text", "text": "Write a short title for this conversation." }] },
      { "role": "user", "parts": [{ "kind": "text", "text": "Refactor the config loader to read from env vars." }] }
    ],
    "maxOutputTokens": 32,
    "requester": { "kind": "client", "id": "chatTitles" }
  }
}
```

| Member | Meaning |
|---|---|
| `channel` | The client-chosen URI of the new channel. |
| `provider` | The agent provider whose model runs the call. A model response isn't tied to a session, so this is any agent in `RootState.agents`. |
| `model` | A `ModelSelection`: a model `id` from the agent's `models`, and `config` values for the model's `configSchema`. |
| `messages` | The conversation, oldest first. See [Messages](#messages). |
| `tools` | Tools the model may call, as `ToolDefinition`s. |
| `toolMode` | `auto` (the default), `required`, or `none`. See [Tools](#tools). |
| `maxOutputTokens` | A hint for the most tokens the model should generate. See [Output limit](#host-rules). |
| `requester` | Who in the client asked: a `kind` (`client`, `extension`, or `mcpServer`), a stable `id`, and an optional `displayName`. It never changes what the model receives. See [Host Rules](#host-rules) for what the host does with it. |

The command validates the call, reserves the channel, and returns an empty
object (`{}`). On failure, it returns one of these errors:

| Error | Cause |
|---|---|
| `InvalidParams` (`-32602`) | The params break a rule in [Messages](#messages) or [Tools](#tools), the model isn't in the agent's `models` or has no `modelResponses`, `config` doesn't match the model's `configSchema`, the call sends images to a model whose `supportsVision` isn't `true` or in a content type the host can't pass to the model, or `toolMode` is `required` and the host can't make the model call a tool. |
| `MethodNotFound` (`-32601`) | The connection negotiated a protocol version older than 1.2.0, which introduces model responses. |
| `ProviderNotFound` (`-32002`) | No agent has `provider`. |
| `AuthRequired` (`-32007`) | The host has no credential for one of the agent's protected resources. `data` lists them, as for any command. |
| `ModelSourceUnavailable` (`-32013`) | The model's registered source can't serve it now. |
| `PermissionDenied` (`-32009`) | Host policy refuses model responses to this connection, principal, or requester, or on this model or its source, or the model's `policyState` is `disabled`. |
| `AlreadyExists` (`-32010`) | The channel URI is already in use. The host MUST NOT replace the existing response. |

## Messages

Model messages describe the exchange between a client's own logic and a model,
not display data, so they aren't the chat channel's `Message` and turns. The
client owns the history and resends all of it on each call, there's a system
role, and a tool call is a request for the caller to run rather than a run the
host tracks. Assistant output reuses chat's response parts where they match.

Each message has a `role` and a list of `parts`:

| Role | Parts | Other members |
|---|---|---|
| `system` | `text` parts | none |
| `user` | `text`, `data`, and `toolResult` parts | none |
| `assistant` | `markdown`, `reasoning`, and `toolCall` parts | `continuation` |

User and system parts are discriminated by `kind`:

| Kind | Members |
|---|---|
| `text` | `text` |
| `data` | `data`: base64-encoded data, and `contentType`, for example `image/png` |
| `toolResult` | `toolCallId`, `content`, and `isError`. `content` holds `text` and `embeddedResource` tool result content, as in chat tool results. |

Assistant parts are the chat channel's response parts, so a client can share
its rendering and streaming code with chat:

- **Text and reasoning** are `MarkdownResponsePart` and `ReasoningResponsePart`,
  with the same `id`, `content`, `startedAt`, and `duration`.
- **A tool call** keeps chat's `{ "kind": "toolCall", "toolCall": … }`
  envelope, with a `ModelToolCall` inside instead of a `ToolCallState`:
  `toolCallId`, `toolName`, and `input`, the tool's arguments as a JSON object.

```json
{ "kind": "toolCall", "toolCall": { "toolCallId": "call_1", "toolName": "search_issues", "input": { "query": "label:bug" } } }
```

A conversation follows these rules:

- **Conversation shape.** Every message has at least one part. The
  conversation has at least one user message, and its last message is a user
  message, so every call asks the model for a new assistant message. A host
  rejects anything else with `InvalidParams`. A response can complete with no
  parts, for example when a content filter stops it at once; a client leaves
  such a response out of later history.
- **System messages first.** System messages come before every other message.
  A host whose model takes one system prompt joins them in order.
- **Tool calls are answered.** `toolCallId`s are unique within a call. Every
  tool call part in an assistant message is answered by exactly one
  `toolResult` with the same `toolCallId`, in the message that immediately
  follows, which is a user message. That message lists its `toolResult` parts
  before any other parts. A `toolResult` answers only a call from the
  assistant message just before it.
- **Images.** `data` parts and `embeddedResource` tool result content carry
  images, and need a model whose `supportsVision` is `true`.
- **Part boundaries.** Each part is one piece of a message as the model
  produced it or the caller wrote it, and its boundaries are part of the
  conversation. Clients and hosts never merge or split parts, for example by
  joining two adjacent markdown parts for display, and a client sends a
  response's parts back in history as it received them. That keeps the history
  exact, so the provider's prompt cache and a continuation still match.
  The rule covers parts in the channel's state and in the messages a client
  sends. When a host translates the call into a provider format that has one
  text per message, it MAY join a message's parts there, as long as it joins
  them the same way on every call.
- **Part IDs.** Markdown and reasoning part `id`s are unique within a message.
  In history they're opaque: a client that builds an assistant message from its
  own API assigns any IDs, and a host doesn't depend on them.
- **Portable history.** A host MUST accept any history that follows these
  rules, including messages it didn't produce, assistant messages from another
  model, and assistant messages without a `continuation`. It adapts the call
  as its provider requires, for example by leaving out reasoning it can't send
  back without the provider's state.

## Tools

`tools` lists the tools the model may call. The host passes each tool's
`inputSchema` to the model as given. `toolMode` controls whether the model
calls one:

| Mode | Meaning |
|---|---|
| `auto` | The model decides. The default. |
| `required` | The model MUST call a tool. Needs at least one tool. A host that can't make the model call a tool rejects this mode with `InvalidParams`, and never treats it as `auto`. |
| `none` | The model doesn't call tools, even though `tools` describes them. The response has no tool calls. |

A tool call names a tool in `tools`, and its `input` is a complete JSON object.
If the model stops partway through a call, the host leaves the call out and
completes with `maxOutputTokens` or `contentFiltered`. If the model calls a
tool that isn't in `tools`, or its arguments aren't a JSON object, the host
fails the response with `invalidToolCall`.

To answer a tool call, the client runs the tool and creates a new model
response with the earlier messages, an assistant message with the response's
parts and `continuation`, and a user message with a `toolResult` for each call.

## State

The channel's state is a `ModelResponseState`:

```typescript
ModelResponseState {
  parts: ModelAssistantPart[]
  lifecycle: ModelResponseLifecycleState
}
```

`parts` is the model's output so far, in order. A new response starts with no
parts and a `running` lifecycle.

### Lifecycle

`lifecycle` is a union discriminated by `status`:

| Status | Meaning | Other members |
|---|---|---|
| `running` | The model call is queued or running, and the host may add parts. | none |
| `completed` | The model finished. Final. | `reason`, `usage` (token usage, when the host knows it), and `continuation` |
| `failed` | The model call failed. Final. Parts produced before the failure remain. | `error`, an `ErrorInfo`. See [Failures](#failures). |

`reason` says why the model stopped:

| Reason | Meaning |
|---|---|
| `endTurn` | The model finished its answer. |
| `maxOutputTokens` | The model reached an output limit: `maxOutputTokens`, a host limit, or its own. |
| `toolCalls` | The model stopped to call tools. Only when `parts` has a tool call. |
| `contentFiltered` | The provider stopped the output with a content filter. |

## Actions

The host dispatches every action on the channel. Clients dispatch none.

| Action | Payload | Effect |
|---|---|---|
| `modelResponse/part` | `part` | Appends `part`, as `chat/responsePart` does. |
| `modelResponse/delta` | `partId`, `content` | Appends `content` to the markdown part whose `id` is `partId`, as `chat/delta` does. |
| `modelResponse/reasoning` | `partId`, `content`, `startedAt?`, `duration?` | Appends `content` to the reasoning part whose `id` is `partId`, and records `startedAt` and `duration` when given, as `chat/reasoning` does. |
| `modelResponse/lifecycleChanged` | `lifecycle` | Replaces `lifecycle`. |

The payloads are chat's without `turnId`, because a model response has one
output, and without `_meta`, because no consumer needs per-event metadata. A
host's diagnostics for a response fit in `UsageInfo._meta` and
`ErrorInfo._meta`. A client can share chat's reducer logic for parts.

The host adds each part with `modelResponse/part` before it streams into it,
and part IDs are unique within the response. Deltas target a part by ID, so a
provider that interleaves reasoning and text can stream both. Content that has
streamed never changes, so a client can pass it on as it arrives. A tool call
is added whole, once its `input` is complete. A host SHOULD stream output as
the model produces it, and MAY add each part whole when it can't.

`completed` and `failed` are final. After either, the host dispatches nothing
more, and the reducer ignores `modelResponse/part`, `modelResponse/delta`, and
`modelResponse/reasoning`. As in chat, a delta for a part ID that doesn't
exist, or whose kind doesn't match, does nothing.

```mermaid
sequenceDiagram
    autonumber
    participant C as Client
    participant H as Host
    participant M as Model endpoint

    C->>H: createModelResponse { channel: "ahp-model-response:/r1", provider, model, messages }
    C->>H: subscribe { channel: "ahp-model-response:/r1" }
    H-->>C: {}
    H-->>C: { snapshot: { state: { parts: [], lifecycle: { status: "running" } } } }
    H->>M: model call (host credentials)
    M-->>H: streamed output
    H-->>C: action modelResponse/part (markdown, id "p1")
    H-->>C: action modelResponse/delta ("p1", more text)
    H-->>C: action modelResponse/lifecycleChanged { status: "completed", reason: "endTurn", usage }
    C->>H: unsubscribe { channel: "ahp-model-response:/r1" }
    Note over H: response released
```

## Continuation

Some providers need state from a response to continue the conversation, such
as signed or encrypted reasoning, or signatures on tool calls. The host returns
it as `continuation`, an opaque string, when the response completes. The client
sends it back as `continuation` on the assistant message that it builds from
the response's parts.

- It's opaque to clients. Clients treat it like the conversation's content,
  because it can encode the model's reasoning.
- It's valid only for the same provider, model, principal, and `requester`,
  and only while the content of the assistant message's parts is unchanged. A
  host SHOULD bind it to those, so it can tell, and ignores a continuation it
  can't use.
- Without a valid continuation, the host uses portable history.
- A client whose own API can't carry it may keep it itself and add it back
  when the assistant message returns in history. The client keeps each
  continuation scoped to the provider, model, and requester of the response it
  came from, adds it back only when exactly one kept response within that scope
  has the assistant message's parts (comparing their kinds and content and
  ignoring `id`, `startedAt`, and `duration`), limits how many it keeps, and
  drops them with the conversation's other content.

## Failures

Problems with the call itself fail `createModelResponse`. Once it succeeds,
failures are reported in state: the lifecycle becomes `failed`, with an
`ErrorInfo`. Its `errorCode` is set when an AHP code applies, and its
`errorType` is one of these well-known values when one fits. They're
well-known for every `ErrorInfo`, not only for model responses, so a turn's
error can use them too:

| `errorType` | Meaning | What a client does |
|---|---|---|
| `rateLimited` | The host or the provider is over a rate or capacity limit. | Retries later, with backoff. |
| `quotaExceeded` | The account's quota for the model is used up. | Doesn't retry until the user acts. |
| `timeout` | The host's time limit for a response passed. | May retry. |
| `invalidToolCall` | The model called a tool that isn't in `tools`, or with arguments that aren't a JSON object. | May retry. |

A host over its limit for running responses MAY queue a call, with its
lifecycle `running` until it starts, or fail it with `rateLimited`.

When the failure's `errorCode` is set, the client recovers as it would for a
turn, then creates a new model response:

- **`AuthRequired`**, when a credential expired during the call. `ErrorInfo`
  doesn't carry the resources, so the client reads them from the agent's
  `protectedResources` and delivers a token with `authenticate`.
- **`ModelSourceUnavailable`.** The client waits until the source's state in
  `RootState.modelSources` is `ready` again.

## Lifecycle of the Channel

- **Ordered admission.** When the host receives `createModelResponse`, it
  reserves the URI before any other work, and handles each later `subscribe` or
  `unsubscribe` for that URI on the same connection in order against that
  reservation. The model call starts only once the creating connection's
  subscription is in place. A `subscribe` that arrives while the host is still
  validating waits for the result, and fails if the creation fails.
- **Cancellation.** The client cancels a response by sending `unsubscribe`,
  before or after subscribing. An `unsubscribe` before the subscription
  releases the reservation, and the model call never starts;
  `createModelResponse` still returns its own result. After an `unsubscribe`,
  the host stops the model call, discards any output that arrives later, and
  never restarts it. Stopping the upstream call is best effort, and tokens
  already generated may still be billed.
- **Release.** The host releases a model response when its client
  unsubscribes, or when the client doesn't subscribe within a time the host
  chooses. A completed or failed response keeps its state until the client
  unsubscribes.
- **Connection loss.** A model response doesn't survive the loss of its
  connection, as with a [TCP channel](/specification/tcp-channel). The host
  stops the model call and releases it. A client MUST NOT include model
  response channels in `reconnect`. If it does, the host lists them in
  `missing` in a replay result, and leaves them out of a snapshot result.
- **Host restart.** Model responses are never persisted, so a restart releases
  them.

## Host Rules

- **Negotiated version.** A client sends `createModelResponse` only on a
  connection that negotiated the protocol version that introduces model
  responses, currently the development version 1.2.0. A host rejects it on a
  connection that negotiated an older version with `MethodNotFound`, because it
  doesn't send that version the `modelResponse/*` actions, so the response
  would never reach the client. Root state is shared, so such a client still
  sees `modelResponses` on models, and checks its negotiated version before
  using it. How clients offer newer versions is tracked in
  [#756](https://github.com/microsoft/agent-host-protocol/issues/756).
- **Output limit.** `maxOutputTokens` is a hint. A host SHOULD pass it to the
  model, MAY enforce it by its own count when the provider takes no limit, and
  MAY ignore it when it can't do either. A caller with a deadline doesn't rely
  on it: it unsubscribes when the deadline passes. When an output limit stops
  the model, the response completes with `maxOutputTokens`.
- **No additions.** The host sends the model the client's messages, tools, and
  options. It adds no system prompt, tools, customizations, files, or memory of
  its own, and it doesn't run tools. It MAY translate the call into the
  provider's format. Policy can reject or filter a call, for example with a
  content filter, but never adds to it or changes its tools.
- **The named model only.** The host runs the model that `model.id` names, with
  `model.config`, and never another. If the model's source becomes
  unavailable, the call fails with `ModelSourceUnavailable`. When a client
  removes the source or revokes its credential, the host fails running
  responses that use it, as it does turns.
- **Private channel.** Only the creating connection can subscribe to its model
  response, and only that connection's `unsubscribe` cancels it. A host MUST
  reject a `subscribe` from any other connection. Knowing the URI or the
  `clientId` gives no access.
- **Nothing kept.** A model response creates no session or chat, and doesn't
  appear in `listSessions`, root state, or any other list. It changes no other
  channel's state, except that the host may update a model source's status
  when a call finds it unavailable, as a turn would. Once the host releases the
  channel, it keeps none of the call's messages, parts, or continuation,
  including in replay buffers. It MAY keep records without that content, such
  as the model, `requester`, usage, and timing, for attribution.
  Logs and telemetry treat the content as the host treats chat content.
- **Same credentials as a turn.** The host uses the credentials it would use for
  a turn by the same client on the same model. When it restricts model sources
  by principal, it applies the same restriction. A relay that carries each
  client's own sign-in uses the requesting client's.
- **Authorized separately.** The host decides which connections or principals
  may run model responses, on which models and sources. Permission to start
  turns doesn't imply it, because a model response runs any prompt with the
  model's credentials, outside any session. A host that limits a client to
  particular sessions, for example, SHOULD NOT let it run model responses
  unless its policy says so. A host refuses with `PermissionDenied`.
- **What `requester` does.** The client asserts it, and the host can't verify
  it, like `clientInfo`. It never changes what the model receives. A host uses
  it only to:
  - scope a continuation to the requester it was issued for (see
    [Continuation](#continuation));
  - apply per-requester policy, such as rate limits, or refuse a requester with
    `PermissionDenied`;
  - attribute usage in its records, logs, and telemetry.

  It grants no access and doesn't identify who pays, and clients don't have to
  show it. Consent stays with the client: it asks the user before an extension
  or MCP server uses a model, as it would for any model access.
- **Limits.** A host SHOULD limit the size of a call and of its output, the
  number of running and of retained model responses for each client, how long
  one runs, and how long it waits for a subscription.
- **Execution is the host's choice.** A host MAY call the provider directly, or
  run the call inside its agent runtime, as long as the rules above hold.
