/**
 * Verify release metadata — Cross-checks four independent sources to
 * catch drift between any of them. Exits non-zero (and prints a
 * machine-friendly summary) on the first mismatch.
 *
 * The four sources, per client:
 *
 *   1. Native package version (Cargo.toml / gradle.properties /
 *      package.json / clients/{swift,go,dotnet}/VERSION).
 *   2. `release-metadata.json` (`packageVersion`,
 *      `supportedProtocolVersions`).
 *   3. Generated `Version.generated.*` / `version.rs` source files
 *      (`PROTOCOL_VERSION` and `SUPPORTED_PROTOCOL_VERSIONS` constants).
 *   4. Canonical `types/version/registry.ts` (`PROTOCOL_VERSION`,
 *      `SUPPORTED_PROTOCOL_VERSIONS`).
 *
 * Run via `npm run verify:release-metadata` (also wired into `npm test`).
 *
 * CI invokes this after the per-language drift checks in `ci.yml`, so by
 * the time this runs the generated source files are already known to
 * match the canonical registry. This script's primary job is to catch
 * stale `release-metadata.json` files and mismatches between the native
 * package version files and what's recorded in the metadata.
 */

import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { Project } from 'ts-morph';

import { readProtocolVersions } from './read-protocol-versions.js';
import {
  computeReleaseMetadata,
  RELEASE_METADATA_CLIENTS,
  releaseMetadataPath,
} from './generate-release-metadata.js';
import {
  arraysEqual,
  diffReleaseMetadataJson,
  dotnetVersionConstants,
  goVersionConstants,
  kotlinVersionConstants,
  rustVersionConstants,
  swiftVersionConstants,
  type Mismatch,
} from './release-metadata-checks.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const TYPES_DIR = path.join(ROOT, 'types');

const RUST_VERSION_FILE = path.join(
  ROOT,
  'clients',
  'rust',
  'crates',
  'ahp-types',
  'src',
  'version.rs',
);
const KOTLIN_VERSION_FILE = path.join(
  ROOT,
  'clients',
  'kotlin',
  'src',
  'main',
  'kotlin',
  'com',
  'microsoft',
  'agenthostprotocol',
  'generated',
  'Version.generated.kt',
);
const SWIFT_VERSION_FILE = path.join(
  ROOT,
  'clients',
  'swift',
  'AgentHostProtocol',
  'Sources',
  'AgentHostProtocol',
  'Generated',
  'Version.generated.swift',
);
const GO_VERSION_FILE = path.join(
  ROOT,
  'clients',
  'go',
  'ahptypes',
  'version.generated.go',
);
const DOTNET_VERSION_FILE = path.join(
  ROOT,
  'clients',
  'dotnet',
  'src',
  'AgentHostProtocol.Abstractions',
  'Generated',
  'Version.generated.cs',
);
const TS_REGISTRY_FILE = path.join(ROOT, 'types', 'version', 'registry.ts');

function fail(mismatches: readonly Mismatch[]): never {
  console.error('❌ release-metadata verification failed:');
  for (const m of mismatches) {
    const tag = m.client ? `[${m.client}] ` : '';
    console.error(`  ${tag}${m.source}`);
    console.error(`    expected: ${JSON.stringify(m.expected)}`);
    console.error(`    actual:   ${JSON.stringify(m.actual)}`);
  }
  console.error('');
  console.error(
    "Hint: run `npm run generate:metadata` and commit the result, " +
      'and re-run the per-language generator (e.g. `npm run generate:rust`) ' +
      'if a Version.generated.* file is out of date.',
  );
  process.exit(1);
}

function main(): void {
  // Load the ts-morph project from the canonical tsconfig so the same
  // include rules used by the generators apply here.
  const project = new Project({
    tsConfigFilePath: path.join(TYPES_DIR, 'tsconfig.json'),
  });

  const { current: registryCurrent, supported: registrySupported } = readProtocolVersions(project);

  const mismatches: Mismatch[] = [];

  // ── Check 1: generated Version.* files match the registry ──────────────
  // (CI's per-language drift checks already catch this when they run, but
  // checking here too keeps `npm test` self-contained for local devs.)
  const generatedSources = [
    { lang: 'rust', file: RUST_VERSION_FILE, parse: rustVersionConstants },
    { lang: 'kotlin', file: KOTLIN_VERSION_FILE, parse: kotlinVersionConstants },
    { lang: 'swift', file: SWIFT_VERSION_FILE, parse: swiftVersionConstants },
    { lang: 'go', file: GO_VERSION_FILE, parse: goVersionConstants },
    { lang: 'dotnet', file: DOTNET_VERSION_FILE, parse: dotnetVersionConstants },
  ] as const;
  for (const { lang, file, parse } of generatedSources) {
    if (!fs.existsSync(file)) {
      mismatches.push({
        client: lang,
        source: `${path.relative(ROOT, file)} missing`,
        expected: 'file present',
        actual: 'file absent',
      });
      continue;
    }
    const parsed = parse(fs.readFileSync(file, 'utf-8'));
    if (parsed.current !== registryCurrent) {
      mismatches.push({
        client: lang,
        source: `${path.relative(ROOT, file)} PROTOCOL_VERSION`,
        expected: registryCurrent,
        actual: parsed.current,
      });
    }
    if (!arraysEqual(parsed.supported, registrySupported)) {
      mismatches.push({
        client: lang,
        source: `${path.relative(ROOT, file)} SUPPORTED_PROTOCOL_VERSIONS`,
        expected: registrySupported,
        actual: parsed.supported,
      });
    }
  }

  // ── Check 2: release-metadata.json files match expected payload ────────
  for (const client of RELEASE_METADATA_CLIENTS) {
    const metaPath = releaseMetadataPath(client, ROOT);
    if (!fs.existsSync(metaPath)) {
      mismatches.push({
        client,
        source: `${path.relative(ROOT, metaPath)} missing`,
        expected: 'file present',
        actual: 'file absent',
      });
      continue;
    }
    const expected = computeReleaseMetadata(client, ROOT, registrySupported);
    // Git may materialize text files with CRLF on Windows agents. Compare the
    // JSON's canonical formatting independently of checkout line endings.
    const actualSerialized = fs.readFileSync(metaPath, 'utf-8');
    mismatches.push(
      ...diffReleaseMetadataJson(
        client,
        path.relative(ROOT, metaPath),
        expected,
        actualSerialized,
      ),
    );
  }

  // ── Defensive: catch a broken registry parse ───────────────────────────
  if (!fs.existsSync(TS_REGISTRY_FILE)) {
    mismatches.push({
      source: `${path.relative(ROOT, TS_REGISTRY_FILE)} missing`,
      expected: 'file present',
      actual: 'file absent',
    });
  }

  if (mismatches.length > 0) {
    fail(mismatches);
  }

  console.log(
    `✅ release-metadata verification passed: PROTOCOL_VERSION=${registryCurrent}, ` +
      `SUPPORTED_PROTOCOL_VERSIONS=[${registrySupported.join(', ')}]`,
  );
}

main();
