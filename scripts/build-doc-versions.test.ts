import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';
import {
  pruneRemovedVersions,
  stageAndSwapVersionDir,
} from './build-doc-versions-lib.js';

test('stageAndSwapVersionDir preserves previous snapshot and cleans up staging dir when copy fails', () => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'ahp-doc-versions-stage-'));
  try {
    const existing = path.join(root, '1.0.0');
    fs.mkdirSync(existing, { recursive: true });
    fs.writeFileSync(path.join(existing, '.stamp'), 'old-sha\n');
    fs.writeFileSync(path.join(existing, 'index.md'), 'good snapshot');

    assert.throws(
      () =>
        stageAndSwapVersionDir(root, '1.0.0', (staging) => {
          fs.writeFileSync(path.join(staging, 'index.md'), 'partial new snapshot');
          throw new Error('simulated copy failure');
        }),
      /simulated copy failure/,
    );

    assert.equal(fs.readFileSync(path.join(existing, '.stamp'), 'utf8'), 'old-sha\n');
    assert.equal(fs.readFileSync(path.join(existing, 'index.md'), 'utf8'), 'good snapshot');
    assert.deepEqual(fs.readdirSync(root), ['1.0.0']);
  } finally {
    fs.rmSync(root, { recursive: true, force: true });
  }
});

test('stageAndSwapVersionDir replaces previous snapshot cleanly on success', () => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'ahp-doc-versions-swap-'));
  try {
    const existing = path.join(root, '1.0.0');
    fs.mkdirSync(existing, { recursive: true });
    fs.writeFileSync(path.join(existing, 'stale.md'), 'stale');

    stageAndSwapVersionDir(root, '1.0.0', (staging) => {
      fs.writeFileSync(path.join(staging, '.stamp'), 'new-sha\n');
      fs.writeFileSync(path.join(staging, 'index.md'), 'fresh snapshot');
    });

    assert.equal(fs.existsSync(path.join(existing, 'stale.md')), false);
    assert.equal(fs.readFileSync(path.join(existing, '.stamp'), 'utf8'), 'new-sha\n');
    assert.equal(fs.readFileSync(path.join(existing, 'index.md'), 'utf8'), 'fresh snapshot');
    assert.deepEqual(fs.readdirSync(root), ['1.0.0']);
  } finally {
    fs.rmSync(root, { recursive: true, force: true });
  }
});

test('pruneRemovedVersions deletes unlisted version directories while keeping files and valid versions', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'ahp-doc-versions-'));
  try {
    fs.mkdirSync(path.join(dir, '0.9.0'));
    fs.mkdirSync(path.join(dir, '1.0.0'));
    fs.mkdirSync(path.join(dir, '0.8.0'));
    fs.writeFileSync(path.join(dir, 'README.md'), 'keep');

    const removed = pruneRemovedVersions(dir, ['1.0.0', '0.9.0']);
    assert.deepEqual(removed, ['0.8.0']);
    assert.equal(fs.existsSync(path.join(dir, '0.8.0')), false);
    assert.equal(fs.existsSync(path.join(dir, '0.9.0')), true);
    assert.equal(fs.existsSync(path.join(dir, '1.0.0')), true);
    assert.equal(fs.existsSync(path.join(dir, 'README.md')), true);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
