/**
 * Roundtrip tests for {@link AhpClient} driven by {@link InMemoryTransport}.
 *
 * These mirror the spirit of the Rust `crates/ahp/tests/client_roundtrip.rs`
 * integration test: assemble a typed request from the client side, parse it
 * on the test side, send back a typed response, and assert the client
 * resolves with the right value.
 */

import test from 'node:test';
import assert from 'node:assert/strict';

import {
  AhpClient,
  AhpStateMirror,
  ClientClosedError,
  InMemoryTransport,
  RpcError,
  RpcTimeoutError,
  type AhpTransport,
  type SubscriptionEvent,
} from '../src/client/index.js';
import type {
  JsonRpcNotification,
  JsonRpcRequest,
} from '../src/types/common/messages.js';
import type {
  ActionEnvelope,
  StateAction,
} from '../src/types/common/actions.js';
import { ActionType } from '../src/types/common/actions.js';
import { ContentEncoding } from '../src/types/common/commands.js';
import { CompletionItemKind } from '../src/types/channels-session/commands.js';
import type {
  DispatchActionParams,
  InitializeParams,
  InitializeResult,
  SubscribeParams,
  SubscribeResult,
  UnsubscribeParams,
} from '../src/types/common/commands.js';
import { JsonRpcErrorCodes } from '../src/types/common/errors.js';
import { AutomationOperation, type AutomationEntry } from '../src/types/channels-automation/state.js';
import type { AnnotationsState } from '../src/types/channels-annotations/state.js';
import { MessageKind, ResponsePartKind, type ChatState } from '../src/types/channels-chat/state.js';
import { ResourceChangeType, type ResourceWatchState } from '../src/types/channels-resource-watch/state.js';
import { SessionLifecycle, SessionStatus } from '../src/types/channels-session/state.js';
import type { CanvasState } from '../src/types/channels-canvas/state.js';
import { SearchCompletionReason, SearchLifecycleStatus, SearchTargetKind, type SearchState } from '../src/types/channels-search/state.js';
import { ModelResponseLifecycleStatus, ModelStopReason, type ModelResponseState } from '../src/types/channels-model-response/state.js';
import type { Snapshot } from '../src/types/common/state.js';

const ROOT = 'ahp-root://' as const;
const AUTOMATIONS = 'ahp-automations://' as const;

async function readRequest(server: AhpTransport): Promise<JsonRpcRequest> {
  const frame = await server.recv();
  assert.ok(frame, 'expected a frame');
  assert.equal(frame.kind, 'text');
  if (frame.kind !== 'text') throw new Error('unreachable');
  const msg = JSON.parse(frame.text) as JsonRpcRequest;
  return msg;
}

async function readNotification(server: AhpTransport): Promise<JsonRpcNotification> {
  const frame = await server.recv();
  assert.ok(frame, 'expected a frame');
  assert.equal(frame.kind, 'text');
  if (frame.kind !== 'text') throw new Error('unreachable');
  return JSON.parse(frame.text) as JsonRpcNotification;
}

function reply(server: AhpTransport, id: number, result: unknown): void {
  server.send(JSON.stringify({ jsonrpc: '2.0', id, result }));
}

function replyError(server: AhpTransport, id: number, code: number, message: string, data?: unknown): void {
  const error = data !== undefined ? { code, message, data } : { code, message };
  server.send(JSON.stringify({ jsonrpc: '2.0', id, error }));
}

function pushNotification(server: AhpTransport, method: string, params: unknown): void {
  server.send(JSON.stringify({ jsonrpc: '2.0', method, params }));
}

test('initialize round-trip', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.connect();

  const initPromise = client.initialize({
    clientId: 'demo',
    protocolVersions: ['0.2.0'],
    initialSubscriptions: [ROOT],
  });

  const req = await readRequest(s);
  assert.equal(req.method, 'initialize');
  const params = req.params as InitializeParams;
  assert.equal(params.channel, ROOT);
  assert.equal(params.clientId, 'demo');
  assert.deepEqual(params.protocolVersions, ['0.2.0']);
  assert.deepEqual(params.initialSubscriptions, [ROOT]);

  const result: InitializeResult = {
    channel: ROOT,
    protocolVersion: '0.2.0',
    snapshots: [],
  };
  reply(s, req.id, result);

  const got = await initPromise;
  assert.equal(got.protocolVersion, '0.2.0');

  await client.shutdown();
});

test('subscribe attaches before sending the request and fans out an action', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.connect();

  const subPromise = client.subscribe('ahp-session:/s1', {
    delivery: { maxLatencyMs: 100 },
    view: { turns: 30 },
  });

  const req = await readRequest(s);
  assert.equal(req.method, 'subscribe');
  assert.equal((req.params as SubscribeParams).channel, 'ahp-session:/s1');
  assert.deepEqual((req.params as SubscribeParams).delivery, { maxLatencyMs: 100 });
  assert.deepEqual((req.params as SubscribeParams).view, { turns: 30 });

  const result: SubscribeResult = {
    channel: 'ahp-session:/s1',
    snapshot: {
      resource: 'ahp-session:/s1',
      state: {} as unknown as SubscribeResult['snapshot']['state'],
      fromSeq: 0,
    },
  };
  reply(s, req.id, result);

  const { subscription } = await subPromise;

  // Push an action notification and verify the subscription sees it.
  const env: ActionEnvelope = {
    channel: 'ahp-session:/s1',
    serverSeq: 7,
    action: { type: ActionType.SessionTitleChanged, title: 'hello' } as unknown as StateAction,
    origin: null,
  };
  pushNotification(s, 'action', env);

  const next = await subscription.next();
  assert.equal(next.done, false);
  assert.ok(next.value);
  const event = next.value as SubscriptionEvent;
  assert.equal(event.type, 'action');
  if (event.type !== 'action') throw new Error('unreachable');
  assert.equal(event.params.serverSeq, 7);

  await client.shutdown();
});

test('state mirror ignores rejected action envelopes', () => {
  const mirror = new AhpStateMirror();
  const resource = 'ahp-session:/s1';
  mirror.applySnapshot({
    resource,
    state: {
      provider: 'test', title: 'Old', status: SessionStatus.Idle,
      lifecycle: SessionLifecycle.Ready, activeClients: [], chats: [],
    },
    fromSeq: 0,
  });
  const initial = mirror.getSession(resource);
  const envelope: ActionEnvelope = {
    channel: resource,
    action: { type: ActionType.SessionTitleChanged, title: 'New' },
    serverSeq: 1,
    origin: { clientId: 'test', clientSeq: 1 },
  };

  for (const rejectionReason of ['not allowed', '']) {
    mirror.apply({ ...envelope, rejectionReason });
    assert.equal(mirror.getSession(resource), initial);
  }

  mirror.apply({ ...envelope, serverSeq: 2 });
  assert.equal(mirror.getSession(resource)?.title, 'New');
});

test('state mirror replaces and clears live canvas sources', () => {
  const mirror = new AhpStateMirror();
  const resource = 'ahp-canvas:/preview';
  const initial: CanvasState = {
    instanceId: 'preview',
    extensionId: 'project:preview',
    canvasId: 'preview',
    uri: 'https://example.test/old',
  };
  mirror.applySnapshot({ resource, state: initial, fromSeq: 1 });
  const replacement: CanvasState = { ...initial, uri: 'https://example.test/new' };
  mirror.apply({
    channel: resource,
    serverSeq: 2,
    origin: undefined,
    action: { type: ActionType.CanvasStateChanged, canvas: replacement },
  });
  const replaced = mirror.getCanvas(resource);
  const unavailable: CanvasState = {
    instanceId: 'preview',
    extensionId: 'project:preview',
    canvasId: 'preview',
    status: 'Reconnecting',
  };
  mirror.apply({
    channel: resource,
    serverSeq: 3,
    origin: undefined,
    action: { type: ActionType.CanvasStateChanged, canvas: unavailable },
  });
  assert.deepEqual({ replaced, unavailable: mirror.canvases.get(resource) }, {
    replaced: replacement,
    unavailable,
  });
});

test('state mirror reduces search actions on search channels', () => {
  const mirror = new AhpStateMirror();
  const resource = 'ahp-search:/s1';
  const initial: SearchState = {
    query: { text: 'parseConfig', targets: [{ kind: SearchTargetKind.Sessions }] },
    results: [],
    lifecycle: { status: SearchLifecycleStatus.Pending },
  };
  mirror.applySnapshot({ resource, state: initial, fromSeq: 1 });
  mirror.apply({
    channel: resource,
    serverSeq: 2,
    origin: undefined,
    action: {
      type: ActionType.SearchLifecycleChanged,
      lifecycle: { status: SearchLifecycleStatus.Completed, reason: SearchCompletionReason.Exhausted },
    },
  });
  assert.deepEqual(mirror.getSearch(resource), {
    ...initial,
    lifecycle: { status: SearchLifecycleStatus.Completed, reason: SearchCompletionReason.Exhausted },
  });
});

test('state mirror reduces model response actions on model response channels', () => {
  const mirror = new AhpStateMirror();
  const resource = 'ahp-model-response:/r1';
  const initial: ModelResponseState = {
    parts: [{ kind: ResponsePartKind.Markdown, id: 'p1', content: 'Hel' }],
    lifecycle: { status: ModelResponseLifecycleStatus.Running },
  };
  mirror.applySnapshot({ resource, state: initial, fromSeq: 1 });
  mirror.apply({
    channel: resource,
    serverSeq: 2,
    origin: undefined,
    action: { type: ActionType.ModelResponseDelta, partId: 'p1', content: 'lo' },
  });
  mirror.apply({
    channel: resource,
    serverSeq: 3,
    origin: undefined,
    action: {
      type: ActionType.ModelResponseLifecycleChanged,
      lifecycle: { status: ModelResponseLifecycleStatus.Completed, reason: ModelStopReason.EndTurn },
    },
  });
  assert.deepEqual(mirror.getModelResponse(resource), {
    parts: [{ kind: ResponsePartKind.Markdown, id: 'p1', content: 'Hello' }],
    lifecycle: { status: ModelResponseLifecycleStatus.Completed, reason: ModelStopReason.EndTurn },
  });
});

test('state mirror rejects a non-canvas snapshot on a canvas channel', () => {
  const mirror = new AhpStateMirror();
  assert.throws(() => mirror.applySnapshot({
    resource: 'ahp-canvas:/preview',
    state: { agents: [] },
    fromSeq: 1,
  }), /Invalid canvas snapshot/);
});

test('state mirror rejects a canvas snapshot with a malformed source field', () => {
  const mirror = new AhpStateMirror();
  const malformed: Snapshot = JSON.parse('{"resource":"ahp-canvas:/preview","state":{"instanceId":"preview","extensionId":"project:preview","canvasId":"preview","uri":42},"fromSeq":1}');
  assert.throws(() => mirror.applySnapshot(malformed), /Invalid canvas snapshot/);
});

test('state mirror applies automation catalogue snapshots and actions', () => {
  const mirror = new AhpStateMirror();
  const automation: AutomationEntry = {
    resource: 'ahp-automation:/a1',
    definition: {
      title: 'Daily triage',
      message: { text: 'Triage issues', origin: { kind: MessageKind.Automation } },
      session: {},
      enabled: true,
      triggers: [],
    },
    runs: [],
    operations: [AutomationOperation.Run],
    createdAt: '2026-08-01T00:00:00Z',
    modifiedAt: '2026-08-01T00:00:00Z',
  };

  mirror.applySnapshot({
    resource: AUTOMATIONS,
    state: { entries: [automation] },
    fromSeq: 0,
  });
  assert.equal(mirror.getAutomation(automation.resource)?.definition.title, 'Daily triage');

  const updated: AutomationEntry = {
    ...automation,
    definition: { ...automation.definition, title: 'Updated triage' },
    modifiedAt: '2026-08-02T00:00:00Z',
  };
  mirror.apply({
    channel: AUTOMATIONS,
    serverSeq: 1,
    action: { type: ActionType.AutomationSet, automation: updated } as StateAction,
    origin: null,
  });
  assert.equal(mirror.getAutomation(automation.resource)?.definition.title, 'Updated triage');

  mirror.apply({
    channel: AUTOMATIONS,
    serverSeq: 2,
    action: { type: ActionType.AutomationRemoved, resource: automation.resource } as StateAction,
    origin: null,
  });
  assert.equal(mirror.getAutomation(automation.resource), undefined);
});

test('state mirror tracks chat, annotations, and resource-watch snapshots and actions', () => {
  const mirror = new AhpStateMirror();

  const chatUri = 'ahp-chat:/c1';
  const initialChat: ChatState = {
    resource: chatUri,
    title: 'Initial chat',
    status: SessionStatus.Idle,
    modifiedAt: '2026-08-01T00:00:00Z',
    turns: [],
  };
  mirror.applySnapshot({ resource: chatUri, state: initialChat, fromSeq: 1 });
  assert.equal(mirror.getChat(chatUri)?.title, 'Initial chat');
  mirror.apply({
    channel: chatUri,
    serverSeq: 2,
    action: {
      type: ActionType.ChatTurnStarted,
      turnId: 't1',
      startedAt: '2026-08-01T00:01:00Z',
      message: { text: 'hello', origin: { kind: MessageKind.User } },
    } as StateAction,
    origin: null,
  });
  assert.equal(mirror.getChat(chatUri)?.activeTurn?.id, 't1');

  const annotationsUri = 'ahp-annotations:/s1';
  const initialAnnotations: AnnotationsState = { annotations: [] };
  mirror.applySnapshot({ resource: annotationsUri, state: initialAnnotations, fromSeq: 1 });
  mirror.apply({
    channel: annotationsUri,
    serverSeq: 2,
    action: {
      type: ActionType.AnnotationsSet,
      annotation: {
        id: 'a1',
        origin: { session: 'ahp-session:/s1', chat: chatUri },
        resource: 'file:///repo/main.ts',
        resolved: false,
        entries: [{ id: 'e1', text: 'Needs test' }],
      },
    } as StateAction,
    origin: null,
  });
  assert.equal(mirror.getAnnotations(annotationsUri)?.annotations.length, 1);
  assert.equal(mirror.getAnnotations(annotationsUri)?.annotations[0]?.id, 'a1');

  const watchUri = 'ahp-resource-watch:/w1';
  const initialWatch: ResourceWatchState = { root: 'file:///repo', recursive: true };
  mirror.applySnapshot({ resource: watchUri, state: initialWatch, fromSeq: 1 });
  mirror.apply({
    channel: watchUri,
    serverSeq: 2,
    action: {
      type: ActionType.ResourceWatchChanged,
      changes: [{ type: ResourceChangeType.Added, uri: 'file:///repo/new.ts' }],
    } as StateAction,
    origin: null,
  });
  assert.deepEqual(mirror.getResourceWatch(watchUri), initialWatch);
});

test('attachSubscription delivers events without a subscribe round-trip', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.connect();

  const sub = client.attachSubscription('ahp-session:/s2');

  const env: ActionEnvelope = {
    channel: 'ahp-session:/s2',
    serverSeq: 1,
    action: { type: ActionType.SessionTitleChanged, title: 'x' } as unknown as StateAction,
    origin: null,
  };
  pushNotification(s, 'action', env);

  const next = await sub.next();
  assert.equal(next.done, false);

  await client.shutdown();
});

test('multiple subscriptions on the same URI each see every event', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.connect();

  const subA = client.attachSubscription('ahp-session:/s3');
  const subB = client.attachSubscription('ahp-session:/s3');

  for (let i = 1; i <= 3; i++) {
    const env: ActionEnvelope = {
      channel: 'ahp-session:/s3',
      serverSeq: i,
      action: { type: ActionType.SessionTitleChanged, title: `t${i}` } as unknown as StateAction,
      origin: null,
    };
    pushNotification(s, 'action', env);
  }

  for (let i = 1; i <= 3; i++) {
    const a = await subA.next();
    const b = await subB.next();
    if (a.done || b.done) throw new Error('unexpected done');
    const ea = a.value;
    const eb = b.value;
    if (ea.type !== 'action' || eb.type !== 'action') throw new Error('unexpected event type');
    assert.equal(ea.params.serverSeq, i);
    assert.equal(eb.params.serverSeq, i);
  }

  await client.shutdown();
});

test('unsubscribe sends notification and terminates subscriptions', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.connect();

  const sub = client.attachSubscription('ahp-session:/s4');
  await client.unsubscribe('ahp-session:/s4');

  const note = await readNotification(s);
  assert.equal(note.method, 'unsubscribe');
  assert.equal((note.params as UnsubscribeParams).channel, 'ahp-session:/s4');

  const next = await sub.next();
  assert.equal(next.done, true);

  await client.shutdown();
});

test('dispatch produces a dispatchAction notification and increments clientSeq', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.connect();

  const action: StateAction = {
    type: ActionType.SessionTitleChanged,
    title: 'hi',
  } as unknown as StateAction;

  const h1 = client.dispatch('ahp-session:/s5', action);
  const h2 = client.dispatch('ahp-session:/s5', action);

  const note1 = await readNotification(s);
  const note2 = await readNotification(s);
  assert.equal(note1.method, 'dispatchAction');
  assert.equal(note2.method, 'dispatchAction');
  assert.equal((note1.params as DispatchActionParams).clientSeq, h1.clientSeq);
  assert.equal((note2.params as DispatchActionParams).clientSeq, h2.clientSeq);
  assert.equal(h2.clientSeq, h1.clientSeq + 1);

  // Explicit clientSeq advances the internal counter past it.
  const h3 = client.dispatch('ahp-session:/s5', action, 100);
  await readNotification(s);
  const h4 = client.dispatch('ahp-session:/s5', action);
  assert.equal(h3.clientSeq, 100);
  assert.equal(h4.clientSeq, 101);

  await client.shutdown();
});

test('JSON-RPC error responses surface as RpcError', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.connect();

  const promise = client.initialize({
    clientId: 'demo',
    protocolVersions: ['0.2.0'],
  });

  const req = await readRequest(s);
  replyError(s, req.id, JsonRpcErrorCodes.InvalidParams, 'bad', { reason: 'missing' });

  await assert.rejects(promise, (err: unknown) => {
    if (!(err instanceof RpcError)) return false;
    assert.equal(err.code, JsonRpcErrorCodes.InvalidParams);
    assert.equal(err.message, `RPC error ${JsonRpcErrorCodes.InvalidParams}: bad`);
    assert.deepEqual(err.data, { reason: 'missing' });
    return true;
  });

  await client.shutdown();
});

test('request timeout produces RpcTimeoutError, not RpcError', async () => {
  const [c] = InMemoryTransport.pair();
  const client = new AhpClient(c, { requestTimeoutMs: 25 });
  client.connect();

  const promise = client.initialize({
    clientId: 'demo',
    protocolVersions: ['0.2.0'],
  });

  await assert.rejects(promise, (err: unknown) => {
    assert.ok(err instanceof RpcTimeoutError);
    assert.equal((err as RpcTimeoutError).method, 'initialize');
    assert.equal((err as RpcTimeoutError).timeoutMs, 25);
    assert.ok(!(err instanceof RpcError));
    return true;
  });

  await client.shutdown();
});

test('shutdown rejects pending requests with ClientClosedError', async () => {
  const [c] = InMemoryTransport.pair();
  const client = new AhpClient(c, { requestTimeoutMs: 0 });
  client.connect();

  const promise = client.initialize({
    clientId: 'demo',
    protocolVersions: ['0.2.0'],
  });

  await client.shutdown();
  await assert.rejects(promise, (err: unknown) => err instanceof ClientClosedError);
});

test('inbound binary frame is decoded by the client', async () => {
  // Use a small mock transport so we can deliver a binary frame directly,
  // which the in-memory pair always converts to text.
  class BinaryFramePushTransport implements AhpTransport {
    private waiters: Array<(f: { kind: 'binary'; data: Uint8Array } | null) => void> = [];
    private queued: Array<{ kind: 'binary'; data: Uint8Array } | null> = [];
    private closed = false;
    send(): void {}
    recv(): Promise<{ kind: 'binary'; data: Uint8Array } | null> {
      if (this.queued.length > 0) return Promise.resolve(this.queued.shift()!);
      if (this.closed) return Promise.resolve(null);
      return new Promise(resolve => {
        this.waiters.push(resolve);
      });
    }
    close(): void {
      if (this.closed) return;
      this.closed = true;
      // Wake any parked recv() so the client's receive loop can exit.
      this.end();
    }
    push(data: Uint8Array): void {
      const frame = { kind: 'binary' as const, data };
      if (this.waiters.length > 0) this.waiters.shift()!(frame);
      else this.queued.push(frame);
    }
    end(): void {
      if (this.waiters.length > 0) this.waiters.shift()!(null);
      else this.queued.push(null);
    }
  }

  const transport = new BinaryFramePushTransport();
  const client = new AhpClient(transport);
  client.connect();
  const sub = client.attachSubscription('ahp-session:/sBin');

  const env: ActionEnvelope = {
    channel: 'ahp-session:/sBin',
    serverSeq: 42,
    action: { type: ActionType.SessionTitleChanged, title: 'binary' } as unknown as StateAction,
    origin: null,
  };
  const wire = JSON.stringify({ jsonrpc: '2.0', method: 'action', params: env });
  transport.push(new TextEncoder().encode(wire));

  const next = await sub.next();
  assert.equal(next.done, false);
  if (next.value.type !== 'action') throw new Error('unexpected event');
  assert.equal(next.value.params.serverSeq, 42);

  await client.shutdown();
});

test('server-initiated request without a handler is answered with MethodNotFound', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.connect();

  // Server sends a request to the client.
  s.send(JSON.stringify({
    jsonrpc: '2.0',
    id: 9001,
    method: 'resourceRequest',
    params: { channel: ROOT, resources: [] },
  }));

  const frame = await s.recv();
  assert.ok(frame);
  if (frame.kind !== 'text') throw new Error('expected text frame');
  const reply = JSON.parse(frame.text);
  assert.equal(reply.id, 9001);
  assert.equal(reply.error.code, JsonRpcErrorCodes.MethodNotFound);

  await client.shutdown();
});

test('server-initiated request with a handler returns the handler result', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.setServerRequestHandler(async (method, _params) => {
    if (method === 'resourceRequest') {
      return { granted: true } as unknown as Awaited<ReturnType<typeof client.request>>;
    }
    throw new Error('unexpected method');
  });
  client.connect();

  s.send(JSON.stringify({
    jsonrpc: '2.0',
    id: 9002,
    method: 'resourceRequest',
    params: { channel: ROOT, resources: [] },
  }));

  const frame = await s.recv();
  assert.ok(frame);
  if (frame.kind !== 'text') throw new Error('expected text frame');
  const reply = JSON.parse(frame.text);
  assert.equal(reply.id, 9002);
  assert.deepEqual(reply.result, { granted: true });

  await client.shutdown();
});

test('resourceRead convenience wrapper sends a typed request and resolves the result', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.connect();

  const readPromise = client.resourceRead({ uri: 'file:///workspace/hello.txt' });

  const req = await readRequest(s);
  assert.equal(req.method, 'resourceRead');
  // The wrapper fills in the root channel for the caller.
  assert.equal((req.params as { channel?: string }).channel, ROOT);
  assert.equal((req.params as { uri: string }).uri, 'file:///workspace/hello.txt');

  reply(s, req.id, { data: 'SGVsbG8=', encoding: 'base64', contentType: 'text/plain' });

  const got = await readPromise;
  assert.equal(got.data, 'SGVsbG8=');
  assert.equal(got.encoding, 'base64');

  await client.shutdown();
});

test('createResourceWatch wrapper returns the watch channel URI', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.connect();

  const watchPromise = client.createResourceWatch({
    uri: 'file:///workspace',
    recursive: true,
  });

  const req = await readRequest(s);
  assert.equal(req.method, 'createResourceWatch');
  assert.equal((req.params as { channel?: string }).channel, ROOT);
  assert.equal((req.params as { recursive?: boolean }).recursive, true);

  reply(s, req.id, { channel: 'ahp-resource-watch:/abc' });

  const got = await watchPromise;
  assert.equal(got.channel, 'ahp-resource-watch:/abc');

  await client.shutdown();
});

test('completions wrapper preserves the caller-supplied chat channel', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.connect();

  const completionsPromise = client.completions({
    channel: 'ahp-chat:/abc',
    kind: CompletionItemKind.UserMessage,
    text: 'look at @foo',
    offset: 12,
  });

  const req = await readRequest(s);
  assert.equal(req.method, 'completions');
  // Unlike the resource wrappers, the chat channel must be preserved.
  assert.equal((req.params as { channel?: string }).channel, 'ahp-chat:/abc');
  assert.equal((req.params as { kind?: string }).kind, 'userMessage');

  reply(s, req.id, { items: [] });

  const got = await completionsPromise;
  assert.deepEqual(got.items, []);

  await client.shutdown();
});

test('sessionConfigCompletions wrapper fills in the root channel', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.connect();

  const completionsPromise = client.sessionConfigCompletions({
    property: 'baseBranch',
    query: 'ma',
  });

  const req = await readRequest(s);
  assert.equal(req.method, 'sessionConfigCompletions');
  assert.equal((req.params as { channel?: string }).channel, ROOT);
  assert.equal((req.params as { property?: string }).property, 'baseBranch');
  assert.equal((req.params as { query?: string }).query, 'ma');

  reply(s, req.id, { items: [{ value: 'main', label: 'main' }] });

  const got = await completionsPromise;
  assert.equal(got.items[0]?.value, 'main');

  await client.shutdown();
});

test('setResourceRequestHandlers routes an inbound request to the typed handler', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.setResourceRequestHandlers({
    resourceRead: async params => {
      assert.equal(params.uri, 'virtual://client/thing');
      return { data: 'aGk=', encoding: ContentEncoding.Base64 };
    },
  });
  client.connect();

  s.send(JSON.stringify({
    jsonrpc: '2.0',
    id: 9101,
    method: 'resourceRead',
    params: { channel: ROOT, uri: 'virtual://client/thing' },
  }));

  const frame = await s.recv();
  assert.ok(frame);
  if (frame.kind !== 'text') throw new Error('expected text frame');
  const response = JSON.parse(frame.text);
  assert.equal(response.id, 9101);
  assert.deepEqual(response.result, { data: 'aGk=', encoding: 'base64' });

  await client.shutdown();
});

test('setResourceRequestHandlers answers unregistered methods with MethodNotFound', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  // Only resourceRead is registered; resourceWrite should fall through.
  client.setResourceRequestHandlers({
    resourceRead: async () => ({ data: '', encoding: ContentEncoding.Utf8 }),
  });
  client.connect();

  s.send(JSON.stringify({
    jsonrpc: '2.0',
    id: 9102,
    method: 'resourceWrite',
    params: { channel: ROOT, uri: 'file:///x', data: '', encoding: 'utf-8' },
  }));

  const frame = await s.recv();
  assert.ok(frame);
  if (frame.kind !== 'text') throw new Error('expected text frame');
  const response = JSON.parse(frame.text);
  assert.equal(response.id, 9102);
  assert.equal(response.error.code, JsonRpcErrorCodes.MethodNotFound);

  await client.shutdown();
});

test('post-shutdown operations throw ClientClosedError', async () => {
  const [c] = InMemoryTransport.pair();
  const client = new AhpClient(c, { requestTimeoutMs: 0 });
  client.connect();
  await client.shutdown();

  assert.throws(() => client.attachSubscription('ahp-session:/x'), (e: unknown) => e instanceof ClientClosedError);
  assert.throws(() => client.dispatch('ahp-session:/x', { type: ActionType.SessionTitleChanged, title: 'x' } as unknown as StateAction), (e: unknown) => e instanceof ClientClosedError);
  assert.throws(() => client.notify('dispatchAction', {
    channel: 'ahp-session:/x',
    clientSeq: 0,
    action: { type: ActionType.SessionTitleChanged, title: 'x' } as unknown as StateAction,
  }), (e: unknown) => e instanceof ClientClosedError);

  // unsubscribe is intentionally a no-op post-shutdown (no throw).
  await client.unsubscribe('ahp-session:/x');
});

test('connectionState transitions are observable via stateChanges()', async () => {
  const [c] = InMemoryTransport.pair();
  const client = new AhpClient(c, { requestTimeoutMs: 0 });
  const transitions: string[] = [];
  const changes = client.stateChanges();
  const drain = (async () => {
    for await (const s of changes) {
      transitions.push(s.status);
      if (s.status === 'closed') break;
    }
  })();

  client.connect();
  await client.shutdown();
  await drain;
  assert.deepEqual(transitions, ['connected', 'closing', 'closed']);
});

test('setResourceRequestHandlers ignores Object.prototype properties and returns MethodNotFound', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c);
  client.setResourceRequestHandlers({
    resourceRead: async () => ({ data: '', encoding: ContentEncoding.Utf8 }),
  });
  client.connect();

  s.send(JSON.stringify({
    jsonrpc: '2.0',
    id: 9103,
    method: 'toString',
    params: { channel: ROOT },
  }));

  const frame = await s.recv();
  assert.ok(frame);
  if (frame.kind !== 'text') throw new Error('expected text frame');
  const response = JSON.parse(frame.text);
  assert.equal(response.id, 9103);
  assert.equal(response.error.code, JsonRpcErrorCodes.MethodNotFound);

  await client.shutdown();
});

test('setResourceRequestHandlers dispatches class-instance and prototype-inherited handlers while rejecting unsupported methods', async () => {
  class BaseHandlers {
    protected readonly prefix = 'from-class:';
    async resourceRead(params: { uri: string }) {
      return { data: `${this.prefix}${params.uri}`, encoding: ContentEncoding.Utf8 };
    }
    helperMethod() {
      return { unexpected: true };
    }
  }
  class DerivedHandlers extends BaseHandlers {}

  // 1. Class-instance (and subclass-inherited) handler dispatches valid ServerCommandMap methods
  //    with `this` preserved, while rejecting Object.prototype & non-protocol methods.
  const [c1, s1] = InMemoryTransport.pair();
  const client1 = new AhpClient(c1);
  client1.setResourceRequestHandlers(new DerivedHandlers());
  client1.connect();

  s1.send(JSON.stringify({
    jsonrpc: '2.0',
    id: 9104,
    method: 'resourceRead',
    params: { channel: ROOT, uri: 'file:///demo.txt' },
  }));
  const okFrame = await s1.recv();
  assert.ok(okFrame && okFrame.kind === 'text');
  const okRes = JSON.parse(okFrame.text);
  assert.equal(okRes.id, 9104);
  assert.deepEqual(okRes.result, { data: 'from-class:file:///demo.txt', encoding: ContentEncoding.Utf8 });

  for (const [id, method] of [[9105, 'constructor'], [9106, 'toString'], [9107, 'helperMethod']] as const) {
    s1.send(JSON.stringify({ jsonrpc: '2.0', id, method, params: { channel: ROOT } }));
    const errFrame = await s1.recv();
    assert.ok(errFrame && errFrame.kind === 'text');
    const errRes = JSON.parse(errFrame.text);
    assert.equal(errRes.id, id);
    assert.equal(errRes.error.code, JsonRpcErrorCodes.MethodNotFound);
  }
  await client1.shutdown();

  // 2. Object.create()-inherited handler also dispatches valid methods and rejects unsupported ones.
  const protoHandlers = {
    async resourceRead(params: { uri: string }) {
      return { data: `from-proto:${params.uri}`, encoding: ContentEncoding.Utf8 };
    },
  };
  const [c2, s2] = InMemoryTransport.pair();
  const client2 = new AhpClient(c2);
  client2.setResourceRequestHandlers(Object.create(protoHandlers));
  client2.connect();

  s2.send(JSON.stringify({
    jsonrpc: '2.0',
    id: 9108,
    method: 'resourceRead',
    params: { channel: ROOT, uri: 'file:///proto.txt' },
  }));
  const protoOkFrame = await s2.recv();
  assert.ok(protoOkFrame && protoOkFrame.kind === 'text');
  const protoOkRes = JSON.parse(protoOkFrame.text);
  assert.equal(protoOkRes.id, 9108);
  assert.deepEqual(protoOkRes.result, { data: 'from-proto:file:///proto.txt', encoding: ContentEncoding.Utf8 });

  s2.send(JSON.stringify({
    jsonrpc: '2.0',
    id: 9109,
    method: 'resourceDelete',
    params: { channel: ROOT, uri: 'file:///proto.txt' },
  }));
  const protoErrFrame = await s2.recv();
  assert.ok(protoErrFrame && protoErrFrame.kind === 'text');
  const protoErrRes = JSON.parse(protoErrFrame.text);
  assert.equal(protoErrRes.id, 9109);
  assert.equal(protoErrRes.error.code, JsonRpcErrorCodes.MethodNotFound);

  await client2.shutdown();
});

test('connect() after shutdown() before ever connecting is a no-op', async () => {
  const [c] = InMemoryTransport.pair();
  const client = new AhpClient(c, { requestTimeoutMs: 0 });
  await client.shutdown();
  assert.equal(client.connectionState.status, 'closed');

  client.connect();
  assert.equal(client.connectionState.status, 'closed');
});

test('non-finite requestTimeoutMs disables the timeout instead of firing immediately', async () => {
  const [c, s] = InMemoryTransport.pair();
  const client = new AhpClient(c, { requestTimeoutMs: Number.POSITIVE_INFINITY });
  client.connect();

  const pingPromise = client.ping();
  const req = await readRequest(s);
  await new Promise(resolve => setTimeout(resolve, 25));
  reply(s, req.id, {});
  await pingPromise;

  await client.shutdown();
});
