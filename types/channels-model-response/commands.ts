/**
 * Model Response Channel Commands — `createModelResponse`.
 *
 * @module channels-model-response/commands
 */

import type { URI } from '../common/state.js';
import type { BaseParams } from '../common/commands.js';
import type { ModelSelection } from '../channels-root/state.js';
import type { ToolDefinition } from '../channels-session/state.js';
import type { ModelMessage } from './state.js';

/**
 * Whether the model may, must, or must not call a tool.
 *
 * @category Model Response Commands
 * @stability 1.0
 * @nonexhaustive
 */
export const enum ModelToolMode {
  /** The model decides whether to call a tool. */
  Auto = 'auto',
  /**
   * The model MUST call a tool. Needs at least one tool. A host that can't
   * make the model call a tool rejects this mode with `InvalidParams`, and
   * never treats it as `auto`.
   */
  Required = 'required',
  /** The model doesn't call tools, even though `tools` describes them. */
  None = 'none',
}

/**
 * Discriminant for {@link ModelRequester}.
 *
 * @category Model Response Commands
 * @stability 1.0
 * @nonexhaustive
 */
export const enum ModelRequesterKind {
  /** A feature of the client itself. */
  Client = 'client',
  /** An extension or plugin running in the client. */
  Extension = 'extension',
  /** An MCP server the client runs, asking for sampling. */
  McpServer = 'mcpServer',
}

/**
 * Who in the client asked for a model response.
 *
 * The client asserts it and the host can't verify it. It never changes what
 * the model receives. A host uses it only to scope a continuation, to apply
 * per-requester policy, and to attribute usage. It grants no access.
 *
 * @category Model Response Commands
 * @stability 1.0
 * @see {@link /specification/model-response-channel#host-rules | Model Response Channel: Host Rules}
 */
export interface ModelRequester {
  /** What kind of requester this is. */
  kind: ModelRequesterKind;
  /**
   * A stable identifier: the feature's name for `client`, the extension's ID
   * for `extension`, or the server's name for `mcpServer`.
   */
  id: string;
  /** Human-readable name. */
  displayName?: string;
}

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
 * an older version the `modelResponse/*` actions, so it rejects the command on
 * such a connection. Root state is shared, so a client on an older connection
 * still sees `modelResponses`, and checks its negotiated version first.
 *
 * @category Model Response Commands
 * @method createModelResponse
 * @direction Client → Server
 * @messageType Request
 * @version 1
 * @stability 1.0
 * @throws `InvalidParams` (`-32602`) if the params break a message or tool rule, the model isn't in the agent's `models` or has no `modelResponses`, `config` doesn't match the model's `configSchema`, the call sends images the model can't take, or `toolMode` is `required` and the host can't make the model call a tool.
 * @throws `MethodNotFound` (`-32601`) if the connection negotiated a protocol version older than 1.2.0, which introduces model responses.
 * @throws `ProviderNotFound` (`-32002`) if no agent has `provider`.
 * @throws `AuthRequired` (`-32007`) if the host has no credential for one of the agent's protected resources.
 * @throws `ModelSourceUnavailable` (`-32013`) if the model's registered source can't serve it now.
 * @throws `PermissionDenied` (`-32009`) if host policy refuses model responses to this connection, principal, or requester, or on this model or its source.
 * @throws `AlreadyExists` (`-32010`) if the channel URI is already in use.
 * @see {@link /specification/model-response-channel | Model Response Channel}
 * @example
 * ```jsonc
 * // Client → Server
 * { "jsonrpc": "2.0", "id": 51, "method": "createModelResponse",
 *   "params": {
 *     "channel": "ahp-model-response:/7d1e…",
 *     "provider": "copilot",
 *     "model": { "id": "small-model" },
 *     "messages": [
 *       { "role": "system", "parts": [{ "kind": "text", "text": "Write a short title." }] },
 *       { "role": "user", "parts": [{ "kind": "text", "text": "Refactor the config loader" }] }
 *     ],
 *     "maxOutputTokens": 32,
 *     "requester": { "kind": "client", "id": "chatTitles" }
 *   } }
 *
 * // Server → Client
 * { "jsonrpc": "2.0", "id": 51, "result": {} }
 * ```
 */
export interface CreateModelResponseParams extends BaseParams {
  /** The client-chosen URI for the new channel, for example `ahp-model-response:/<uuid>`. */
  channel: URI;
  /**
   * The agent provider whose model runs the call. A model response isn't tied
   * to a session, so this is any agent in {@link RootState.agents}.
   */
  provider: string;
  /** A model from the agent's `models`, and values for its `configSchema`. */
  model: ModelSelection;
  /**
   * The conversation, oldest first. It has at least one user message, and its
   * last message is a user message. Every message has at least one part.
   */
  messages: ModelMessage[];
  /** Tools the model may call. */
  tools?: ToolDefinition[];
  /** Whether the model may, must, or must not call a tool. Defaults to `auto`. */
  toolMode?: ModelToolMode;
  /**
   * A hint for the most tokens the model should generate. A host SHOULD pass
   * it to the model, and MAY apply a lower limit or enforce it by its own
   * count. A host that can't limit output MAY ignore it. A caller with a
   * deadline unsubscribes when it passes rather than relying on this.
   * @integer
   * @minimum 1
   */
  maxOutputTokens?: number;
  /**
   * Who in the client asked. It never changes what the model receives; see
   * the host rules for what the host does with it.
   *
   * @see {@link /specification/model-response-channel#host-rules | Model Response Channel: Host Rules}
   */
  requester?: ModelRequester;
}

/**
 * Result of the `createModelResponse` command.
 *
 * An empty object on success.
 *
 * @category Model Response Commands
 * @stability 1.0
 */
export interface CreateModelResponseResult {}
