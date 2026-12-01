/**
 * Unit tests for reconnect backoff and jitter calculations.
 */

import test from 'node:test';
import assert from 'node:assert/strict';
import {
  backoffDelayForAttempt,
  delayWithJitter,
  exponentialPolicy,
  type Backoff,
  type ReconnectPolicy,
} from '../src/client/hosts/policy.js';

test('exponential backoff with initialMs = 0 stays 0 on large attempts instead of NaN', () => {
  const backoff: Backoff = {
    kind: 'exponential',
    initialMs: 0,
    maxMs: 30_000,
    multiplier: 2,
  };
  assert.equal(backoffDelayForAttempt(backoff, 1), 0);
  assert.equal(backoffDelayForAttempt(backoff, 1025), 0);
  assert.equal(backoffDelayForAttempt(backoff, Number.POSITIVE_INFINITY), 0);
});

test('exponential backoff saturates at maxMs on overflow and clamps negative maxMs to 0', () => {
  const normal: Backoff = {
    kind: 'exponential',
    initialMs: 250,
    maxMs: 30_000,
    multiplier: 2,
  };
  assert.equal(backoffDelayForAttempt(normal, 1025), 30_000);
  assert.equal(backoffDelayForAttempt(normal, Number.POSITIVE_INFINITY), 30_000);

  const negativeMax: Backoff = {
    kind: 'exponential',
    initialMs: 250,
    maxMs: -10,
    multiplier: 2,
  };
  assert.equal(backoffDelayForAttempt(negativeMax, 1), 0);
});

test('backoffDelayForAttempt handles NaN and non-finite inputs without returning NaN', () => {
  assert.equal(
    backoffDelayForAttempt({ kind: 'constant', delayMs: Number.NaN }, 1),
    0,
  );
  assert.equal(
    backoffDelayForAttempt({ kind: 'constant', delayMs: Number.POSITIVE_INFINITY }, 1),
    0,
  );
  assert.equal(
    backoffDelayForAttempt(
      { kind: 'exponential', initialMs: 250, maxMs: 1_000, multiplier: 1 },
      Number.POSITIVE_INFINITY,
    ),
    250,
  );
  assert.equal(
    backoffDelayForAttempt(
      { kind: 'exponential', initialMs: 250, maxMs: 1_000, multiplier: Number.NaN },
      5,
    ),
    250,
  );
  assert.equal(
    backoffDelayForAttempt(
      { kind: 'exponential', initialMs: 250, maxMs: 1_000, multiplier: 2 },
      Number.NaN,
    ),
    250,
  );
});

test('delayWithJitter guards NaN jitter and sample values', () => {
  const basePolicy = exponentialPolicy();
  const nanJitter: ReconnectPolicy = { ...basePolicy, jitter: Number.NaN };
  assert.equal(delayWithJitter(nanJitter, 1, 0), 250);
  assert.equal(delayWithJitter(basePolicy, 1, Number.NaN), 250);
  assert.equal(delayWithJitter({ ...basePolicy, jitter: Number.POSITIVE_INFINITY }, 1, 1), 500);
});
