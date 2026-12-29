/**
 * Tests for the `ext-model-responses` AHP extension: reducer semantics,
 * reserved `x-` extension namespace compliance, and wire-shape compatibility
 * with core AHP types.
 *
 * Run: npx tsx --test types/extensions/ext-model-responses/model-responses.test.ts
 */

import { strict as assert } from 'node:assert';
import { describe, it } from 'node:test';
import { ResponsePartKind, ToolResultContentType } from '../../channels-chat/state.js';
import type { AgentInfo, SessionModelInfo } from '../../channels-root/state.js';
import type { BaseParams } from '../../common/commands.js';
import {
  AGENT_UTILITY_MODEL_META_KEY,
  CREATE_MODEL_RESPONSE_METHOD,
  MODEL_IS_HIDDEN_META_KEY,
  MODEL_RESPONSE_CHANNEL_SCHEME,
  MODEL_RESPONSES_META_KEY,
  ModelInputPartKind,
  ModelMessageRole,
  ModelRequesterKind,
  ModelResponseActionType,
  ModelResponseErrorType,
  ModelResponseLifecycleStatus,
  ModelStopReason,
  ModelToolMode,
  modelResponseReducer,
  type CreateModelResponseParams,
  type ModelResponseAction,
  type ModelResponseCommandMap,
  type ModelResponsesAgentMeta,
  type ModelResponsesModelMeta,
  type ModelResponseState,
} from './index.js';

function applyActions(initial: ModelResponseState, actions: readonly ModelResponseAction[], log?: (msg: string) => void): ModelResponseState {
  let state = initial;
  for (const action of actions) {
    state = modelResponseReducer(state, action, log);
  }
  return state;
}

describe('ext-model-responses namespace compliance', () => {
  it('uses the reserved x- extension prefix for all wire names and metadata keys', () => {
    const extensionNames = [
      MODEL_RESPONSE_CHANNEL_SCHEME,
      CREATE_MODEL_RESPONSE_METHOD,
      MODEL_RESPONSES_META_KEY,
      MODEL_IS_HIDDEN_META_KEY,
      AGENT_UTILITY_MODEL_META_KEY,
      ModelResponseActionType.Part,
      ModelResponseActionType.Delta,
      ModelResponseActionType.Reasoning,
      ModelResponseActionType.LifecycleChanged,
    ];

    for (const name of extensionNames) {
      assert.ok(name.startsWith('x-'), `Expected extension identifier "${name}" to start with "x-"`);
    }
  });
});

describe('ext-model-responses reducer', () => {
  it('appends markdown, reasoning, and tool call parts in order', () => {
    const initial: ModelResponseState = {
      parts: [],
      lifecycle: { status: ModelResponseLifecycleStatus.Running },
    };

    const next = applyActions(initial, [
      {
        type: ModelResponseActionType.Part,
        part: {
          kind: ResponsePartKind.Reasoning,
          id: 'r1',
          content: '',
          startedAt: '2026-12-03T10:00:00.000Z',
        },
      },
      {
        type: ModelResponseActionType.Part,
        part: {
          kind: ResponsePartKind.Markdown,
          id: 'p1',
          content: 'Checking',
        },
      },
      {
        type: ModelResponseActionType.Part,
        part: {
          kind: ResponsePartKind.ToolCall,
          toolCall: {
            toolCallId: 'tc1',
            toolName: 'get_weather',
            input: { city: 'Seattle', units: 'metric' },
          },
        },
      },
    ]);

    assert.deepStrictEqual(next, {
      parts: [
        {
          kind: ResponsePartKind.Reasoning,
          id: 'r1',
          content: '',
          startedAt: '2026-12-03T10:00:00.000Z',
        },
        {
          kind: ResponsePartKind.Markdown,
          id: 'p1',
          content: 'Checking',
        },
        {
          kind: ResponsePartKind.ToolCall,
          toolCall: {
            toolCallId: 'tc1',
            toolName: 'get_weather',
            input: { city: 'Seattle', units: 'metric' },
          },
        },
      ],
      lifecycle: { status: ModelResponseLifecycleStatus.Running },
    });
  });

  it('streams interleaved markdown and reasoning parts by ID and records timing', () => {
    const initial: ModelResponseState = {
      parts: [
        { kind: ResponsePartKind.Reasoning, id: 'r1', content: '' },
        { kind: ResponsePartKind.Markdown, id: 'p1', content: 'Hel' },
        { kind: ResponsePartKind.Reasoning, id: 'r2', content: 'Second' },
      ],
      lifecycle: { status: ModelResponseLifecycleStatus.Running },
    };

    const next = applyActions(initial, [
      { type: ModelResponseActionType.Delta, partId: 'p1', content: 'lo' },
      { type: ModelResponseActionType.Reasoning, partId: 'r1', content: 'Think', startedAt: '2026-12-03T10:00:00.000Z' },
      { type: ModelResponseActionType.Reasoning, partId: 'r1', content: 'ing' },
      { type: ModelResponseActionType.Delta, partId: 'p1', content: '!' },
      { type: ModelResponseActionType.Reasoning, partId: 'r1', content: '', duration: 1200 },
      { type: ModelResponseActionType.Reasoning, partId: 'r2', content: ' pass', duration: 0 },
    ]);

    assert.deepStrictEqual(next, {
      parts: [
        {
          kind: ResponsePartKind.Reasoning,
          id: 'r1',
          content: 'Thinking',
          startedAt: '2026-12-03T10:00:00.000Z',
          duration: 1200,
        },
        { kind: ResponsePartKind.Markdown, id: 'p1', content: 'Hello!' },
        { kind: ResponsePartKind.Reasoning, id: 'r2', content: 'Second pass', duration: 0 },
      ],
      lifecycle: { status: ModelResponseLifecycleStatus.Running },
    });
  });

  it('ignores deltas targeting unknown part IDs or mismatched part kinds', () => {
    const initial: ModelResponseState = {
      parts: [
        { kind: ResponsePartKind.Markdown, id: 'p1', content: 'Answer' },
        { kind: ResponsePartKind.Reasoning, id: 'r1', content: 'Thought' },
        {
          kind: ResponsePartKind.ToolCall,
          toolCall: { toolCallId: 'tc1', toolName: 'get_weather', input: { city: 'Seattle' } },
        },
      ],
      lifecycle: { status: ModelResponseLifecycleStatus.Running },
    };

    const next = applyActions(initial, [
      { type: ModelResponseActionType.Delta, partId: 'missing', content: 'x' },
      { type: ModelResponseActionType.Delta, partId: 'r1', content: 'x' },
      { type: ModelResponseActionType.Delta, partId: 'tc1', content: 'x' },
      { type: ModelResponseActionType.Reasoning, partId: 'missing', content: 'x' },
      { type: ModelResponseActionType.Reasoning, partId: 'p1', content: 'x', duration: 5 },
      { type: ModelResponseActionType.Reasoning, partId: 'tc1', content: 'x' },
    ]);

    assert.strictEqual(next, initial);
  });

  it('completes a response with stop reason, usage, and continuation', () => {
    const initial: ModelResponseState = {
      parts: [
        {
          kind: ResponsePartKind.ToolCall,
          toolCall: { toolCallId: 'tc1', toolName: 'get_weather', input: { city: 'Seattle' } },
        },
      ],
      lifecycle: { status: ModelResponseLifecycleStatus.Running },
    };

    const next = applyActions(initial, [
      {
        type: ModelResponseActionType.LifecycleChanged,
        lifecycle: {
          status: ModelResponseLifecycleStatus.Completed,
          reason: ModelStopReason.ToolCalls,
          usage: { inputTokens: 412, outputTokens: 38, model: 'small-model' },
          continuation: 'opaque-provider-state',
        },
      },
    ]);

    assert.deepStrictEqual(next, {
      parts: initial.parts,
      lifecycle: {
        status: ModelResponseLifecycleStatus.Completed,
        reason: ModelStopReason.ToolCalls,
        usage: { inputTokens: 412, outputTokens: 38, model: 'small-model' },
        continuation: 'opaque-provider-state',
      },
    });
  });

  it('ignores streaming actions once completed', () => {
    const initial: ModelResponseState = {
      parts: [
        { kind: ResponsePartKind.Markdown, id: 'p1', content: 'Done' },
        { kind: ResponsePartKind.Reasoning, id: 'r1', content: 'Why' },
      ],
      lifecycle: { status: ModelResponseLifecycleStatus.Completed, reason: ModelStopReason.EndTurn },
    };

    const next = applyActions(initial, [
      { type: ModelResponseActionType.Part, part: { kind: ResponsePartKind.Markdown, id: 'p2', content: 'Late' } },
      { type: ModelResponseActionType.Delta, partId: 'p1', content: ' late' },
      { type: ModelResponseActionType.Reasoning, partId: 'r1', content: ' late', duration: 10 },
    ]);

    assert.strictEqual(next, initial);
  });

  it('keeps prior parts on failure and ignores later streaming actions', () => {
    const initial: ModelResponseState = {
      parts: [{ kind: ResponsePartKind.Markdown, id: 'p1', content: 'Partial' }],
      lifecycle: { status: ModelResponseLifecycleStatus.Running },
    };

    const failed = applyActions(initial, [
      {
        type: ModelResponseActionType.LifecycleChanged,
        lifecycle: {
          status: ModelResponseLifecycleStatus.Failed,
          error: { errorType: ModelResponseErrorType.RateLimited, message: 'Too many requests' },
        },
      },
    ]);

    const afterLateStreaming = applyActions(failed, [
      { type: ModelResponseActionType.Delta, partId: 'p1', content: ' more' },
      { type: ModelResponseActionType.Part, part: { kind: ResponsePartKind.Markdown, id: 'p2', content: 'Late' } },
      { type: ModelResponseActionType.Reasoning, partId: 'p1', content: 'x' },
    ]);

    assert.strictEqual(afterLateStreaming, failed);
    assert.deepStrictEqual(failed.parts, initial.parts);
    assert.deepStrictEqual(failed.lifecycle, {
      status: ModelResponseLifecycleStatus.Failed,
      error: { errorType: 'rateLimited', message: 'Too many requests' },
    });
  });

  it('treats unknown action types as a no-op and notifies optional logger', () => {
    const initial: ModelResponseState = {
      parts: [{ kind: ResponsePartKind.Markdown, id: 'p1', content: 'Hi' }],
      lifecycle: { status: ModelResponseLifecycleStatus.Running },
    };
    const logged: string[] = [];

    const unknownAction = { type: 'x-modelResponse/nonExistentAction' } as unknown as ModelResponseAction;
    const next = modelResponseReducer(initial, unknownAction, msg => logged.push(msg));

    assert.strictEqual(next, initial);
    assert.equal(logged.length, 1);
  });
});

describe('ext-model-responses wire shapes', () => {
  it('supports multi-turn requests with tools, images, continuations, and _meta discovery', () => {
    const modelMeta: ModelResponsesModelMeta = {
      [MODEL_RESPONSES_META_KEY]: {},
      [MODEL_IS_HIDDEN_META_KEY]: true,
    };
    const agentMeta: ModelResponsesAgentMeta = {
      [AGENT_UTILITY_MODEL_META_KEY]: { id: 'small-model', config: { thinkingLevel: 'none' } },
    };

    const model: SessionModelInfo = {
      id: 'small-model',
      provider: 'copilot',
      name: 'Small',
      supportsVision: true,
      _meta: { ...modelMeta },
    };
    const agent: AgentInfo = {
      provider: 'copilot',
      displayName: 'Copilot',
      description: 'Test agent',
      models: [model],
      _meta: { ...agentMeta },
    };

    assert.ok(agent._meta?.[AGENT_UTILITY_MODEL_META_KEY]);
    assert.deepStrictEqual(model._meta?.[MODEL_RESPONSES_META_KEY], {});

    const params: CreateModelResponseParams = {
      channel: `${MODEL_RESPONSE_CHANNEL_SCHEME}:/r1`,
      provider: agent.provider,
      model: { id: model.id },
      messages: [
        {
          role: ModelMessageRole.System,
          parts: [{ kind: ModelInputPartKind.Text, text: 'Use tools to answer.' }],
        },
        {
          role: ModelMessageRole.User,
          parts: [
            { kind: ModelInputPartKind.Text, text: 'Describe this screenshot and search bugs.' },
            { kind: ModelInputPartKind.Data, data: 'aGVsbG8=', contentType: 'image/png' },
          ],
        },
        {
          role: ModelMessageRole.Assistant,
          parts: [
            { kind: ResponsePartKind.Reasoning, id: 'r1', content: 'Need to search issues.' },
            {
              kind: ResponsePartKind.ToolCall,
              toolCall: { toolCallId: 'call_1', toolName: 'search_issues', input: { query: 'label:bug' } },
            },
            {
              kind: ResponsePartKind.ToolCall,
              toolCall: { toolCallId: 'call_2', toolName: 'search_issues', input: { query: 'label:crash' } },
            },
          ],
          continuation: 'opaque-token',
        },
        {
          role: ModelMessageRole.User,
          parts: [
            {
              kind: ModelInputPartKind.ToolResult,
              toolCallId: 'call_1',
              content: [{ type: ToolResultContentType.Text, text: 'Found 2 issues' }],
            },
            {
              kind: ModelInputPartKind.ToolResult,
              toolCallId: 'call_2',
              content: [{ type: ToolResultContentType.Text, text: 'Rate limited' }],
              isError: true,
            },
          ],
        },
      ],
      tools: [
        {
          name: 'search_issues',
          description: 'Search issues',
          inputSchema: { type: 'object', properties: { query: { type: 'string' } }, required: ['query'] },
        },
      ],
      toolMode: ModelToolMode.Auto,
      maxOutputTokens: 256,
      requester: { kind: ModelRequesterKind.Extension, id: 'vscode.sample', displayName: 'Sample' },
    };

    // Compile-time check: params satisfies BaseParams and command map entry
    const baseParams: BaseParams = params;
    const commandEntry: ModelResponseCommandMap[typeof CREATE_MODEL_RESPONSE_METHOD] = {
      params,
      result: {},
    };
    assert.equal(baseParams.channel, 'x-model-response:/r1');
    assert.deepStrictEqual(commandEntry.result, {});
  });
});
