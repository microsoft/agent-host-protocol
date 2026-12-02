import type { ChildProcess } from 'child_process';
import fs from 'fs';
import path from 'path';

export function waitForExit(child: ChildProcess, label: string): Promise<void> {
  return new Promise((resolve, reject) => {
    child.once('error', reject);
    child.once('close', (code, signal) => {
      if (code === 0) resolve();
      else reject(new Error(`${label} failed (${signal ?? `exit ${code}`})`));
    });
  });
}

/**
 * Keep only top-level sidebar entries matching the versioned doc sections
 * (`/<section>/`), using own-property lookup so prototype keys never leak.
 */
export function filterVersionedSidebar(
  sidebar: Record<string, unknown>,
  sections: readonly string[],
): Record<string, unknown> {
  const filtered: Record<string, unknown> = {};
  for (const section of sections) {
    const key = `/${section}/`;
    if (Object.hasOwn(sidebar, key)) filtered[key] = sidebar[key];
  }
  return filtered;
}

/**
 * Populate a version snapshot in a sibling staging directory and swap it into
 * `<outputRoot>/<version>` only after `populate` completes. If `populate`
 * throws, any existing snapshot is preserved and the staging directory is
 * cleaned up.
 */
export function stageAndSwapVersionDir(
  outputRoot: string,
  version: string,
  populate: (stagingDir: string) => void,
): void {
  const output = path.join(outputRoot, version);
  const staging = fs.mkdtempSync(path.join(outputRoot, `.staging-${version}-`));
  try {
    populate(staging);
    fs.rmSync(output, { recursive: true, force: true });
    fs.renameSync(staging, output);
  } finally {
    fs.rmSync(staging, { recursive: true, force: true });
  }
}

/**
 * Remove stale materialized version subdirectories not listed in `validVersions`.
 * Returns the list of removed directory names (sorted).
 */
export function pruneRemovedVersions(
  outputDir: string,
  validVersions: readonly string[],
): string[] {
  const removed: string[] = [];
  for (const entry of fs.readdirSync(outputDir, { withFileTypes: true })) {
    if (entry.isDirectory() && !validVersions.includes(entry.name)) {
      fs.rmSync(path.join(outputDir, entry.name), { recursive: true, force: true });
      removed.push(entry.name);
    }
  }
  return removed.sort();
}
