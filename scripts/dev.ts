/**
 * Dev server — watches types/ for changes, regenerates docs, and runs VitePress dev server.
 */

import { spawn, type ChildProcess } from 'child_process';
import { watch } from 'fs';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const TYPES_DIR = path.join(ROOT, 'types');

/**
 * Returns true if a changed path relative to `types/` should trigger doc
 * regeneration. Ignores non-TypeScript files, test files, `test-cases`
 * fixtures, and `*.generated.ts` outputs (which regeneration itself writes,
 * avoiding a watch/regenerate feedback loop).
 */
export function shouldTriggerRegenerate(filename: string | null | undefined): boolean {
  if (!filename) return false;
  const normalized = filename.replace(/\\/g, '/');
  if (!normalized.endsWith('.ts')) return false;
  if (normalized.endsWith('.generated.ts')) return false;
  if (normalized.endsWith('.test.ts')) return false;
  const segments = normalized.split('/');
  if (segments.includes('test-cases')) return false;
  return true;
}

export interface RegeneratorProcess {
  on(event: 'close', listener: (code: number | null) => void): this;
  on(event: 'error', listener: (error: Error) => void): this;
  kill(signal?: NodeJS.Signals): boolean;
}

export interface Regenerator {
  trigger(): void;
  stop(signal?: NodeJS.Signals): void;
}

/**
 * Coordinates serialized doc regeneration runs: coalesces overlapping triggers
 * into a single queued follow-up run, recovers cleanly if spawning fails with
 * an `error` event, and cancels queued/active runs on shutdown.
 */
export function createRegenerator(
  spawnGenerate: () => RegeneratorProcess,
  log: { info: (message: string) => void; error: (message: string) => void } = {
    info: message => console.log(message),
    error: message => console.error(message),
  },
): Regenerator {
  let generating = false;
  let queued = false;
  let stopped = false;
  let current: RegeneratorProcess | null = null;

  function trigger(): void {
    if (stopped) return;
    if (generating) {
      queued = true;
      return;
    }
    generating = true;
    log.info('\x1b[36m[dev]\x1b[0m types changed — regenerating docs...');

    const proc = spawnGenerate();
    current = proc;
    let settled = false;

    const finish = (failed: boolean, detail: string): void => {
      if (settled) return;
      settled = true;
      generating = false;
      current = null;
      if (failed) {
        log.error(`\x1b[31m[dev]\x1b[0m generation failed (${detail})`);
      } else {
        log.info('\x1b[36m[dev]\x1b[0m docs regenerated ✓');
      }
      if (queued && !stopped) {
        queued = false;
        trigger();
      }
    };

    proc.on('close', (code) => {
      finish(code !== 0, `exit ${code}`);
    });
    proc.on('error', (error) => {
      finish(true, error.message);
    });
  }

  function stop(signal?: NodeJS.Signals): void {
    stopped = true;
    queued = false;
    current?.kill(signal);
    current = null;
  }

  return { trigger, stop };
}

function main(): void {
  const regenerator = createRegenerator(
    () =>
      spawn('npx tsx scripts/generate.ts --docs', {
        cwd: ROOT,
        stdio: 'inherit',
        shell: true,
      }) as ChildProcess,
  );

  // Initial generation
  console.log('\x1b[36m[dev]\x1b[0m initial generation...');
  const initial = spawn('npx tsx scripts/generate.ts && npx tsx scripts/build-doc-versions.ts', {
    cwd: ROOT,
    stdio: 'inherit',
    shell: true,
  });

  initial.on('error', (error) => {
    console.error('\x1b[31m[dev]\x1b[0m initial generation failed:', error.message);
    process.exit(1);
  });

  initial.on('close', (code) => {
    if (code !== 0) {
      console.error('\x1b[31m[dev]\x1b[0m initial generation failed');
      process.exit(1);
    }

    // Start VitePress dev server
    console.log('\x1b[36m[dev]\x1b[0m starting VitePress dev server...');
    const vitepress = spawn('npx vitepress dev docs', {
      cwd: ROOT,
      stdio: 'inherit',
      shell: true,
    });

    // Watch types/ directory for changes
    console.log('\x1b[36m[dev]\x1b[0m watching types/ for changes...');
    let debounceTimer: ReturnType<typeof setTimeout> | null = null;

    const watcher = watch(TYPES_DIR, { recursive: true }, (_event, filename) => {
      if (!shouldTriggerRegenerate(filename)) return;
      if (debounceTimer) clearTimeout(debounceTimer);
      debounceTimer = setTimeout(() => regenerator.trigger(), 200);
    });

    const shutdown = (signal?: NodeJS.Signals): void => {
      if (debounceTimer) {
        clearTimeout(debounceTimer);
        debounceTimer = null;
      }
      watcher.close();
      regenerator.stop(signal);
      if (signal) {
        vitepress.kill(signal);
      }
    };

    vitepress.on('error', (error) => {
      console.error('\x1b[31m[dev]\x1b[0m VitePress dev server failed:', error.message);
      shutdown();
      process.exit(1);
    });

    vitepress.on('close', (code) => {
      shutdown();
      process.exit(code ?? 0);
    });

    // Forward signals to VitePress and clean up watcher/regenerator
    for (const signal of ['SIGINT', 'SIGTERM'] as const) {
      process.on(signal, () => {
        shutdown(signal);
        process.exit();
      });
    }
  });
}

function isDirectExecution(): boolean {
  const entry = process.argv[1];
  return entry !== undefined && import.meta.url === pathToFileURL(path.resolve(entry)).href;
}

if (isDirectExecution()) {
  main();
}
