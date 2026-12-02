import { describe, it } from 'node:test';
import { strict as assert } from 'node:assert';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Project } from 'ts-morph';

import { readProtocolVersions } from './read-protocol-versions.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');

function projectWithRegistry(source: string): Project {
  const project = new Project({ useInMemoryFileSystem: true });
  project.createSourceFile('/types/version/registry.ts', source);
  return project;
}

describe('readProtocolVersions', () => {
  it('reads canonical constants from types/version/registry.ts', () => {
    const project = new Project({
      tsConfigFilePath: path.join(ROOT, 'types', 'tsconfig.json'),
    });
    const versions = readProtocolVersions(project);
    assert.match(versions.current, /^\d+\.\d+\.\d+$/);
    assert.ok(versions.supported.length > 0);
    assert.ok(versions.supported.every((v) => /^\d+\.\d+\.\d+$/.test(v)));
  });

  it('unwraps nested Object.freeze, as const, satisfies, and parentheses in any order', () => {
    const cases = [
      `
        export const PROTOCOL_VERSION = '1.2.0' as const;
        export const SUPPORTED_PROTOCOL_VERSIONS = Object.freeze(['1.0.0', '0.9.0']) as const;
      `,
      `
        export const PROTOCOL_VERSION = (\`1.2.0\`) satisfies string;
        export const SUPPORTED_PROTOCOL_VERSIONS = Object.freeze((['1.0.0', '0.9.0'] as const));
      `,
      `
        export const PROTOCOL_VERSION = '1.2.0';
        export const SUPPORTED_PROTOCOL_VERSIONS = ['1.0.0', \`0.9.0\`] satisfies readonly string[];
      `,
    ];

    for (const source of cases) {
      assert.deepEqual(readProtocolVersions(projectWithRegistry(source)), {
        current: '1.2.0',
        supported: ['1.0.0', '0.9.0'],
      });
    }
  });

  it('throws when registry.ts or required constants are missing or invalid', () => {
    const emptyProject = new Project({ useInMemoryFileSystem: true });
    assert.throws(() => readProtocolVersions(emptyProject), /could not locate/);

    assert.throws(
      () =>
        readProtocolVersions(
          projectWithRegistry(`
            export const PROTOCOL_VERSION = '';
            export const SUPPORTED_PROTOCOL_VERSIONS = ['1.0.0'];
          `),
        ),
      /PROTOCOL_VERSION missing/,
    );

    assert.throws(
      () =>
        readProtocolVersions(
          projectWithRegistry(`
            export const PROTOCOL_VERSION = '1.2.0';
            export const SUPPORTED_PROTOCOL_VERSIONS = [];
          `),
        ),
      /SUPPORTED_PROTOCOL_VERSIONS missing or empty/,
    );

    assert.throws(
      () =>
        readProtocolVersions(
          projectWithRegistry(`
            export const PROTOCOL_VERSION = '1.2.0';
            export const SUPPORTED_PROTOCOL_VERSIONS = ['1.0.0', ''];
          `),
        ),
      /SUPPORTED_PROTOCOL_VERSIONS missing or empty/,
    );
  });
});
