# Model Responses Extension (`ext-model-responses`)

> **Status:** Implementation-defined AHP extension (`x-` namespace). This is **not** part of the core Agent Host Protocol specification and is not generated into the standard language clients under `clients/`.

## Why this exists

Clients like VS Code sometimes need to run a one-off, stateless model call through an agent host using the host's existing model catalog and credentials, without creating a session or chat turn — for example:

- Small utility requests (generating titles, summaries, or commit messages)
- Backing a client-side language model API (such as `vscode.lm`)
- Answering MCP sampling requests

Rather than overloading the chat channel or committing to a permanent core protocol channel while the shape is still evolving, this extension defines the contract under AHP's reserved `x-` extension namespace so willing peers can share TypeScript types and reducer logic today.

## Design and full rules

The design, the full rules for hosts and clients, and the case for adopting this into core are in the [model responses proposal](../../../docs/proposals/model-responses.md). Its Status section lists how this extension differs from the core shape it describes. One difference matters for hosts: `x-` action types aren't in the core version registry, so a host doesn't filter the `x-modelResponse/*` actions by negotiated protocol version.

## How it works

### 1. Discovery (via `_meta` on `ahp-root://`)

Peers advertise support through existing `_meta` maps on root-channel entries without altering core `RootState` schemas:

- **`SessionModelInfo._meta['x-modelResponses']`** (`{}`): presence means the host can run `x-createModelResponse` on this model, including tool calls. Image inputs additionally require `SessionModelInfo.supportsVision === true`.
- **`SessionModelInfo._meta['x-isHidden']`** (`boolean`, optional): advises clients to omit the model from user-facing pickers while still accepting it in requests (useful for small utility models).
- **`AgentInfo._meta['x-utilityModel']`** (`ModelSelection`, optional): recommends a model (and config) for small, fast utility requests. Advice only — the client always names the model explicitly.

Hosts that don't implement this extension omit these keys and reject `x-createModelResponse` with `MethodNotFound` (`-32601`).

### 2. Starting a call

The client picks a channel URI (`x-model-response:/<id>`) and sends `x-createModelResponse` along with `subscribe` for that URI (pipelining is allowed — the host reserves the URI in order and starts the upstream model call once subscribed):

- **`provider` / `model`**: any agent in `RootState.agents` and a model with `_meta['x-modelResponses']`.
- **`messages`**: full conversation history, oldest first (`system` messages first, ending with a `user` message; every message has at least one part).
- **`tools` / `toolMode`**: optional `ToolDefinition[]` and `auto` (default), `required`, or `none`. The host passes tools to the model and **never runs tools itself** — tool calls are returned in the response for the caller to execute and send back as `toolResult` parts in a follow-up call.
- **`maxOutputTokens`**: optional upper-bound hint.
- **`requester`**: optional client-asserted caller identity (`client`, `extension`, or `mcpServer`) used only for continuation scoping, per-requester policy/rate limits, and usage attribution — never sent to the model.

The host sends only what the client provided (no extra system prompt, customizations, files, or memory).

### 3. Streaming state

Subscribing yields a `ModelResponseState` (`{ parts, lifecycle }`, initially `parts: []` and `lifecycle: { status: 'running' }`). The host streams updates via four host-only actions:

- **`x-modelResponse/part`**: appends a markdown, reasoning, or complete tool-call part.
- **`x-modelResponse/delta`**: appends text to a markdown part by `partId`.
- **`x-modelResponse/reasoning`**: appends text and optional timing (`startedAt`, `duration`) to a reasoning part by `partId`.
- **`x-modelResponse/lifecycleChanged`**: transitions `lifecycle` to `completed` (`reason`, optional `usage` and opaque `continuation`) or `failed` (`error: ErrorInfo`).

Assistant text and reasoning parts reuse the chat channel's `MarkdownResponsePart` and `ReasoningResponsePart`, so clients can share streaming and rendering logic with chat. `completed` and `failed` are final; subsequent streaming actions are ignored by the reducer.

### 4. Continuations, cancellation, and failures

- **Continuations & part boundaries**: calls are stateless; clients resend full history without merging or splitting parts (preserving prompt-cache prefixes). If a completed response returns an opaque `continuation`, the client attaches it to that assistant message on subsequent calls, scoped strictly to the same `(provider, model, principal, requester)`.
- **Cancellation & release**: the channel is private to the creating connection and never persisted or reconnected. Sending `unsubscribe` cancels an in-flight call (best effort) and releases the channel.
- **Failures**: validation, auth, availability, or policy errors fail `x-createModelResponse` directly (`InvalidParams`, `ProviderNotFound`, `AuthRequired`, `ModelSourceUnavailable`, `PermissionDenied`, `AlreadyExists`). In-flight failures transition `lifecycle` to `failed` with `ErrorInfo` (well-known `errorType` values: `rateLimited`, `quotaExceeded`, `timeout`, `invalidToolCall`).

## Wire summary

| Kind | Identifier |
|---|---|
| Channel URI scheme | `x-model-response:` (e.g. `x-model-response:/<uuid>`) |
| Command (Client → Server) | `x-createModelResponse` |
| Actions (Server → Client) | `x-modelResponse/part`, `x-modelResponse/delta`, `x-modelResponse/reasoning`, `x-modelResponse/lifecycleChanged` |
| `SessionModelInfo._meta` keys | `x-modelResponses`, `x-isHidden` |
| `AgentInfo._meta` keys | `x-utilityModel` |

## Files

- [`state.ts`](./state.ts) — messages, parts, lifecycle, `ModelResponseState`, error types, and `_meta` discovery shapes
- [`actions.ts`](./actions.ts) — `ModelResponseActionType` and host-only streaming action interfaces
- [`commands.ts`](./commands.ts) — `x-createModelResponse` params, result, and command map fragment
- [`reducer.ts`](./reducer.ts) — pure `modelResponseReducer`
- [`index.ts`](./index.ts) — barrel export for consumers
- [`model-responses.test.ts`](./model-responses.test.ts) — unit tests covering reducer behavior, `x-` prefix compliance, and wire shapes
