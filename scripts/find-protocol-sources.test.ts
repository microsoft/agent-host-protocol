import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { describe, test } from 'node:test';
import { fileURLToPath } from 'node:url';
import { Project } from 'ts-morph';

import { PROTOCOL_SOURCE_DIRS, findProtocolSourceFiles } from './find-protocol-sources.js';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const TYPES_DIR = path.join(ROOT, 'types');

describe('find-protocol-sources', () => {
  test('PROTOCOL_SOURCE_DIRS matches every canonical common and channels-* directory under types/ without duplicates', () => {
    const unique = new Set(PROTOCOL_SOURCE_DIRS);
    assert.equal(unique.size, PROTOCOL_SOURCE_DIRS.length, 'PROTOCOL_SOURCE_DIRS must not contain duplicates');

    const diskDirs = fs.readdirSync(TYPES_DIR, { withFileTypes: true })
      .filter((entry) => entry.isDirectory() && (entry.name === 'common' || entry.name.startsWith('channels-')))
      .map((entry) => entry.name)
      .sort();

    assert.deepEqual([...PROTOCOL_SOURCE_DIRS].sort(), diskDirs);
  });

  test('orders matched files by PROTOCOL_SOURCE_DIRS and ignores legacy shims and non-types directories', () => {
    const project = new Project({ useInMemoryFileSystem: true });
    project.createSourceFile('/repo/types/state.ts', 'export {};');
    project.createSourceFile('/repo/types/channels-terminal/state.ts', 'export {};');
    project.createSourceFile('/repo/types/common/state.ts', 'export {};');
    project.createSourceFile('/repo/types/channels-root/state.ts', 'export {};');
    // Same parent folder name ("common") outside `types/` must not be treated as a protocol source.
    project.createSourceFile('/repo/clients/dotnet/codegen/common/state.ts', 'export {};');
    project.createSourceFile('/repo/types/test-cases/common/state.ts', 'export {};');
    project.createSourceFile('/repo/types/common/other.ts', 'export {};');

    const files = findProtocolSourceFiles(project, 'state.ts');
    assert.deepEqual(
      files.map((sf) => sf.getFilePath()),
      [
        '/repo/types/common/state.ts',
        '/repo/types/channels-root/state.ts',
        '/repo/types/channels-terminal/state.ts',
      ],
    );
  });
});
