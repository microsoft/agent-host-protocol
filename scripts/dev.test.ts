import assert from 'node:assert/strict';
import { EventEmitter } from 'node:events';
import test from 'node:test';
import { createRegenerator, shouldTriggerRegenerate, type RegeneratorProcess } from './dev.js';

class FakeProcess extends EventEmitter implements RegeneratorProcess {
  killedSignals: Array<NodeJS.Signals | undefined> = [];

  kill(signal?: NodeJS.Signals): boolean {
    this.killedSignals.push(signal);
    return true;
  }
}

test('shouldTriggerRegenerate accepts protocol sources and ignores generated, test, and fixture files', () => {
  assert.equal(shouldTriggerRegenerate('common/state.ts'), true);
  assert.equal(shouldTriggerRegenerate('channels-chat\\actions.ts'), true);

  assert.equal(shouldTriggerRegenerate(null), false);
  assert.equal(shouldTriggerRegenerate(undefined), false);
  assert.equal(shouldTriggerRegenerate(''), false);
  assert.equal(shouldTriggerRegenerate('README.md'), false);
  assert.equal(shouldTriggerRegenerate('action-origin.generated.ts'), false);
  assert.equal(shouldTriggerRegenerate('common/window-exempt.generated.ts'), false);
  assert.equal(shouldTriggerRegenerate('reducers.test.ts'), false);
  assert.equal(shouldTriggerRegenerate('test-cases/chat.ts'), false);
  assert.equal(shouldTriggerRegenerate('channels-chat\\test-cases\\fixture.ts'), false);
});

test('createRegenerator coalesces overlapping triggers into a single follow-up run', () => {
  const spawned: FakeProcess[] = [];
  const logs: string[] = [];
  const regenerator = createRegenerator(
    () => {
      const proc = new FakeProcess();
      spawned.push(proc);
      return proc;
    },
    { info: msg => logs.push(msg), error: msg => logs.push(msg) },
  );

  regenerator.trigger();
  regenerator.trigger();
  regenerator.trigger();
  assert.equal(spawned.length, 1);

  spawned[0].emit('close', 0);
  assert.equal(spawned.length, 2);

  spawned[1].emit('close', 0);
  assert.equal(spawned.length, 2);
});

test('createRegenerator releases the lock and runs queued work after a spawn error event', () => {
  const spawned: FakeProcess[] = [];
  const errors: string[] = [];
  const regenerator = createRegenerator(
    () => {
      const proc = new FakeProcess();
      spawned.push(proc);
      return proc;
    },
    { info: () => {}, error: msg => errors.push(msg) },
  );

  regenerator.trigger();
  regenerator.trigger();
  assert.equal(spawned.length, 1);

  spawned[0].emit('error', new Error('spawn ENOENT'));
  // A subsequent close event on the same failed process must not double-finish.
  spawned[0].emit('close', 1);

  assert.equal(spawned.length, 2);
  assert.equal(errors.length, 1);
  assert.match(errors[0], /spawn ENOENT/);

  spawned[1].emit('close', 0);
  assert.equal(spawned.length, 2);
});

test('createRegenerator stop kills the active child and suppresses queued or future runs', () => {
  const spawned: FakeProcess[] = [];
  const regenerator = createRegenerator(
    () => {
      const proc = new FakeProcess();
      spawned.push(proc);
      return proc;
    },
    { info: () => {}, error: () => {} },
  );

  regenerator.trigger();
  regenerator.trigger();
  assert.equal(spawned.length, 1);

  regenerator.stop('SIGTERM');
  assert.deepEqual(spawned[0].killedSignals, ['SIGTERM']);

  // Closing the stopped process or calling trigger again must not spawn new runs.
  spawned[0].emit('close', 1);
  regenerator.trigger();
  assert.equal(spawned.length, 1);
});
