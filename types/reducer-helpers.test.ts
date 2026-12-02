import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { ActionType } from './actions.js';
import type { SessionAction } from './action-origin.generated.js';
import { isClientDispatchable, softAssertNever } from './common/reducer-helpers.js';

describe('isClientDispatchable', () => {
  it('returns true for client-originated actions and false for server-only actions', () => {
    assert.strictEqual(
      isClientDispatchable({
        type: ActionType.SessionTitleChanged,
        session: 'ahp-session:/1',
        title: 'Renamed',
      }),
      true,
    );
    assert.strictEqual(
      isClientDispatchable({
        type: ActionType.SessionReady,
        session: 'ahp-session:/1',
      }),
      false,
    );
  });

  it('returns strict false for unknown future action types and Object.prototype keys', () => {
    for (const type of ['future/unknownAction', 'toString', 'constructor', '__proto__', 'valueOf']) {
      const synthetic = { type } as unknown as SessionAction;
      assert.strictEqual(isClientDispatchable(synthetic), false, `expected false for ${type}`);
    }
  });
});

describe('softAssertNever', () => {
  it('logs a JSON-serialized message for ordinary unknown values', () => {
    const messages: string[] = [];
    softAssertNever({ type: 'future/action' } as never, (msg) => messages.push(msg));
    assert.deepStrictEqual(messages, ['Unhandled action type: {"type":"future/action"}']);
  });

  it('falls back to String(value) without throwing on circular or BigInt payloads', () => {
    const messages: string[] = [];
    const circular: Record<string, unknown> = { type: 'future/circular' };
    circular.self = circular;
    softAssertNever(circular as never, (msg) => messages.push(msg));
    assert.equal(messages.length, 1);
    assert.ok(messages[0]?.startsWith('Unhandled action type: '));

    const bigIntMessages: string[] = [];
    softAssertNever({ value: 1n } as never, (msg) => bigIntMessages.push(msg));
    assert.equal(bigIntMessages.length, 1);
    assert.ok(bigIntMessages[0]?.startsWith('Unhandled action type: '));
  });
});
