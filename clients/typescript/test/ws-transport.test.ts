/**
 * Tests for {@link WebSocketTransport} close semantics.
 *
 * Uses a minimal in-process WebSocket mock so the test never touches a
 * real network. The mock implements the subset of the browser
 * `WebSocket` interface that `WebSocketTransport` consumes.
 */

import test from 'node:test';
import assert from 'node:assert/strict';

import { AhpClient, TransportError, type JsonRpcMessage } from '../src/client/index.js';

type Listener = (ev: unknown) => void;

class MockWebSocket {
  static CONNECTING = 0 as const;
  static OPEN = 1 as const;
  static CLOSING = 2 as const;
  static CLOSED = 3 as const;

  readyState: number = MockWebSocket.OPEN;
  binaryType: 'arraybuffer' | 'blob' = 'blob';
  bufferedAmount = 0;

  readonly OPEN = MockWebSocket.OPEN;
  readonly CONNECTING = MockWebSocket.CONNECTING;
  readonly CLOSING = MockWebSocket.CLOSING;
  readonly CLOSED = MockWebSocket.CLOSED;

  private listeners = new Map<string, Listener[]>();
  readonly sent: Array<string | ArrayBufferLike> = [];

  send(data: string | ArrayBufferLike): void { this.sent.push(data); }
  close(): void { this.readyState = MockWebSocket.CLOSED; }

  addEventListener(event: string, listener: Listener): void {
    const arr = this.listeners.get(event) ?? [];
    arr.push(listener);
    this.listeners.set(event, arr);
  }
  removeEventListener(event: string, listener: Listener): void {
    const arr = this.listeners.get(event);
    if (!arr) return;
    const idx = arr.indexOf(listener);
    if (idx >= 0) arr.splice(idx, 1);
  }

  /** @internal helper for tests to fire events at the mock. */
  fire(event: string, payload: unknown): void {
    for (const l of this.listeners.get(event) ?? []) l(payload);
  }
}

async function makeTransport(): Promise<{ ws: MockWebSocket; transport: import('../src/ws/index.js').WebSocketTransport }> {
  const ws = new MockWebSocket();
  // Stash the mock as the global WebSocket constructor briefly so
  // fromSocket() accepts it via the OPEN check. We then reset to avoid
  // leaking the override.
  const { WebSocketTransport } = await import('../src/ws/index.js');
  return { ws, transport: WebSocketTransport.fromSocket(ws as unknown as WebSocket) };
}

test('clean close drains every pending recv() waiter with null', async () => {
  const { ws, transport } = await makeTransport();

  // Park multiple concurrent recv() calls.
  const a = transport.recv();
  const b = transport.recv();
  const c = transport.recv();

  // Clean close.
  ws.fire('close', { code: 1000, reason: '', wasClean: true });

  const results = await Promise.all([a, b, c]);
  for (const r of results) assert.equal(r, null);
});

test('abnormal close rejects every pending recv() with TransportError', async () => {
  const { ws, transport } = await makeTransport();

  const a = transport.recv();
  const b = transport.recv();

  // Abnormal close (wasClean=false).
  ws.fire('close', { code: 1006, reason: 'abnormal', wasClean: false });

  await assert.rejects(a, (err: unknown) => err instanceof TransportError && (err as TransportError).kind === 'closed');
  await assert.rejects(b, (err: unknown) => err instanceof TransportError && (err as TransportError).kind === 'closed');

  // Subsequent recv() also rejects with the same error class (sticky).
  await assert.rejects(transport.recv(), (err: unknown) => err instanceof TransportError);
});

test('lastClose reflects the wasClean flag from the close event', async () => {
  const { ws, transport } = await makeTransport();
  ws.fire('close', { code: 1006, reason: 'gone', wasClean: false });
  const info = transport.lastClose;
  assert.ok(info);
  assert.equal(info.code, 1006);
  assert.equal(info.wasClean, false);
  assert.equal(info.reason, 'gone');
});

test('recv() delivers frames buffered before an abnormal close before rejecting', async () => {
  const { ws, transport } = await makeTransport();
  ws.fire('message', { data: '{"jsonrpc":"2.0","id":1,"result":{}}' });
  ws.fire('close', { code: 1006, reason: 'reset', wasClean: false });

  const frame = await transport.recv();
  assert.deepEqual(frame, { kind: 'text', text: '{"jsonrpc":"2.0","id":1,"result":{}}' });

  await assert.rejects(
    transport.recv(),
    (err: unknown) => err instanceof TransportError && (err as TransportError).kind === 'closed',
  );
});

test('local close() immediately unblocks pending recv() waiters and rejects subsequent send()', async () => {
  const { ws, transport } = await makeTransport();
  ws.fire('message', { data: '{"jsonrpc":"2.0","id":1,"result":{}}' });
  const first = await transport.recv();
  assert.ok(first);

  const pendingA = transport.recv();
  const pendingB = transport.recv();

  // MockWebSocket.close() does not emit a 'close' event — simulating a
  // stalled or half-open peer during local teardown.
  await transport.close();

  assert.deepEqual(await Promise.all([pendingA, pendingB]), [null, null]);
  assert.equal(await transport.recv(), null);
  assert.throws(
    () => transport.send('{"jsonrpc":"2.0","method":"ping"}'),
    (err: unknown) => err instanceof TransportError && (err as TransportError).kind === 'closed',
  );
});

test('late socket events after local close() keep recv() clean while recording lastClose', async () => {
  const { ws, transport } = await makeTransport();

  await transport.close();

  ws.fire('message', { data: '{"jsonrpc":"2.0","id":2,"result":{}}' });
  ws.fire('error', {});
  ws.fire('close', { code: 1006, reason: 'peer dropped during close', wasClean: false });

  assert.equal(await transport.recv(), null);
  assert.deepEqual(transport.lastClose, {
    code: 1006,
    reason: 'peer dropped during close',
    wasClean: false,
  });
});

test('AhpClient.shutdown() resolves promptly without waiting for a remote close event', async () => {
  const { transport } = await makeTransport();
  const client = new AhpClient(transport);
  client.connect();

  await client.shutdown();
  assert.equal(client.connectionState.status, 'closed');
});

test('send() accepts JsonRpcMessage directly and serializes it', async () => {
  const { ws, transport } = await makeTransport();
  const msg: JsonRpcMessage = { jsonrpc: '2.0', id: 7, method: 'custom/echo', params: { ok: true } };

  transport.send(msg);

  assert.deepEqual(ws.sent, [JSON.stringify(msg)]);
});
