/**
 * Unit tests for the internal AsyncBroadcastQueue used by AhpClient.
 */

import test from 'node:test';
import assert from 'node:assert/strict';
import { AsyncBroadcastQueue } from '../src/client/async-queue.js';

test('reader created after publish does not replay history', async () => {
  const q = new AsyncBroadcastQueue<number>();
  q.publish(1); // dropped — no readers
  const r = q.reader();
  q.publish(2);
  const a = await r.next();
  assert.equal(a.done, false);
  assert.equal(a.value, 2);
});

test('multiple readers each see every published value', async () => {
  const q = new AsyncBroadcastQueue<number>();
  const r1 = q.reader();
  const r2 = q.reader();
  q.publish(1);
  q.publish(2);
  assert.equal((await r1.next()).value, 1);
  assert.equal((await r2.next()).value, 1);
  assert.equal((await r1.next()).value, 2);
  assert.equal((await r2.next()).value, 2);
});

test('return() detaches a reader and trims unreachable entries', async () => {
  const q = new AsyncBroadcastQueue<number>();
  const r1 = q.reader();
  const r2 = q.reader();
  q.publish(1);
  // r1 consumes; r2 has not.
  assert.equal((await r1.next()).value, 1);
  // Detach r2 — r1 has already consumed and there's nobody else, so
  // the buffer can be trimmed.
  await r2.return!();
  // r1's next call should park, and a subsequent publish wakes it.
  const pending = r1.next();
  q.publish(2);
  assert.equal((await pending).value, 2);
});

test('close() terminates pending readers', async () => {
  const q = new AsyncBroadcastQueue<number>();
  const r = q.reader();
  const pending = r.next();
  q.close();
  const res = await pending;
  assert.equal(res.done, true);
});

test('next() after return() returns done immediately, even with unread buffer', async () => {
  const q = new AsyncBroadcastQueue<number>();
  const r = q.reader();
  q.publish(1);
  q.publish(2);
  // Detach before consuming the buffered values.
  await r.return!();
  // Even though there are unread values in the buffer, next() must
  // be terminal after return().
  const a = await r.next();
  assert.equal(a.done, true);
  const b = await r.next();
  assert.equal(b.done, true);
});

test('bounded buffer drops oldest and fast-forwards laggards', async () => {
  const q = new AsyncBroadcastQueue<number>(2);
  const r = q.reader();
  q.publish(1);
  q.publish(2);
  q.publish(3); // drops "1"; r's position should be fast-forwarded.
  q.publish(4); // drops "2"
  assert.equal((await r.next()).value, 3);
  assert.equal((await r.next()).value, 4);
});

test('return() resolves pending next() waiters instead of hanging', async () => {
  const q = new AsyncBroadcastQueue<number>();
  const r = q.reader();
  const pending1 = r.next();
  const pending2 = r.next();
  await r.return!();
  assert.equal((await pending1).done, true);
  assert.equal((await pending2).done, true);
  assert.equal(q.hasReaders, false);
});

test('concurrent next() calls on one reader resolve in FIFO order', async () => {
  const q = new AsyncBroadcastQueue<number>();
  const r = q.reader();
  const p1 = r.next();
  const p2 = r.next();
  q.publish(10);
  q.publish(20);
  assert.deepEqual(await p1, { value: 10, done: false });
  assert.deepEqual(await p2, { value: 20, done: false });
});

test('close() detaches caught-up and drained readers so hasReaders becomes false', async () => {
  const q = new AsyncBroadcastQueue<number>();
  const r1 = q.reader();
  const r2 = q.reader();
  q.publish(1);
  assert.equal((await r1.next()).value, 1);
  q.close();
  // r1 was already caught up; r2 still has item 1 buffered.
  assert.equal(q.hasReaders, true);
  assert.equal((await r2.next()).value, 1);
  assert.equal((await r2.next()).done, true);
  assert.equal(q.hasReaders, false);
});

test('bufferLimit <= 0 is clamped to 1 so published values are still delivered', async () => {
  const q = new AsyncBroadcastQueue<number>(0);
  const r = q.reader();
  const pending = r.next();
  q.publish(42);
  assert.deepEqual(await pending, { value: 42, done: false });
});

test('bufferLimit of Infinity retains all unread values without dropping', async () => {
  const q = new AsyncBroadcastQueue<number>(Infinity);
  const r = q.reader();
  for (let i = 1; i <= 5; i++) {
    q.publish(i);
  }
  for (let i = 1; i <= 5; i++) {
    assert.deepEqual(await r.next(), { value: i, done: false });
  }
});

test('non-positive, -Infinity, NaN, and fractional bufferLimits normalize cleanly', async () => {
  for (const invalid of [-10, -Infinity, Number.NaN, 0.5]) {
    const q = new AsyncBroadcastQueue<number>(invalid);
    const r = q.reader();
    q.publish(1);
    q.publish(2);
    // Normalized to 1, so only the newest entry remains buffered.
    assert.deepEqual(await r.next(), { value: 2, done: false });
  }

  const fractional = new AsyncBroadcastQueue<number>(2.9);
  const r = fractional.reader();
  fractional.publish(1);
  fractional.publish(2);
  fractional.publish(3);
  // Floored to 2, so 1 is dropped while 2 and 3 remain.
  assert.deepEqual(await r.next(), { value: 2, done: false });
  assert.deepEqual(await r.next(), { value: 3, done: false });
});
