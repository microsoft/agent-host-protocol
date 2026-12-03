/**
 * Reducer unit tests — driven by JSON fixtures for cross-language parity.
 *
 * Fixture format: { description, reducer, initial, actions, expected }
 * Fixtures live in types/test-cases/reducers/*.json and can be consumed by
 * any language implementation to verify reducer parity.
 *
 * Tests that are inherently JS-specific (source-code parsing, identity checks)
 * remain as manual test cases below the fixture-driven tests.
 *
 * Run: npx tsx --test types/reducers.test.ts
 */

import { describe, it } from 'node:test';
import { strict as assert } from 'node:assert';
import { readFileSync, readdirSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

import {
  rootReducer,
  sessionReducer,
  chatReducer,
  canvasReducer,
  terminalReducer,
  changesetReducer,
  annotationsReducer,
  resourceWatchReducer,
  searchReducer,
  automationReducer,
  automationRunReducer,
  isClientDispatchable,
} from './reducers.js';
import { IS_CLIENT_DISPATCHABLE } from './action-origin.generated.js';
import { ActionType } from './actions.js';
import type { RootState, SessionState, ChatState, CanvasState, TerminalState, ChangesetState, AnnotationsState, ResourceWatchState, SearchState, AutomationState, AutomationRunState } from './state.js';
import {
  CustomizationType,
  McpServerStatus,
  SessionStatus,
  SessionLifecycle,
  TurnState,
  MessageKind,
  PendingMessageKind,
} from './state.js';

const root = resolve(dirname(fileURLToPath(import.meta.url)));

/**
 * Reads and concatenates every canonical per-channel source file matching
 * `baseName` (e.g. `actions.ts`) under `types/common/` and
 * `types/channels-*\/`. Used after the channel-organized refactor so the
 * parsing in this test sees the union of declarations split across channels.
 */
function readChannelSources(baseName: string): string {
  const dirs = [
    'common',
    'channels-root',
    'channels-session',
    'channels-chat',
    'channels-canvas',
    'channels-terminal',
    'channels-changeset',
    'channels-annotations',
    'channels-resource-watch',
    'channels-search',
    'channels-automation',
    'channels-automation-run',
  ];
  return dirs
    .map(dir => {
      const p = resolve(root, dir, baseName);
      try {
        return readFileSync(p, 'utf-8');
      } catch {
        return '';
      }
    })
    .join('\n');
}

// ─── Fixture Loading ─────────────────────────────────────────────────────────

type FixtureState = RootState | SessionState | ChatState | CanvasState | TerminalState | ChangesetState | AnnotationsState | ResourceWatchState | SearchState | AutomationState | AutomationRunState;

interface Fixture {
  description: string;
  reducer: 'root' | 'session' | 'chat' | 'canvas' | 'terminal' | 'changeset' | 'annotations' | 'resourceWatch' | 'search' | 'automation' | 'automationRun';
  initial: FixtureState;
  actions: unknown[];
  expected: FixtureState;
}

/**
 * Recursively replaces JSON `null` with `undefined` to match TypeScript
 * reducer output, which uses `undefined` for absent optional fields.
 */
function nullToUndefined<T>(value: T): T {
  if (value === null) return undefined as unknown as T;
  if (Array.isArray(value)) return value.map(nullToUndefined) as unknown as T;
  if (typeof value === 'object') {
    const result: Record<string, unknown> = {};
    for (const [k, v] of Object.entries(value as Record<string, unknown>)) {
      result[k] = nullToUndefined(v);
    }
    return result as T;
  }
  return value;
}

const fixtureDir = resolve(root, 'test-cases', 'reducers');
const fixtureFiles = readdirSync(fixtureDir).filter(f => f.endsWith('.json')).sort();

const fixtures: Fixture[] = fixtureFiles.map(f => {
  const raw = JSON.parse(readFileSync(resolve(fixtureDir, f), 'utf-8'));
  return nullToUndefined(raw) as Fixture;
});

// ─── Fixture-Driven Reducer Tests ────────────────────────────────────────────

describe('reducer fixtures', () => {
  for (const fixture of fixtures) {
    it(fixture.description, () => {
      let state = fixture.initial;
      for (const action of fixture.actions) {
        if (fixture.reducer === 'root') {
          state = rootReducer(state as RootState, action as any);
        } else if (fixture.reducer === 'chat') {
          state = chatReducer(state as ChatState, action as any);
        } else if (fixture.reducer === 'canvas') {
          state = canvasReducer(state as CanvasState, action as any);
        } else if (fixture.reducer === 'terminal') {
          state = terminalReducer(state as TerminalState, action as any);
        } else if (fixture.reducer === 'changeset') {
          state = changesetReducer(state as ChangesetState, action as any);
        } else if (fixture.reducer === 'annotations') {
          state = annotationsReducer(state as AnnotationsState, action as any);
        } else if (fixture.reducer === 'resourceWatch') {
          state = resourceWatchReducer(state as ResourceWatchState, action as any);
        } else if (fixture.reducer === 'search') {
          state = searchReducer(state as SearchState, action as any);
        } else if (fixture.reducer === 'automation') {
          state = automationReducer(state as AutomationState, action as any);
        } else if (fixture.reducer === 'automationRun') {
          state = automationRunReducer(state as AutomationRunState, action as any);
        } else {
          state = sessionReducer(state as SessionState, action as any);
        }
      }
      assert.deepStrictEqual(state, fixture.expected);
    });
  }
});

describe('session/customizationToggled identity', () => {
  const skill = {
    type: CustomizationType.Skill,
    id: 'mcp-skill',
    uri: 'mcp://server/skills/lint',
    name: 'lint',
    enabled: false,
  } as const;

  for (const children of [undefined, [], [skill]]) {
    for (const nested of [false, true]) {
      it(`preserves state for an unknown skill id with ${children?.length ?? 'absent'} MCP children (${nested ? 'nested' : 'top-level'})`, () => {
        const server = {
          type: CustomizationType.McpServer,
          id: 'server',
          uri: 'https://mcp.example/server',
          name: 'Server',
          state: { kind: McpServerStatus.Ready },
          ...(children ? { children } : {}),
        } as const;
        const state: SessionState = {
          provider: 'copilot',
          title: 'Test Session',
          status: SessionStatus.Idle,
          lifecycle: SessionLifecycle.Ready,
          activeClients: [],
          chats: [],
          customizations: [
            { type: CustomizationType.Plugin, id: 'unparsed', uri: 'file:///unparsed', name: 'Unparsed' },
            { type: CustomizationType.Plugin, id: 'empty', uri: 'file:///empty', name: 'Empty', children: [] },
            nested ? { type: CustomizationType.Plugin, id: 'plugin', uri: 'file:///plugin', name: 'Plugin', children: [server] } : server,
          ],
        };
        assert.strictEqual(sessionReducer(state, {
          type: ActionType.SessionCustomizationToggled,
          id: 'unknown',
          enablement: [],
        }), state);
      });
    }
  }
});

describe('pending message identity', () => {
  const message = { text: 'Pending', origin: { kind: MessageKind.User } } as const;
  const empty: ChatState = {
    resource: 'ahp-chat:/pending',
    title: 'Pending',
    status: SessionStatus.Idle,
    modifiedAt: '2026-10-14T00:00:00.000Z',
    turns: [],
  };
  const mixed: ChatState = {
    ...empty,
    steeringMessage: { id: 'legacy', message },
    queuedMessages: [
      { id: 'old', message },
      { id: 'q', kind: PendingMessageKind.Queued, message },
      { id: 's', kind: PendingMessageKind.Steering, message },
    ],
  };

  it('returns the original state for unknown IDs or mismatched effective kinds', () => {
    for (const state of [empty, { ...empty, queuedMessages: [] }, mixed]) {
      for (const [id, kind] of [
        ['unknown', PendingMessageKind.Queued],
        ['unknown', PendingMessageKind.Steering],
        ['legacy', PendingMessageKind.Queued],
        ['old', PendingMessageKind.Steering],
        ['q', PendingMessageKind.Steering],
        ['s', PendingMessageKind.Queued],
      ] as const) {
        assert.strictEqual(chatReducer(state, {
          type: ActionType.ChatPendingMessageRemoved,
          id,
          kind,
        }), state);
      }
    }
  });

  it('does not mutate the shared list when setting, reordering or removing entries', () => {
    const original = structuredClone(mixed);
    const updated = chatReducer(mixed, {
      type: ActionType.ChatPendingMessageSet,
      id: 'q',
      kind: PendingMessageKind.Steering,
      message: { ...message, text: 'Updated' },
    });
    const beforeReorder = structuredClone(updated);
    const reordered = chatReducer(updated, {
      type: ActionType.ChatQueuedMessagesReordered,
      order: ['s', 'q'],
    });
    const beforeRemoval = structuredClone(reordered);
    const removed = chatReducer(reordered, {
      type: ActionType.ChatPendingMessageRemoved,
      id: 'q',
      kind: PendingMessageKind.Steering,
    });
    assert.deepStrictEqual({
      original: mixed,
      beforeReorder: updated,
      beforeRemoval: reordered,
      remaining: removed.queuedMessages,
    }, {
      original,
      beforeReorder,
      beforeRemoval,
      remaining: [
        { id: 's', kind: PendingMessageKind.Steering, message },
        { id: 'old', message },
      ],
    });
  });
});

// ─── IS_CLIENT_DISPATCHABLE validation ───────────────────────────────────────
//
// These tests parse TypeScript source, so they must remain JS-only.

describe('IS_CLIENT_DISPATCHABLE', () => {
  it('matches @clientDispatchable annotations in actions.ts', () => {
    const source = readChannelSources('actions.ts');

    const jsdocInterfaceRe = /\/\*\*([\s\S]*?)\*\/\s*export\s+(?:interface|type)\s+(\w+)/g;
    const clientDispatchableTypes = new Set<string>();

    for (const match of source.matchAll(jsdocInterfaceRe)) {
      const [, jsdoc, name] = match;
      if (!name.endsWith('Action')) continue;

      const afterDecl = source.slice(match.index! + match[0].length);
      const typeMatch = afterDecl.match(/type:\s*ActionType\.(\w+)/);
      if (!typeMatch) continue;

      if (jsdoc.includes('@clientDispatchable')) {
        clientDispatchableTypes.add(typeMatch[1]);
      }
    }

    const enumValueRe = /(\w+)\s*=\s*'([^']+)'/g;
    const enumMap = new Map<string, string>();
    for (const match of source.matchAll(enumValueRe)) {
      enumMap.set(match[1], match[2]);
    }

    for (const [memberName, stringValue] of enumMap) {
      if (!(stringValue in IS_CLIENT_DISPATCHABLE)) continue;
      const expected = clientDispatchableTypes.has(memberName);
      const actual = IS_CLIENT_DISPATCHABLE[stringValue as keyof typeof IS_CLIENT_DISPATCHABLE];
      assert.equal(
        actual,
        expected,
        `IS_CLIENT_DISPATCHABLE['${stringValue}'] should be ${expected} (ActionType.${memberName})`,
      );
    }
  });

  it('covers every ActionType enum member', () => {
    const enumValueRe = /(\w+)\s*=\s*'([^']+)'/g;
    const allValues: string[] = [];
    for (const match of readChannelSources('actions.ts').matchAll(enumValueRe)) {
      allValues.push(match[2]);
    }

    const mapKeys = Object.keys(IS_CLIENT_DISPATCHABLE);
    const missing = allValues.filter(v => !mapKeys.includes(v));
    assert.deepStrictEqual(missing, [], `Missing from IS_CLIENT_DISPATCHABLE: ${missing.join(', ')}`);

    const extra = mapKeys.filter(v => !allValues.includes(v));
    assert.deepStrictEqual(extra, [], `Extra in IS_CLIENT_DISPATCHABLE: ${extra.join(', ')}`);
  });
});

// ─── Dispatch Validation ─────────────────────────────────────────────────────

describe('isClientDispatchable', () => {
  it('returns true for client-dispatchable actions', () => {
    const action = { type: ActionType.ChatTurnStarted, turnId: 't', startedAt: '2026-07-10T00:00:00.000Z', message: { text: 'Hello', origin: { kind: MessageKind.User } } } as const;
    assert.equal(isClientDispatchable(action), true);
  });

  it('returns false for server-only actions', () => {
    const action = { type: ActionType.SessionReady, session: 'x' } as const;
    assert.equal(isClientDispatchable(action), false);
  });
});

describe('chat read state scoping', () => {
  it('changes the default chat without changing its owning session or sibling chat', () => {
    const defaultChat: ChatState = {
      resource: 'ahp-chat:/default',
      title: 'Default Chat',
      status: SessionStatus.Idle,
      modifiedAt: '2026-10-02T00:00:00.000Z',
      turns: [],
    };
    const siblingChat: ChatState = {
      resource: 'ahp-chat:/sibling',
      title: 'Sibling Chat',
      status: SessionStatus.Idle,
      modifiedAt: '2026-10-02T00:00:00.000Z',
      turns: [],
    };
    const session: SessionState = {
      provider: 'copilot',
      title: 'Session',
      status: SessionStatus.Idle | SessionStatus.IsRead,
      lifecycle: SessionLifecycle.Ready,
      activeClients: [],
      chats: [defaultChat, siblingChat],
      defaultChat: defaultChat.resource,
    };

    const updatedDefaultChat = chatReducer(defaultChat, {
      type: ActionType.ChatIsReadChanged,
      isRead: true,
    });

    assert.deepStrictEqual({
      defaultChatStatus: updatedDefaultChat.status,
      owningSessionStatus: session.status,
      siblingChatStatus: siblingChat.status,
    }, {
      defaultChatStatus: SessionStatus.Idle | SessionStatus.IsRead,
      owningSessionStatus: SessionStatus.Idle | SessionStatus.IsRead,
      siblingChatStatus: SessionStatus.Idle,
    });
  });
});

// ─── Immutability Checks ─────────────────────────────────────────────────────
//
// Verifying that the reducer does not mutate the input state requires
// identity checks (===), which can't be expressed in JSON fixtures.

describe('reducer immutability', () => {
  it('rootReducer does not mutate original state', () => {
    const state: RootState = { agents: [] };
    const agents = [{ provider: 'x', displayName: 'X', description: 'x', models: [] }];
    rootReducer(state, { type: ActionType.RootAgentsChanged, agents });
    assert.deepStrictEqual(state.agents, []);
  });

  it('chatReducer does not mutate original turns array', () => {
    const turn1 = { id: 't1', message: { text: 'First', origin: { kind: MessageKind.User } }, responseParts: [], usage: undefined, state: TurnState.Complete };
    const turn2 = { id: 't2', message: { text: 'Second', origin: { kind: MessageKind.User } }, responseParts: [], usage: undefined, state: TurnState.Complete };
    const turn3 = { id: 't3', message: { text: 'Third', origin: { kind: MessageKind.User } }, responseParts: [], usage: undefined, state: TurnState.Complete };
    const state: ChatState = {
      summary: { resource: 'x', title: 'T', status: SessionStatus.Idle, modifiedAt: 1000 },
      turns: [turn1, turn2, turn3],
    };
    const original = [...state.turns];
    chatReducer(state, { type: ActionType.ChatTruncated, turnId: 't1' });
    assert.deepStrictEqual(state.turns, original);
  });
});

describe('chatReducer endTurn timestamp validation', () => {
  function makeActiveChat(startedAt: string): ChatState {
    return {
      resource: 'ahp-chat:/c1',
      title: 'Chat',
      status: SessionStatus.InProgress,
      modifiedAt: '2026-01-01T00:00:00.000Z',
      turns: [],
      activeTurn: {
        id: 't1',
        startedAt,
        message: { text: 'hello', origin: { kind: MessageKind.User } },
        responseParts: [],
      },
    };
  }

  it('completes the turn and preserves modifiedAt when duration is NaN or Infinity', () => {
    const state = makeActiveChat('2026-01-01T00:00:00.000Z');
    const nanNext = chatReducer(state, { type: ActionType.ChatTurnComplete, turnId: 't1', duration: Number.NaN });
    assert.equal(nanNext.activeTurn, undefined);
    assert.equal(nanNext.turns.length, 1);
    assert.equal(nanNext.status, SessionStatus.Idle);
    assert.equal(nanNext.modifiedAt, '2026-01-01T00:00:00.000Z');

    const infNext = chatReducer(state, {
      type: ActionType.ChatTurnCancelled,
      turnId: 't1',
      duration: Number.POSITIVE_INFINITY,
    });
    assert.equal(infNext.activeTurn, undefined);
    assert.equal(infNext.turns.length, 1);
    assert.equal(infNext.status, SessionStatus.Idle);
    assert.equal(infNext.modifiedAt, '2026-01-01T00:00:00.000Z');
  });

  it('completes the turn and preserves modifiedAt when startedAt + duration falls outside years 0001..9999', () => {
    const yearZero = makeActiveChat('0000-01-01T00:00:00.000Z');
    const yearZeroNext = chatReducer(yearZero, { type: ActionType.ChatTurnComplete, turnId: 't1', duration: 0 });
    assert.equal(yearZeroNext.activeTurn, undefined);
    assert.equal(yearZeroNext.turns.length, 1);
    assert.equal(yearZeroNext.status, SessionStatus.Idle);
    assert.equal(yearZeroNext.modifiedAt, '2026-01-01T00:00:00.000Z');

    const huge = makeActiveChat('2026-01-01T00:00:00.000Z');
    const hugeNext = chatReducer(huge, { type: ActionType.ChatTurnComplete, turnId: 't1', duration: 1e18 });
    assert.equal(hugeNext.activeTurn, undefined);
    assert.equal(hugeNext.turns.length, 1);
    assert.equal(hugeNext.status, SessionStatus.Idle);
    assert.equal(hugeNext.modifiedAt, '2026-01-01T00:00:00.000Z');
  });

  it('applies valid timestamps across [0001, 9999] and clamps finite negative duration to zero', () => {
    const state = makeActiveChat('2026-01-01T02:00:00+02:00');
    const next = chatReducer(state, {
      type: ActionType.ChatTurnComplete,
      turnId: 't1',
      duration: -250,
    });
    assert.equal(next.activeTurn, undefined);
    assert.equal(next.turns.length, 1);
    assert.equal(next.modifiedAt, '2026-01-01T00:00:00.000Z');
    assert.equal(next.status, SessionStatus.Idle);

    const minBound = chatReducer(makeActiveChat('0001-01-01T00:00:00.000Z'), {
      type: ActionType.ChatTurnComplete,
      turnId: 't1',
      duration: 0,
    });
    assert.equal(minBound.modifiedAt, '0001-01-01T00:00:00.000Z');

    const maxBound = chatReducer(makeActiveChat('9999-12-31T23:59:59.000Z'), {
      type: ActionType.ChatTurnComplete,
      turnId: 't1',
      duration: 999,
    });
    assert.equal(maxBound.modifiedAt, '9999-12-31T23:59:59.999Z');
  });
});
