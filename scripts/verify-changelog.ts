/**
 * Verify CHANGELOG entries — Fails CI if any client's CHANGELOG.md is
 * missing a `## [X.Y.Z]` heading matching the current native package
 * version, or if the root CHANGELOG.md is missing one matching the
 * current `PROTOCOL_VERSION`.
 *
 * This complements `verify-release-metadata.ts`:
 *
 *  - `verify-release-metadata` cross-checks the *current* package
 *    version against the generated constants and the metadata file.
 *  - `verify-changelog` checks that whenever someone bumps a version
 *    they also rotate the CHANGELOG. Every per-tag publish workflow
 *    (`publish-spec.yml`, `publish-rust.yml`, `publish-swift.yml`) and
 *    the ADO publish pipelines for Kotlin/TypeScript re-run this script
 *    as a release-time gate, on top of the same check in `ci.yml` for
 *    every PR. Defense in depth: a release artifact can't ship with a
 *    missing CHANGELOG heading regardless of which entry path triggered
 *    the publish.
 *
 * The check is intentionally lenient about the rest of the heading line
 * (e.g. ` — YYYY-MM-DD` or ` — Unreleased`) — only the version-bracket
 * part is matched. That way the `[Unreleased]` → `[0.2.0]` rotation
 * style and the strict `[0.2.0] — 2026-05-27` style both pass.
 */

import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { Project } from 'ts-morph';

import { readProtocolVersions } from './read-protocol-versions.js';
import { findUnlinkedIssueReferences, REPO_ISSUES_URL } from './change-fragments.js';
import { changelogBodyHasHeading, changelogVersionFor } from './changelog-checks.js';
import {
  readKotlinPackageVersion,
  readRustPackageVersion,
  readSwiftPackageVersion,
  readTypeScriptPackageVersion,
  readGoPackageVersion,
  readDotnetPackageVersion,
} from './generate-release-metadata.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const TYPES_DIR = path.join(ROOT, 'types');

interface ChangelogTarget {
  readonly label: string;
  readonly version: string;
  readonly changelogPath: string;
  /**
   * Free-form note appended to the failure message — typically a
   * one-line nudge about how to recover (which file to edit, which
   * workflow enforces the same rule at publish time, etc.).
   */
  readonly hint: string;
}

function main(): void {
  const project = new Project({
    tsConfigFilePath: path.join(TYPES_DIR, 'tsconfig.json'),
  });
  const { current: specVersion } = readProtocolVersions(project);

  const targets: ChangelogTarget[] = [
    {
      label: 'spec',
      version: specVersion,
      changelogPath: path.join(ROOT, 'CHANGELOG.md'),
      hint:
        'Bump types/version/registry.ts PROTOCOL_VERSION? Add a matching ' +
        '## [X.Y.Z] heading to CHANGELOG.md before merging. The spec ' +
        'publish workflow re-validates the same check at tag time.',
    },
    {
      label: 'rust',
      version: readRustPackageVersion(
        fs.readFileSync(path.join(ROOT, 'clients', 'rust', 'Cargo.toml'), 'utf-8'),
      ),
      changelogPath: path.join(ROOT, 'clients', 'rust', 'CHANGELOG.md'),
      hint:
        'Bumped [workspace.package].version in clients/rust/Cargo.toml? ' +
        'Add a matching ## [X.Y.Z] heading to clients/rust/CHANGELOG.md.',
    },
    {
      label: 'kotlin',
      version: readKotlinPackageVersion(
        fs.readFileSync(
          path.join(ROOT, 'clients', 'kotlin', 'gradle.properties'),
          'utf-8',
        ),
      ),
      changelogPath: path.join(ROOT, 'clients', 'kotlin', 'CHANGELOG.md'),
      hint:
        'Bumped VERSION_NAME in clients/kotlin/gradle.properties? Add a ' +
        'matching ## [X.Y.Z] heading to clients/kotlin/CHANGELOG.md ' +
        '(use the bare version, not the -SNAPSHOT suffix).',
    },
    {
      label: 'swift',
      version: readSwiftPackageVersion(
        fs.readFileSync(path.join(ROOT, 'clients', 'swift', 'VERSION'), 'utf-8'),
      ),
      changelogPath: path.join(ROOT, 'clients', 'swift', 'CHANGELOG.md'),
      hint:
        'Bumped clients/swift/VERSION? Add a matching ## [X.Y.Z] heading ' +
        'to clients/swift/CHANGELOG.md before tagging.',
    },
    {
      label: 'typescript',
      version: readTypeScriptPackageVersion(
        fs.readFileSync(
          path.join(ROOT, 'clients', 'typescript', 'package.json'),
          'utf-8',
        ),
      ),
      changelogPath: path.join(ROOT, 'clients', 'typescript', 'CHANGELOG.md'),
      hint:
        'Bumped clients/typescript/package.json version? Add a matching ' +
        '## [X.Y.Z] heading to clients/typescript/CHANGELOG.md. ' +
        'TypeScript publishes via the ADO pipeline at ' +
        'clients/typescript/pipeline.yml; this CI check is the only ' +
        '"no release without a changelog entry" gate, so it must pass ' +
        'on main before publishPackage is toggled.',
    },
    {
      label: 'go',
      version: readGoPackageVersion(
        fs.readFileSync(path.join(ROOT, 'clients', 'go', 'VERSION'), 'utf-8'),
      ),
      changelogPath: path.join(ROOT, 'clients', 'go', 'CHANGELOG.md'),
      hint:
        'Bumped clients/go/VERSION? Add a matching ## [X.Y.Z] heading ' +
        'to clients/go/CHANGELOG.md before tagging clients/go/vX.Y.Z.',
    },
    {
      label: 'dotnet',
      version: readDotnetPackageVersion(
        fs.readFileSync(path.join(ROOT, 'clients', 'dotnet', 'VERSION'), 'utf-8'),
      ),
      changelogPath: path.join(ROOT, 'clients', 'dotnet', 'CHANGELOG.md'),
      hint:
        'Bumped clients/dotnet/VERSION? Add a matching ## [X.Y.Z] heading ' +
        'to clients/dotnet/CHANGELOG.md before tagging dotnet/vX.Y.Z.',
    },
  ];

  const failures: { target: ChangelogTarget; relative: string; expectedVersion: string }[] = [];
  const unlinkedIssues: { relative: string; line: number; reference: string }[] = [];
  for (const target of targets) {
    const expectedVersion = changelogVersionFor(target.version);
    const relative = path.relative(ROOT, target.changelogPath);
    if (!fs.existsSync(target.changelogPath)) {
      failures.push({
        target,
        relative,
        expectedVersion,
      });
      continue;
    }
    const body = fs.readFileSync(target.changelogPath, 'utf-8');
    if (!changelogBodyHasHeading(body, expectedVersion)) {
      failures.push({
        target,
        relative,
        expectedVersion,
      });
    }
    for (const match of findUnlinkedIssueReferences(body.replace(/\r\n/g, '\n').split('\n'))) {
      unlinkedIssues.push({ relative, line: match.line, reference: match.reference });
    }
  }

  if (failures.length > 0 || unlinkedIssues.length > 0) {
    console.error('❌ CHANGELOG verification failed:');
    for (const { target, relative, expectedVersion } of failures) {
      console.error(
        `  [${target.label}] ${relative} is missing a '## [${expectedVersion}]' heading`,
      );
      console.error(`    hint: ${target.hint}`);
    }
    for (const { relative, line, reference } of unlinkedIssues) {
      console.error(
        `  ${relative}:${line} contains unlinked issue/PR reference ${reference} — link it as [${reference}](${REPO_ISSUES_URL}/${reference.slice(1)})`,
      );
    }
    process.exit(1);
  }

  console.log(
    `✅ CHANGELOG verification passed for: ${targets
      .map((t) => `${t.label}=${changelogVersionFor(t.version)}`)
      .join(', ')}`,
  );
}

main();
