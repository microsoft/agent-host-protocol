import { describe, it } from 'node:test';
import { strict as assert } from 'node:assert';

import {
  diffReleaseMetadataJson,
  dotnetVersionConstants,
  goVersionConstants,
  kotlinVersionConstants,
  rustVersionConstants,
  swiftVersionConstants,
} from './release-metadata-checks.js';
import { serializeReleaseMetadata, type ReleaseMetadata } from './generate-release-metadata.js';

describe('verify-release-metadata', () => {
  it('parses generated .NET ProtocolVersion constants', () => {
    const parsed = dotnetVersionConstants(`
public static class ProtocolVersion
{
    public const string Current = "1.2.0";

    private static readonly string[] s_supported =
    {
        "1.0.0",
        "0.9.0",
    };
}
`);
    assert.deepEqual(parsed, {
      current: '1.2.0',
      supported: ['1.0.0', '0.9.0'],
    });
  });

  it('throws on malformed generated .NET version source', () => {
    assert.throws(
      () => dotnetVersionConstants('public static class ProtocolVersion {}'),
      /dotnetVersionConstants/,
    );
  });

  it('parses Rust, Kotlin, Swift, and Go generated version constants', () => {
    assert.deepEqual(
      rustVersionConstants(`
pub const PROTOCOL_VERSION: &str = "1.2.0";
pub const SUPPORTED_PROTOCOL_VERSIONS: &[&str] = &["1.0.0", "0.9.0"];
`),
      { current: '1.2.0', supported: ['1.0.0', '0.9.0'] },
    );
    assert.deepEqual(
      kotlinVersionConstants(`
public const val PROTOCOL_VERSION: String = "1.2.0"
public val SUPPORTED_PROTOCOL_VERSIONS: List<String> = listOf("1.0.0", "0.9.0")
`),
      { current: '1.2.0', supported: ['1.0.0', '0.9.0'] },
    );
    assert.deepEqual(
      swiftVersionConstants(`
public let PROTOCOL_VERSION: String = "1.2.0"
public let SUPPORTED_PROTOCOL_VERSIONS: [String] = ["1.0.0", "0.9.0"]
`),
      { current: '1.2.0', supported: ['1.0.0', '0.9.0'] },
    );
    assert.deepEqual(
      goVersionConstants(`
const ProtocolVersion = "1.2.0"
var supportedProtocolVersions = []string{"1.0.0", "0.9.0"}
`),
      { current: '1.2.0', supported: ['1.0.0', '0.9.0'] },
    );
  });

  it('accepts canonical release-metadata.json with LF or CRLF line endings', () => {
    const expected: ReleaseMetadata = {
      client: 'dotnet',
      packageVersion: '1.1.0',
      supportedProtocolVersions: ['1.0.0', '0.9.0'],
    };
    const canonical = serializeReleaseMetadata(expected);
    assert.deepEqual(
      diffReleaseMetadataJson('dotnet', 'clients/dotnet/release-metadata.json', expected, canonical),
      [],
    );
    assert.deepEqual(
      diffReleaseMetadataJson(
        'dotnet',
        'clients/dotnet/release-metadata.json',
        expected,
        canonical.replaceAll('\n', '\r\n'),
      ),
      [],
    );
  });

  it('reports formatting drift per client independently of other mismatches', () => {
    const expected: ReleaseMetadata = {
      client: 'dotnet',
      packageVersion: '1.1.0',
      supportedProtocolVersions: ['1.0.0', '0.9.0'],
    };
    const compact = JSON.stringify(expected);
    const mismatches = diffReleaseMetadataJson(
      'dotnet',
      'clients/dotnet/release-metadata.json',
      expected,
      compact,
    );
    assert.equal(mismatches.length, 1);
    assert.equal(mismatches[0].client, 'dotnet');
    assert.equal(mismatches[0].source, 'clients/dotnet/release-metadata.json formatting');
  });

  it('reports packageVersion and supportedProtocolVersions mismatches', () => {
    const expected: ReleaseMetadata = {
      client: 'rust',
      packageVersion: '1.1.0',
      supportedProtocolVersions: ['1.0.0', '0.9.0'],
    };
    const stale = JSON.stringify(
      {
        client: 'rust',
        packageVersion: '1.0.0',
        supportedProtocolVersions: ['0.9.0'],
      },
      null,
      2,
    );
    const mismatches = diffReleaseMetadataJson(
      'rust',
      'clients/rust/release-metadata.json',
      expected,
      stale,
    );
    assert.deepEqual(
      mismatches.map((m) => m.source),
      [
        'clients/rust/release-metadata.json packageVersion',
        'clients/rust/release-metadata.json supportedProtocolVersions',
      ],
    );
  });
});
