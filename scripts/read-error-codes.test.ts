import { describe, it } from 'node:test';
import { strict as assert } from 'node:assert';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Project } from 'ts-morph';

import { readErrorCodes } from './read-error-codes.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');

function projectWithErrors(source: string): Project {
  const project = new Project({ useInMemoryFileSystem: true });
  project.createSourceFile('/types/common/errors.ts', source);
  return project;
}

describe('readErrorCodes', () => {
  it('reads canonical JsonRpcErrorCodes and AhpErrorCodes from types/common/errors.ts', () => {
    const project = new Project({
      tsConfigFilePath: path.join(ROOT, 'types', 'tsconfig.json'),
    });
    const codes = readErrorCodes(project);

    assert.ok(codes.jsonRpc.some((c) => c.name === 'ParseError' && c.code === -32700));
    assert.ok(codes.ahp.some((c) => c.name === 'Conflict' && c.code === -32011));
    assert.ok(codes.ahp.every((c) => Number.isSafeInteger(c.code)));
  });

  it('supports numeric separators and strips JSDoc comments', () => {
    const project = projectWithErrors(`
      export const JsonRpcErrorCodes = {
        /** Invalid JSON */
        ParseError: -32_700,
      } as const;
      export const AhpErrorCodes = {
        /**
         * Optimistic concurrency conflict.
         */
        Conflict: -32_011,
      } as const;
    `);
    const codes = readErrorCodes(project);
    assert.deepEqual(codes, {
      jsonRpc: [{ name: 'ParseError', code: -32700, doc: 'Invalid JSON' }],
      ahp: [{ name: 'Conflict', code: -32011, doc: 'Optimistic concurrency conflict.' }],
    });
  });

  it('rejects non-integer, string, boolean, and fractional literals', () => {
    for (const badValue of ['""', 'true', '1.5', 'someIdentifier']) {
      const project = projectWithErrors(`
        export const JsonRpcErrorCodes = { ParseError: -32700 } as const;
        export const AhpErrorCodes = { BadCode: ${badValue} } as const;
      `);
      assert.throws(() => readErrorCodes(project), /is not an integer literal/);
    }
  });

  it('rejects unsupported non-assignment properties such as spreads or shorthands', () => {
    const spreadProject = projectWithErrors(`
      const Extra = { ExtraCode: -32099 } as const;
      export const JsonRpcErrorCodes = { ParseError: -32700 } as const;
      export const AhpErrorCodes = { ...Extra, Conflict: -32011 } as const;
    `);
    assert.throws(() => readErrorCodes(spreadProject), /unsupported property/);

    const shorthandProject = projectWithErrors(`
      const Conflict = -32011;
      export const JsonRpcErrorCodes = { ParseError: -32700 } as const;
      export const AhpErrorCodes = { Conflict } as const;
    `);
    assert.throws(() => readErrorCodes(shorthandProject), /unsupported property/);
  });

  it('rejects duplicate error codes within or across tables', () => {
    const dupSame = projectWithErrors(`
      export const JsonRpcErrorCodes = { ParseError: -32700 } as const;
      export const AhpErrorCodes = { First: -32001, Second: -32001 } as const;
    `);
    assert.throws(() => readErrorCodes(dupSame), /duplicate error code -32001/);

    const dupCross = projectWithErrors(`
      export const JsonRpcErrorCodes = { ParseError: -32700 } as const;
      export const AhpErrorCodes = { Clashes: -32700 } as const;
    `);
    assert.throws(() => readErrorCodes(dupCross), /collides with JsonRpcErrorCodes\.ParseError/);
  });
});
