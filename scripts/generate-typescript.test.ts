import assert from 'node:assert/strict';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, unlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { Project } from 'ts-morph';
import { generateTypeScriptClient, shouldEmitProtocolFile } from './generate-typescript.js';

function createFixtureDirs(): { root: string; typesDir: string; outDir: string } {
  const root = mkdtempSync(join(tmpdir(), 'ahp-gen-ts-'));
  const typesDir = join(root, 'types');
  const outDir = join(root, 'out');
  mkdirSync(join(typesDir, 'channels-root'), { recursive: true });
  mkdirSync(join(typesDir, 'common'), { recursive: true });
  mkdirSync(outDir, { recursive: true });

  writeFileSync(
    join(typesDir, 'channels-root', 'actions.ts'),
    [
      'export const enum ActionType {',
      "  RootPing = 'root/ping',",
      '}',
      '/** @category Root Actions */',
      'export interface RootPingAction {',
      '  type: ActionType.RootPing;',
      '}',
      'export type StateAction = RootPingAction;',
      '',
    ].join('\n'),
  );
  writeFileSync(
    join(typesDir, 'common', 'notifications.ts'),
    [
      '/**',
      ' * @method example/control',
      ' * @messageType Notification',
      ' * @windowExempt',
      ' */',
      'export interface ExampleControlParams {}',
      '',
    ].join('\n'),
  );
  writeFileSync(join(typesDir, 'action-origin.generated.ts'), '// placeholder\n');
  writeFileSync(join(typesDir, 'window-exempt.generated.ts'), '// placeholder\n');

  return { root, typesDir, outDir };
}

test('shouldEmitProtocolFile accepts protocol files and rejects outside, test, and test-cases paths', () => {
  const typesDir = join('/repo', 'types');

  assert.equal(shouldEmitProtocolFile(join(typesDir, 'index.ts'), typesDir), true);
  assert.equal(shouldEmitProtocolFile(join(typesDir, 'common', 'messages.ts'), typesDir), true);
  // Filenames starting with ".." inside typesDir are still inside typesDir.
  assert.equal(shouldEmitProtocolFile(join(typesDir, '..helper.ts'), typesDir), true);

  assert.equal(shouldEmitProtocolFile(typesDir, typesDir), false);
  assert.equal(shouldEmitProtocolFile(join('/repo', 'outside.ts'), typesDir), false);
  assert.equal(shouldEmitProtocolFile(join('/repo', 'types-extra', 'index.ts'), typesDir), false);
  assert.equal(shouldEmitProtocolFile(join(typesDir, 'reducers.test.ts'), typesDir), false);
  assert.equal(shouldEmitProtocolFile(join(typesDir, 'test-cases', 'fixture.ts'), typesDir), false);
  assert.equal(shouldEmitProtocolFile(join(typesDir, 'nested', 'test-cases', 'fixture.ts'), typesDir), false);
});

test('generateTypeScriptClient copies protocol files with banner, excludes nested test-cases, and cleans stale files', () => {
  const { root, typesDir, outDir } = createFixtureDirs();
  try {
    mkdirSync(join(typesDir, 'sub', 'test-cases'), { recursive: true });
    writeFileSync(join(typesDir, 'sub', 'protocol.ts'), 'export interface ProtocolMsg { ok: boolean; }\n');
    writeFileSync(join(typesDir, 'sub', 'protocol.test.ts'), 'export const ignoredTest = true;\n');
    writeFileSync(join(typesDir, 'sub', 'test-cases', 'fixture.ts'), 'export const ignoredFixture = true;\n');
    writeFileSync(
      join(typesDir, 'already-bannered.ts'),
      '// Generated from types/*.ts — do not edit.\n// Regenerate with: npm run generate:typescript\n\nexport const already = 1;\n',
    );
    writeFileSync(join(outDir, 'stale.ts'), 'export const stale = true;\n');

    const project = new Project();
    project.addSourceFilesAtPaths(join(typesDir, '**/*.ts'));

    generateTypeScriptClient(project, typesDir, outDir);

    assert.equal(existsSync(join(outDir, 'stale.ts')), false);
    assert.equal(existsSync(join(outDir, 'sub', 'protocol.test.ts')), false);
    assert.equal(existsSync(join(outDir, 'sub', 'test-cases', 'fixture.ts')), false);

    const emitted = readFileSync(join(outDir, 'sub', 'protocol.ts'), 'utf-8');
    assert.match(emitted, /^\/\/ Generated from types\/\*\.ts — do not edit\./);
    assert.match(emitted, /export interface ProtocolMsg/);

    // Banner is not duplicated when already present.
    const alreadyBannered = readFileSync(join(outDir, 'already-bannered.ts'), 'utf-8');
    assert.equal(alreadyBannered.match(/Generated from types\/\*\.ts/g)?.length, 1);

    // Derived files regenerated during the call are copied with refreshed contents.
    const actionOrigin = readFileSync(join(outDir, 'action-origin.generated.ts'), 'utf-8');
    assert.match(actionOrigin, /IS_CLIENT_DISPATCHABLE/);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test('generateTypeScriptClient preserves existing outDir when reading a source file fails', () => {
  const { root, typesDir, outDir } = createFixtureDirs();
  try {
    const vanishedPath = join(typesDir, 'vanished.ts');
    writeFileSync(vanishedPath, 'export const vanished = 1;\n');
    const existingOut = join(outDir, 'keep.ts');
    writeFileSync(existingOut, 'export const keep = true;\n');

    const project = new Project();
    project.addSourceFilesAtPaths(join(typesDir, '**/*.ts'));

    // Remove the file on disk after ts-morph loaded it to simulate a read error.
    unlinkSync(vanishedPath);

    assert.throws(() => generateTypeScriptClient(project, typesDir, outDir), /ENOENT/);
    assert.equal(readFileSync(existingOut, 'utf-8'), 'export const keep = true;\n');
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});
