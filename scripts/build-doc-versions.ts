/** Materialize released documentation from git tags for VitePress. */

import { execFileSync, spawn } from 'child_process';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { pipeline } from 'stream/promises';
import { fileURLToPath } from 'url';
import { readDocSidebarSource } from './read-doc-sidebar.js';
import {
  filterVersionedSidebar,
  pruneRemovedVersions,
  stageAndSwapVersionDir,
  waitForExit,
} from './build-doc-versions-lib.js';
import {
  STABLE_DOC_VERSIONS,
  VERSIONED_SECTIONS,
  VERSIONS_DIR,
} from '../docs/.vitepress/versions.ts';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const OUTPUT = path.join(ROOT, 'docs', VERSIONS_DIR);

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
    stageAndSwapVersionDir(OUTPUT, version, (staging) => {
      for (const section of VERSIONED_SECTIONS) {
        const source = path.join(directory, 'docs', section);
        if (fs.existsSync(source)) fs.cpSync(source, path.join(staging, section), { recursive: true });
      }
      fs.writeFileSync(path.join(staging, 'sidebar.json'), JSON.stringify(filteredSidebar, null, 2) + '\n');
      fs.writeFileSync(path.join(staging, '.stamp'), sha + '\n');
    });
  } finally {
    fs.rmSync(directory, { recursive: true, force: true });
  }
}

async function main(): Promise<void> {
  fs.mkdirSync(OUTPUT, { recursive: true });
  for (const version of STABLE_DOC_VERSIONS) await materialize(version);
  for (const removed of pruneRemovedVersions(OUTPUT, STABLE_DOC_VERSIONS)) {
    console.log(`[docs:versions] removed ${removed}`);
  }
}

main().catch((error: unknown) => {
  console.error(`[docs:versions] ${error instanceof Error ? error.message : String(error)}`);
  process.exitCode = 1;
});
