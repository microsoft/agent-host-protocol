/**
 * Unit tests for {@link InMemoryClientIdStore}.
 */

import test from 'node:test';
import assert from 'node:assert/strict';
import { InMemoryClientIdStore } from '../src/client/hosts/index.js';

test('InMemoryClientIdStore rejects load() and store() when signal is already aborted', async () => {
  const store = new InMemoryClientIdStore();
  await store.store('h1', 'initial-id');

  const controller = new AbortController();
  const reason = new Error('shutdown requested');
  controller.abort(reason);

  await assert.rejects(() => store.load('h1', controller.signal), err => err === reason);
  await assert.rejects(() => store.store('h1', 'overwritten-id', controller.signal), err => err === reason);

  // Aborted store() must not overwrite the previously persisted id.
  assert.equal(await store.load('h1'), 'initial-id');
});

test('InMemoryClientIdStore succeeds when given a non-aborted signal', async () => {
  const store = new InMemoryClientIdStore();
  const controller = new AbortController();

  await store.store('h2', 'client-2', controller.signal);
  assert.equal(await store.load('h2', controller.signal), 'client-2');
});
