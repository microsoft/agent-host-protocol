import assert from 'node:assert/strict';
import { EventEmitter } from 'node:events';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';
import type { ChildProcess } from 'node:child_process';
import {
  filterVersionedSidebar,
  pruneRemovedVersions,
  waitForExit,
} from './build-doc-versions.js';

test('filterVersionedSidebar retains only own keys for configured versioned sections', () => {
  const sidebar = {
    '/specification/': [{ text: 'Spec' }],
    '/reference/': [{ text: 'Ref' }],
    '/guides/': [{ text: 'Unversioned' }],
  };

  assert.deepEqual(
    filterVersionedSidebar(sidebar, ['specification', 'reference', 'missing']),
    {
      '/specification/': [{ text: 'Spec' }],
      '/reference/': [{ text: 'Ref' }],
    },
  );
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

test('waitForExit resolves on exit code 0 and rejects on non-zero exit, signal, or spawn error', async () => {
  const ok = new EventEmitter();
  const okPromise = waitForExit(ok as unknown as ChildProcess, 'git');
  ok.emit('close', 0, null);
  await okPromise;

  const failed = new EventEmitter();
  const failedPromise = waitForExit(failed as unknown as ChildProcess, 'tar');
  failed.emit('close', 2, null);
  await assert.rejects(failedPromise, /tar failed \(exit 2\)/);

  const signaled = new EventEmitter();
  const signaledPromise = waitForExit(signaled as unknown as ChildProcess, 'git');
  signaled.emit('close', null, 'SIGTERM');
  await assert.rejects(signaledPromise, /git failed \(SIGTERM\)/);

  const errored = new EventEmitter();
  const erroredPromise = waitForExit(errored as unknown as ChildProcess, 'tar');
  errored.emit('error', new Error('spawn ENOENT'));
  await assert.rejects(erroredPromise, /spawn ENOENT/);
});
