import test from 'node:test';
import assert from 'node:assert/strict';

import {
  attemptsExhausted,
  defaultReconnectPolicy,
  disabledPolicy,
  exponentialPolicy,
  immediateForeverPolicy,
  type ReconnectPolicy,
} from '../src/client/hosts/index.js';

test('attemptsExhausted treats NaN maxAttempts as exhausted rather than infinite retries', () => {
  const policy: ReconnectPolicy = {
    ...exponentialPolicy(),
    maxAttempts: Number.NaN,
  };
  assert.equal(attemptsExhausted(policy, 1), true);
  assert.equal(attemptsExhausted(policy, 0), true);
});

test('attemptsExhausted normalizes NaN attempt to 1', () => {
  assert.equal(attemptsExhausted(disabledPolicy(), Number.NaN), true);
  assert.equal(
    attemptsExhausted({ ...exponentialPolicy(), maxAttempts: 1 }, Number.NaN),
    false,
  );
  assert.equal(attemptsExhausted(exponentialPolicy(), Number.NaN), false);
});

test('attemptsExhausted handles finite, negative, and unbounded caps', () => {
  const capped: ReconnectPolicy = { ...exponentialPolicy(), maxAttempts: 3 };
  assert.equal(attemptsExhausted(capped, 1), false);
  assert.equal(attemptsExhausted(capped, 3), false);
  assert.equal(attemptsExhausted(capped, 4), true);
  assert.equal(attemptsExhausted(capped, Number.POSITIVE_INFINITY), true);

  const negativeCap: ReconnectPolicy = { ...exponentialPolicy(), maxAttempts: -1 };
  assert.equal(attemptsExhausted(negativeCap, 0), true);
  assert.equal(attemptsExhausted(negativeCap, 1), true);

  assert.equal(attemptsExhausted(immediateForeverPolicy(), Number.POSITIVE_INFINITY), false);
  assert.equal(attemptsExhausted(defaultReconnectPolicy(), 1_000_000), false);
});
