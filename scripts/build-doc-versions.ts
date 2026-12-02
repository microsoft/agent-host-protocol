/** Materialize released documentation from git tags for VitePress. */

import { execFileSync, spawn, type ChildProcess } from 'child_process';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { pipeline } from 'stream/promises';
import { fileURLToPath } from 'url';
import { readDocSidebarSource } from './read-doc-sidebar.js';
import {
  STABLE_DOC_VERSIONS,
  VERSIONED_SECTIONS,
  VERSIONS_DIR,
} from '../docs/.vitepress/versions.ts';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const OUTPUT = path.join(ROOT, 'docs', VERSIONS_DIR);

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
  sections: readonly string[] = VERSIONED_SECTIONS,
): Record<string, unknown> {
  const filtered: Record<string, unknown> = {};
  for (const section of sections) {
    const key = `/${section}/`;
    if (Object.hasOwn(sidebar, key)) filtered[key] = sidebar[key];
  }
  return filtered;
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

async function extractTag(tag: string, directory: string): Promise<void> {
  const archive = spawn('git', ['archive', '--format=tar', tag], {
    cwd: ROOT,
    stdio: ['ignore', 'pipe', 'inherit'],
  });
  const extract = spawn('tar', ['-x', '-C', directory], {
    stdio: ['pipe', 'inherit', 'inherit'],
  });
  const pipe = pipeline(archive.stdout!, extract.stdin!).catch((error: unknown) => {
    // Ensure neither side lingers on a broken pipe before settling.
    if (archive.exitCode === null && archive.signalCode === null) archive.kill();
    if (extract.exitCode === null && extract.signalCode === null) extract.kill();
    throw error;
  });
  // Wait for both processes and the pipe before cleaning up the extraction.
  const results = await Promise.allSettled([
    waitForExit(archive, `git archive ${tag}`),
    waitForExit(extract, 'tar'),
    pipe,
  ]);
  for (const result of results) {
    if (result.status === 'rejected') throw result.reason;
  }
}

async function materialize(version: string): Promise<void> {
  const tag = `v${version}`;
  let sha: string;
  try {
    sha = execFileSync('git', ['rev-parse', `${tag}^{commit}`], {
      cwd: ROOT,
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'pipe'],
    }).trim();
  } catch {
    throw new Error(`Cannot resolve documentation tag ${tag}. Run git fetch --tags and try again.`);
  }

  const output = path.join(OUTPUT, version);
  const stamp = path.join(output, '.stamp');
  if (fs.existsSync(stamp) && fs.readFileSync(stamp, 'utf8').trim() === sha) {
    console.log(`[docs:versions] ${version} up to date`);
    return;
  }

  console.log(`[docs:versions] materializing ${version} from ${tag} (${sha.slice(0, 7)})`);
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'ahp-docs-'));
  const staging = fs.mkdtempSync(path.join(OUTPUT, `.staging-${version}-`));
  try {
    await extractTag(tag, directory);
    fs.symlinkSync(path.join(ROOT, 'node_modules'), path.join(directory, 'node_modules'), 'junction');
    execFileSync('npx', ['tsx', 'scripts/generate.ts', '--docs'], {
      cwd: directory,
      stdio: 'inherit',
    });

    const sidebarFile = path.join(directory, 'sidebar.json');
    const sidebarSource = readDocSidebarSource(
      fs.readFileSync(path.join(directory, 'docs/.vitepress/config.mts'), 'utf8'),
    );
    execFileSync('npx', ['tsx', '--eval', `
      import { writeFileSync } from 'node:fs';
      writeFileSync(process.env.AHP_DOCS_SIDEBAR, JSON.stringify(${sidebarSource}));
    `], {
      cwd: directory,
      stdio: 'inherit',
      env: { ...process.env, AHP_DOCS_SIDEBAR: sidebarFile },
    });
    const sidebar = JSON.parse(fs.readFileSync(sidebarFile, 'utf8')) as Record<string, unknown>;
    const filteredSidebar = filterVersionedSidebar(sidebar, VERSIONED_SECTIONS);

    // Stage the complete version tree inside OUTPUT before swapping it into place
    // so a mid-copy failure never leaves a partially materialized version directory.
    for (const section of VERSIONED_SECTIONS) {
      const source = path.join(directory, 'docs', section);
      if (fs.existsSync(source)) fs.cpSync(source, path.join(staging, section), { recursive: true });
    }
    fs.writeFileSync(path.join(staging, 'sidebar.json'), JSON.stringify(filteredSidebar, null, 2) + '\n');
    fs.writeFileSync(path.join(staging, '.stamp'), sha + '\n');

    fs.rmSync(output, { recursive: true, force: true });
    fs.renameSync(staging, output);
  } finally {
    fs.rmSync(directory, { recursive: true, force: true });
    fs.rmSync(staging, { recursive: true, force: true });
  }
}

async function main(): Promise<void> {
  fs.mkdirSync(OUTPUT, { recursive: true });
  for (const version of STABLE_DOC_VERSIONS) await materialize(version);
  for (const removed of pruneRemovedVersions(OUTPUT, STABLE_DOC_VERSIONS)) {
    console.log(`[docs:versions] removed ${removed}`);
  }
}

const isMain = process.argv[1] !== undefined && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (isMain) {
  main().catch((error: unknown) => {
    console.error(`[docs:versions] ${error instanceof Error ? error.message : String(error)}`);
    process.exitCode = 1;
  });
}
