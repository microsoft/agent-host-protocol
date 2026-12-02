import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { describe, test } from 'node:test';

import { consumeChangeFragments, parseArgs } from './consume-change-fragments-lib.js';

function withTempWorkspace(run: (root: string) => void): void {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'ahp-consume-fragments-'));
  try {
    run(root);
  } finally {
    fs.rmSync(root, { recursive: true, force: true });
  }
}

function writeFile(filePath: string, content: string): void {
  fs.mkdirSync(path.dirname(filePath), { recursive: true });
  fs.writeFileSync(filePath, content, 'utf-8');
}

const SAMPLE_CHANGELOG = `# Changelog

## [Unreleased]

## [1.0.0] — 2026-01-01

Implements AHP 1.0.0.
`;

describe('consume-change-fragments', () => {
  test('parseArgs validates version, calendar date, and targets', () => {
    const parsed = parseArgs(
      ['--version', '1.2.3', '--date', '2028-02-29', '--targets', 'rust,swift', '--dry-run'],
      '2026-06-01',
    );
    assert.deepEqual(parsed, {
      version: '1.2.3',
      date: '2028-02-29',
      dryRun: true,
      targets: ['rust', 'swift'],
    });

    assert.throws(() => parseArgs(['--version', '1.2.3', '--date', '2026-02-30']), /Usage:/);
    assert.throws(() => parseArgs(['--version', '1.2.3', '--date', '2026-13-01']), /Usage:/);
    assert.throws(() => parseArgs(['--version', '1.2', '--date', '2026-06-01']), /Usage:/);
    assert.throws(() => parseArgs(['--version', '1.2.3', '--targets', 'rust,rust']), /Usage:/);
    assert.throws(() => parseArgs(['--version', '1.2.3', '--targets', 'unknown']), /Usage:/);
    assert.throws(() => parseArgs(['--version', '1.2.3', '--unknown']), /Usage:/);
  });

  test('adds an intro-only release section for selected targets without fragments and preserves remaining targets on shared fragments', () => {
    withTempWorkspace((root) => {
      const rustChangelog = path.join(root, 'clients', 'rust', 'CHANGELOG.md');
      const swiftChangelog = path.join(root, 'clients', 'swift', 'CHANGELOG.md');
      const goChangelog = path.join(root, 'clients', 'go', 'CHANGELOG.md');
      writeFile(rustChangelog, SAMPLE_CHANGELOG);
      writeFile(swiftChangelog, SAMPLE_CHANGELOG);
      writeFile(goChangelog, SAMPLE_CHANGELOG);

      const rustOnlyFile = path.join(root, 'docs', '.changes', 'rust-fix.json');
      const sharedFile = path.join(root, 'docs', '.changes', 'shared-feat.json');
      writeFile(
        rustOnlyFile,
        JSON.stringify({
          type: 'fixed',
          message: 'Fix rust reconnect jitter',
          targets: ['rust'],
          issues: [101],
        }),
      );
      writeFile(
        sharedFile,
        JSON.stringify({
          type: 'added',
          message: 'Add shared host helper',
          targets: ['rust', 'go'],
          issues: [102],
        }),
      );

      const result = consumeChangeFragments(
        {
          version: '1.1.0',
          date: '2026-06-01',
          dryRun: false,
          targets: ['rust', 'swift'],
        },
        root,
      );

      assert.equal(result.consumedFragmentCount, 2);
      assert.deepEqual(result.updatedTargets, ['rust', 'swift']);

      const nextRust = fs.readFileSync(rustChangelog, 'utf-8');
      assert.match(nextRust, /## \[1\.1\.0\] — 2026-06-01/);
      assert.match(nextRust, /Fix rust reconnect jitter/);
      assert.match(nextRust, /Add shared host helper/);

      // Swift had no client-specific fragments and receives an intro-only dated release section.
      const nextSwift = fs.readFileSync(swiftChangelog, 'utf-8');
      assert.equal(
        nextSwift,
        `# Changelog

## [Unreleased]

## [1.1.0] — 2026-06-01

Implements AHP 1.1.0.

## [1.0.0] — 2026-01-01

Implements AHP 1.0.0.
`,
      );

      // Single-target fragment is removed; multi-target fragment retains only unconsumed target.
      assert.equal(fs.existsSync(rustOnlyFile), false);
      const remaining = JSON.parse(fs.readFileSync(sharedFile, 'utf-8')) as { targets: string[] };
      assert.deepEqual(remaining.targets, ['go']);
    });
  });

  test('dry-run leaves changelogs and fragment files untouched', () => {
    withTempWorkspace((root) => {
      const rustChangelog = path.join(root, 'clients', 'rust', 'CHANGELOG.md');
      const fragmentFile = path.join(root, 'docs', '.changes', 'rust-fix.json');
      writeFile(rustChangelog, SAMPLE_CHANGELOG);
      writeFile(
        fragmentFile,
        JSON.stringify({
          type: 'fixed',
          message: 'Fix dry-run test',
          targets: ['rust'],
        }),
      );

      const result = consumeChangeFragments(
        {
          version: '1.1.0',
          date: '2026-06-01',
          dryRun: true,
          targets: ['rust'],
        },
        root,
      );

      assert.equal(result.consumedFragmentCount, 1);
      assert.deepEqual(result.updatedTargets, ['rust']);
      assert.equal(fs.readFileSync(rustChangelog, 'utf-8'), SAMPLE_CHANGELOG);
      assert.equal(fs.existsSync(fragmentFile), true);
    });
  });

  test('does not partially rewrite earlier changelogs when a later target changelog is missing', () => {
    withTempWorkspace((root) => {
      const rustChangelog = path.join(root, 'clients', 'rust', 'CHANGELOG.md');
      const fragmentFile = path.join(root, 'docs', '.changes', 'shared.json');
      writeFile(rustChangelog, SAMPLE_CHANGELOG);
      // Intentionally omit clients/go/CHANGELOG.md
      writeFile(
        fragmentFile,
        JSON.stringify({
          type: 'changed',
          message: 'Shared change across rust and go',
          targets: ['rust', 'go'],
        }),
      );

      assert.throws(() =>
        consumeChangeFragments(
          {
            version: '1.1.0',
            date: '2026-06-01',
            dryRun: false,
            targets: ['rust', 'go'],
          },
          root,
        ),
      );

      assert.equal(fs.readFileSync(rustChangelog, 'utf-8'), SAMPLE_CHANGELOG);
      assert.equal(fs.existsSync(fragmentFile), true);
    });
  });
});
