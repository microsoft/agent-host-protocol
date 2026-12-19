import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { test } from 'node:test';

const checker = fileURLToPath(new URL('../clients/typescript/scripts/check-toolchain.mjs', import.meta.url));
const repositoryRoot = fileURLToPath(new URL('..', import.meta.url));

function runChecker(cwd: string, npmVersion: string) {
  return spawnSync(process.execPath, [checker], {
    cwd,
    encoding: 'utf8',
    env: {
      ...process.env,
      npm_config_user_agent: `npm/${npmVersion} node/${process.versions.node} test`,
    },
  });
}

test('accepts the required toolchain in a repository checkout', () => {
  const result = runChecker(repositoryRoot, '11.21.3');

  assert.equal(result.status, 0, result.stderr);
});

test('rejects an npm version below the repository minimum', () => {
  const result = runChecker(repositoryRoot, '9.0.0');

  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /requires Node\.js \^24\.23\.0 and npm \^11\.21\.3/);
});

test('does not apply repository toolchain requirements to a packed package', () => {
  const consumerDirectory = mkdtempSync(join(tmpdir(), 'ahp-package-consumer-'));
  try {
    const result = runChecker(consumerDirectory, '9.0.0');

    assert.equal(result.status, 0, result.stderr);
  } finally {
    rmSync(consumerDirectory, { recursive: true, force: true });
  }
});
