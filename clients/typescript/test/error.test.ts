/**
 * Unit tests for the AhpClient error taxonomy (`src/client/error.ts`).
 */

import test from 'node:test';
import assert from 'node:assert/strict';
import {
  AhpClientError,
  ClientClosedError,
  RpcError,
  RpcTimeoutError,
  TransportError,
} from '../src/client/error.js';

test('AhpClientError sets name, message, and optional cause', () => {
  const cause = new Error('underlying');
  const err = new AhpClientError('client failed', { cause });
  assert.ok(err instanceof Error);
  assert.ok(err instanceof AhpClientError);
  assert.equal(err.name, 'AhpClientError');
  assert.equal(err.message, 'client failed');
  assert.equal(err.cause, cause);

  const withoutCause = new AhpClientError('plain');
  assert.equal(withoutCause.cause, undefined);
});

test('RpcError preserves code, formatted message, and optional data', () => {
  const data = { detail: 'missing session' };
  const err = new RpcError(-32001, 'Session not found', data);
  assert.ok(err instanceof Error);
  assert.ok(err instanceof AhpClientError);
  assert.ok(err instanceof RpcError);
  assert.equal(err.name, 'RpcError');
  assert.equal(err.code, -32001);
  assert.equal(err.message, 'RPC error -32001: Session not found');
  assert.deepEqual(err.data, data);

  const noData = new RpcError(-32601, 'Method not found');
  assert.equal(noData.data, undefined);
});

test('RpcTimeoutError exposes method, timeoutMs, and formatted message', () => {
  const err = new RpcTimeoutError('session/prompt', 5000);
  assert.ok(err instanceof Error);
  assert.ok(err instanceof AhpClientError);
  assert.ok(err instanceof RpcTimeoutError);
  assert.equal(err.name, 'RpcTimeoutError');
  assert.equal(err.method, 'session/prompt');
  assert.equal(err.timeoutMs, 5000);
  assert.equal(err.message, 'Request "session/prompt" timed out after 5000ms');
});

test('TransportError preserves kind, message, and cause across all kinds', () => {
  const cause = new TypeError('socket reset');
  for (const kind of ['closed', 'io', 'protocol'] as const) {
    const err = new TransportError(kind, `transport ${kind}`, { cause });
    assert.ok(err instanceof Error);
    assert.ok(err instanceof AhpClientError);
    assert.ok(err instanceof TransportError);
    assert.equal(err.name, 'TransportError');
    assert.equal(err.kind, kind);
    assert.equal(err.message, `transport ${kind}`);
    assert.equal(err.cause, cause);
  }
});

test('ClientClosedError defaults message and accepts a custom message', () => {
  const defaultErr = new ClientClosedError();
  assert.ok(defaultErr instanceof Error);
  assert.ok(defaultErr instanceof AhpClientError);
  assert.ok(defaultErr instanceof ClientClosedError);
  assert.equal(defaultErr.name, 'ClientClosedError');
  assert.equal(defaultErr.message, 'client shut down');

  const customErr = new ClientClosedError('transport closed');
  assert.equal(customErr.message, 'transport closed');
});
