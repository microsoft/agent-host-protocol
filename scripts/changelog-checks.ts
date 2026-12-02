import { nextFenceState, type FenceState } from './change-fragments.js';

/**
 * Check whether a CHANGELOG markdown body contains a top-level `## [X.Y.Z]`
 * release heading outside fenced code blocks.
 */
export function changelogBodyHasHeading(body: string, version: string): boolean {
  // Escape regex metacharacters in the version (e.g. the dot in `0.2.0`
  // and the hyphen in `-SNAPSHOT`) so an unusual version string can't
  // produce false matches.
  const escaped = version.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const headingPattern = new RegExp(`^## \\[${escaped}\\](?:\\s|$)`);

  let openFence: FenceState | undefined;
  for (const line of body.replace(/\r\n/g, '\n').split('\n')) {
    const fenceStep = nextFenceState(line, openFence);
    openFence = fenceStep.fence;
    if (fenceStep.isFenceLine || openFence) {
      continue;
    }
    if (headingPattern.test(line)) {
      return true;
    }
  }
  return false;
}

/**
 * Normalize a native package version into the version string that
 * should appear in the CHANGELOG. Currently this only strips Maven's
 * `-SNAPSHOT` suffix — between Kotlin releases, `VERSION_NAME` lives
 * at `X.Y.Z-SNAPSHOT` but the CHANGELOG entry is for the upcoming
 * `X.Y.Z` release (per Keep a Changelog convention).
 *
 * Other SemVer pre-release identifiers (e.g. `-beta.1`, `-rc.2`) are
 * left alone — those *are* shippable, distinct versions and should
 * have their own CHANGELOG entries.
 */
export function changelogVersionFor(rawVersion: string): string {
  return rawVersion.endsWith('-SNAPSHOT')
    ? rawVersion.slice(0, -'-SNAPSHOT'.length)
    : rawVersion;
}
