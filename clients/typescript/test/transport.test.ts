/**
 * Unit tests for `InMemoryTransport` and `decodeMessage`.
 */

import test from 'node:test';
import assert from 'node:assert/strict';
import {
  AhpClient,
  InMemoryTransport,
  TransportError,
} from '../src/client/index.js';
import { decodeMessage } from '../src/client/transport.js';

test('InMemoryTransport drains buffered frames after peer close and returns null on repeated recv()', async () => {
  const [a, b] = InMemoryTransport.pair();

  a.send('{"jsonrpc":"2.0","method":"ping"}');
  a.close();

  const first = await b.recv();
  assert.deepEqual(first, { kind: 'text', text: '{"jsonrpc":"2.0","method":"ping"}' });
  assert.equal(await b.recv(), null);
  assert.equal(await b.recv(), null);
});

test('InMemoryTransport send() throws TransportError(closed) after peer closes', () => {
  const [a, b] = InMemoryTransport.pair();

  b.close();

  assert.throws(
    () => a.send('{"jsonrpc":"2.0","method":"ping"}'),
    (err: unknown) => err instanceof TransportError && err.kind === 'closed',
  );
});

test('InMemoryTransport close() clears unread inbox and wakes all concurrent recv() waiters', async () => {
  const [a, b] = InMemoryTransport.pair();

  a.send('{"jsonrpc":"2.0","method":"unread"}');
  b.close();
  assert.equal(await b.recv(), null);

  const [c, d] = InMemoryTransport.pair();
  const r1 = d.recv();
  const r2 = d.recv();
  c.send('{"jsonrpc":"2.0","method":"first"}');
  c.send('{"jsonrpc":"2.0","method":"second"}');

  assert.deepEqual(await r1, { kind: 'text', text: '{"jsonrpc":"2.0","method":"first"}' });
  assert.deepEqual(await r2, { kind: 'text', text: '{"jsonrpc":"2.0","method":"second"}' });

  const w1 = d.recv();
  const w2 = d.recv();
  c.close();
  assert.equal(await w1, null);
  assert.equal(await w2, null);
});

test('decodeMessage rejects valid non-object JSON payloads with TransportError(protocol)', () => {
  for (const payload of ['null', '42', '"hello"', 'true', '[]']) {
    assert.throws(
      () => decodeMessage(payload),
      (err: unknown) => err instanceof TransportError && err.kind === 'protocol',
      `expected protocol error for ${payload}`,
    );
  }
});

test('AhpClient ignores non-object JSON frames without tearing down the connection', async () => {
  const [clientTransport, server] = InMemoryTransport.pair();
  const client = new AhpClient(clientTransport, { requestTimeoutMs: 2_000 });
  const originalWarn = console.warn;
  const warnings: string[] = [];
  console.warn = (...args: unknown[]) => {
    warnings.push(args.map(String).join(' '));
  };

  try {
    client.connect();

    // Deliver a valid JSON primitive that is not a JSON-RPC object.
    server.send('null');

    // A subsequent request must still succeed over the same connection.
    const pending = client.request('initialize', {
      protocolVersion: '2026-01-01',
      clientId: 'client-1',
    });

    const rawReq = await server.recv();
    assert.ok(rawReq && rawReq.kind === 'text');
    const req = JSON.parse(rawReq.text) as { id: number };
    server.send({
      jsonrpc: '2.0',
      id: req.id,
      result: {
        protocolVersion: '2026-01-01',
        serverSeq: 0,
        snapshots: [],
      },
    });

    const res = await pending;
    assert.equal(res.serverSeq, 0);
    assert.ok(warnings.some(msg => msg.includes('malformed inbound frame')));
  } finally {
    console.warn = originalWarn;
    await client.shutdown();
  }
});
