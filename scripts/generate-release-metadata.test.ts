import { describe, it } from 'node:test';
import { strict as assert } from 'node:assert';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import {
  computeReleaseMetadata,
  readDotnetPackageVersion,
  readGoPackageVersion,
  readKotlinPackageVersion,
  readRustPackageVersion,
  readSwiftPackageVersion,
  readTypeScriptPackageVersion,
  RELEASE_METADATA_CLIENTS,
  serializeReleaseMetadata,
} from './generate-release-metadata.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');

describe('generate-release-metadata', () => {
  it('reads Rust [workspace.package] version while ignoring comments, CRLF, and other sections', () => {
    const cargo = [
      '# Example: [workspace.package]',
      '# version = "0.0.1"',
      '',
      '[workspace]',
      'members = ["crates/ahp"]',
      '',
      '[workspace.package] # shared package metadata',
      'edition = "2021"',
      'version = "1.2.3" # release version',
      '',
      '[workspace.dependencies]',
      'serde = { version = "1.0.0" }',
    ].join('\r\n');

    assert.equal(readRustPackageVersion(cargo), '1.2.3');
  });

  it('rejects missing or blank Rust workspace versions', () => {
    assert.throws(
      () => readRustPackageVersion('# [workspace.package]\nversion = "1.0.0"\n'),
      /section not found/,
    );
    assert.throws(
      () => readRustPackageVersion('[workspace.package]\nversion = "   "\n'),
      /version key not found/,
    );
  });

  it('reads Kotlin VERSION_NAME and rejects empty or whitespace-only values', () => {
    assert.equal(
      readKotlinPackageVersion('# VERSION_NAME=0.0.1\r\nVERSION_NAME = 1.1.0-SNAPSHOT  \r\n'),
      '1.1.0-SNAPSHOT',
    );
    assert.throws(() => readKotlinPackageVersion('VERSION_NAME=   \r\n'), /VERSION_NAME not found/);
    assert.throws(() => readKotlinPackageVersion('OTHER=1.0.0\n'), /VERSION_NAME not found/);
  });

  it('reads TypeScript package.json version and rejects blank values', () => {
    assert.equal(readTypeScriptPackageVersion('{"version":"1.1.0"}'), '1.1.0');
    assert.throws(
      () => readTypeScriptPackageVersion('{"version":"   "}'),
      /not a non-empty string/,
    );
    assert.throws(() => readTypeScriptPackageVersion('{}'), /not a non-empty string/);
  });

  it('reads Swift, Go, and .NET VERSION files and rejects empty content', () => {
    assert.equal(readSwiftPackageVersion('1.1.0\r\n'), '1.1.0');
    assert.equal(readGoPackageVersion('  1.1.0\n'), '1.1.0');
    assert.equal(readDotnetPackageVersion('1.1.0\n'), '1.1.0');
    assert.throws(() => readSwiftPackageVersion('   \n'), /empty/);
    assert.throws(() => readGoPackageVersion(''), /empty/);
    assert.throws(() => readDotnetPackageVersion('\r\n'), /empty/);
  });

  it('computes and serializes metadata for every registered client in the repo', () => {
    for (const client of RELEASE_METADATA_CLIENTS) {
      const meta = computeReleaseMetadata(client, ROOT, ['1.0.0', '0.9.0']);
      assert.equal(meta.client, client);
      assert.ok(meta.packageVersion.length > 0);
      const serialized = serializeReleaseMetadata(meta);
      assert.ok(serialized.endsWith('\n'));
      assert.deepEqual(JSON.parse(serialized), meta);
    }
  });
});
