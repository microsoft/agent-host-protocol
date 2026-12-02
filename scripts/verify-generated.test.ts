import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';
import { verifyGeneratedHolders, type GeneratedHolder } from './verify-generated-lib.js';

function withTempRoot(fn: (root: string) => void): void {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'ahp-verify-generated-'));
  try {
    fn(dir);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

test('verifyGeneratedHolders groups holders by script and returns empty when fresh', () => {
  withTempRoot((root) => {
    fs.writeFileSync(path.join(root, 'a.gen.cs'), 'content-a');
    fs.writeFileSync(path.join(root, 'b.gen.cs'), 'content-b');

    const holders: GeneratedHolder[] = [
      { label: 'a', file: 'a.gen.cs', generate: 'generate:dotnet' },
      { label: 'b', file: 'b.gen.cs', generate: 'generate:dotnet' },
    ];
    const scriptsRun: string[] = [];

    const drifted = verifyGeneratedHolders(holders, {
      root,
      runGenerate: (script) => {
        scriptsRun.push(script);
        fs.writeFileSync(path.join(root, 'a.gen.cs'), 'content-a');
        fs.writeFileSync(path.join(root, 'b.gen.cs'), 'content-b');
      },
    });

    assert.deepEqual(scriptsRun, ['generate:dotnet']);
    assert.deepEqual(drifted, []);
    assert.equal(fs.readFileSync(path.join(root, 'a.gen.cs'), 'utf8'), 'content-a');
    assert.equal(fs.readFileSync(path.join(root, 'b.gen.cs'), 'utf8'), 'content-b');
  });
});

test('verifyGeneratedHolders reports drift and restores original committed bytes', () => {
  withTempRoot((root) => {
    fs.writeFileSync(path.join(root, 'Telemetry.generated.cs'), 'committed-bytes');

    const holders: GeneratedHolder[] = [
      { label: 'dotnet', file: 'Telemetry.generated.cs', generate: 'generate:dotnet' },
    ];

    const drifted = verifyGeneratedHolders(holders, {
      root,
      runGenerate: () => {
        fs.writeFileSync(path.join(root, 'Telemetry.generated.cs'), 'regenerated-bytes');
      },
    });

    assert.deepEqual(drifted, holders);
    assert.equal(
      fs.readFileSync(path.join(root, 'Telemetry.generated.cs'), 'utf8'),
      'committed-bytes',
    );
  });
});

test('verifyGeneratedHolders restores snapshots when generator throws or deletes the holder', () => {
  withTempRoot((root) => {
    fs.writeFileSync(path.join(root, 'Telemetry.generated.cs'), 'original');

    const holders: GeneratedHolder[] = [
      { label: 'dotnet', file: 'Telemetry.generated.cs', generate: 'generate:dotnet' },
    ];

    assert.throws(
      () => verifyGeneratedHolders(holders, {
        root,
        runGenerate: () => {
          fs.writeFileSync(path.join(root, 'Telemetry.generated.cs'), 'corrupted');
          throw new Error('generator failed');
        },
      }),
      /generator failed/,
    );
    assert.equal(fs.readFileSync(path.join(root, 'Telemetry.generated.cs'), 'utf8'), 'original');

    assert.throws(
      () => verifyGeneratedHolders(holders, {
        root,
        runGenerate: () => {
          fs.unlinkSync(path.join(root, 'Telemetry.generated.cs'));
        },
      }),
      /did not produce Telemetry\.generated\.cs/,
    );
    assert.equal(fs.readFileSync(path.join(root, 'Telemetry.generated.cs'), 'utf8'), 'original');
  });
});

test('verifyGeneratedHolders throws when a committed holder is missing', () => {
  withTempRoot((root) => {
    assert.throws(
      () => verifyGeneratedHolders(
        [{ label: 'dotnet', file: 'missing.cs', generate: 'generate:dotnet' }],
        { root, runGenerate: () => {} },
      ),
      /committed holder is missing: missing\.cs/,
    );
  });
});
