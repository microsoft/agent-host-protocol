import {
  serializeReleaseMetadata,
  type ReleaseMetadata,
} from './generate-release-metadata.js';

export interface Mismatch {
  readonly client?: string;
  readonly source: string;
  readonly expected: unknown;
  readonly actual: unknown;
}

/** Extracts `pub const PROTOCOL_VERSION: &str = "x.y.z";` from version.rs. */
export function rustVersionConstants(source: string): { current: string; supported: string[] } {
  const cur = source.match(/pub const PROTOCOL_VERSION: &str = "([^"]+)"/);
  const sup = source.match(
    /pub const SUPPORTED_PROTOCOL_VERSIONS: &\[&str\]\s*=\s*&\[([^\]]*)\]/,
  );
  if (!cur || !sup) {
    throw new Error('rustVersionConstants: failed to parse version.rs');
  }
  const supported = [...sup[1].matchAll(/"([^"]+)"/g)].map((m) => m[1]);
  return { current: cur[1], supported };
}

/** Extracts the Kotlin constants from Version.generated.kt. */
export function kotlinVersionConstants(source: string): { current: string; supported: string[] } {
  const cur = source.match(/public const val PROTOCOL_VERSION: String = "([^"]+)"/);
  const sup = source.match(
    /public val SUPPORTED_PROTOCOL_VERSIONS: List<String> = listOf\(([\s\S]*?)\)/,
  );
  if (!cur || !sup) {
    throw new Error('kotlinVersionConstants: failed to parse Version.generated.kt');
  }
  const supported = [...sup[1].matchAll(/"([^"]+)"/g)].map((m) => m[1]);
  return { current: cur[1], supported };
}

/** Extracts the Swift constants from Version.generated.swift. */
export function swiftVersionConstants(source: string): { current: string; supported: string[] } {
  const cur = source.match(/public let PROTOCOL_VERSION: String = "([^"]+)"/);
  const sup = source.match(
    /public let SUPPORTED_PROTOCOL_VERSIONS: \[String\] = \[([\s\S]*?)\]/,
  );
  if (!cur || !sup) {
    throw new Error('swiftVersionConstants: failed to parse Version.generated.swift');
  }
  const supported = [...sup[1].matchAll(/"([^"]+)"/g)].map((m) => m[1]);
  return { current: cur[1], supported };
}

/** Extracts the Go constants from version.generated.go. */
export function goVersionConstants(source: string): { current: string; supported: string[] } {
  const cur = source.match(/const ProtocolVersion\s*=\s*"([^"]+)"/);
  // supportedProtocolVersions is declared as a `var ... = []string{ ... }` slice
  // literal; capture every quoted entry inside the braces.
  const sup = source.match(
    /var supportedProtocolVersions\s*=\s*\[\]string\{([\s\S]*?)\}/,
  );
  if (!cur || !sup) {
    throw new Error('goVersionConstants: failed to parse version.generated.go');
  }
  const supported = [...sup[1].matchAll(/"([^"]+)"/g)].map((m) => m[1]);
  return { current: cur[1], supported };
}

/** Extracts the .NET constants from Version.generated.cs. */
export function dotnetVersionConstants(source: string): { current: string; supported: string[] } {
  const cur = source.match(/public const string Current\s*=\s*"([^"]+)"/);
  const sup = source.match(
    /private static readonly string\[\] s_supported\s*=\s*\{([\s\S]*?)\}/,
  );
  if (!cur || !sup) {
    throw new Error('dotnetVersionConstants: failed to parse Version.generated.cs');
  }
  const supported = [...sup[1].matchAll(/"([^"]+)"/g)].map((m) => m[1]);
  return { current: cur[1], supported };
}

export function arraysEqual(a: readonly string[], b: readonly string[]): boolean {
  if (a.length !== b.length) return false;
  for (let i = 0; i < a.length; i++) {
    if (a[i] !== b[i]) return false;
  }
  return true;
}

/** Compares one client's serialized `release-metadata.json` against the expected payload. */
export function diffReleaseMetadataJson(
  client: string,
  relativePath: string,
  expected: ReleaseMetadata,
  actualSerialized: string,
): Mismatch[] {
  const expectedSerialized = serializeReleaseMetadata(expected);
  const normalizedActual = actualSerialized.replaceAll('\r\n', '\n');
  if (expectedSerialized === normalizedActual) {
    return [];
  }

  const clientMismatches: Mismatch[] = [];
  // Parse the actual file for a more useful diff in the error message.
  let actualParsed: Partial<ReleaseMetadata> = {};
  try {
    actualParsed = JSON.parse(normalizedActual) as Partial<ReleaseMetadata>;
  } catch {
    // Leave actualParsed empty; the full-text mismatch is still reported below.
  }
  if (actualParsed.packageVersion !== expected.packageVersion) {
    clientMismatches.push({
      client,
      source: `${relativePath} packageVersion`,
      expected: expected.packageVersion,
      actual: actualParsed.packageVersion,
    });
  }
  if (
    !Array.isArray(actualParsed.supportedProtocolVersions) ||
    !arraysEqual(
      actualParsed.supportedProtocolVersions as string[],
      expected.supportedProtocolVersions,
    )
  ) {
    clientMismatches.push({
      client,
      source: `${relativePath} supportedProtocolVersions`,
      expected: expected.supportedProtocolVersions,
      actual: actualParsed.supportedProtocolVersions,
    });
  }
  if (clientMismatches.length === 0) {
    // Whitespace/formatting/other-field drift only — still a CI failure since the
    // file is supposed to be regenerated-and-committed verbatim.
    clientMismatches.push({
      client,
      source: `${relativePath} formatting`,
      expected: 'regenerated output',
      actual: 'on-disk content differs from `npm run generate:metadata`',
    });
  }
  return clientMismatches;
}
