/**
 * TypeScript Client Generator — Copies the canonical TypeScript protocol
 * sources under `types/` into the TypeScript client source tree at
 * `clients/typescript/src/types/`, prepending a generated-file banner to
 * each emitted file.
 *
 * Unlike the Rust and Swift generators (which translate the TypeScript
 * source into a different language and commit the result), this output is
 * a literal copy and is intentionally **not** committed. The destination
 * directory is gitignored in `clients/typescript/.gitignore`; CI and the
 * documented dev flow regenerate it from the canonical sources.
 *
 * Before copying, the generator runs `generateActionOrigin` so the
 * derived `action-origin.generated.ts` file in `types/` is current. This
 * makes `npm run generate:typescript` self-contained — running just that
 * single script produces correct output even if other generators
 * (`--swift`, `--rust`, default `npm run generate`) were not run first.
 *
 * Sources are resolved against `types/tsconfig.json` so the include/exclude
 * rules stay consistent with what the rest of the toolchain treats as
 * "protocol code" — in particular, `*.test.ts` files and `test-cases/`
 * fixtures are excluded.
 *
 * `clients/typescript/src/types/` is wiped before the copy so files that
 * have been removed from `types/` do not linger in the output.
 *
 * Output: clients/typescript/src/types/**\/*.ts
 */

import { Project, SourceFile } from 'ts-morph';
import fs from 'fs';
import path from 'path';
import { generateActionOrigin } from './generate-action-origin.js';
import { generateWindowExempt } from './read-window-exempt.js';

const GENERATED_BANNER = `// Generated from types/*.ts — do not edit.
// Regenerate with: npm run generate:typescript
`;

const COPY_BANNER_MARKER = '// Generated from types/*.ts — do not edit.';

function ensureDir(dir: string): void {
  fs.mkdirSync(dir, { recursive: true });
}

function rmDirContents(dir: string): void {
  if (!fs.existsSync(dir)) return;
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      fs.rmSync(full, { recursive: true, force: true });
    } else {
      fs.rmSync(full, { force: true });
    }
  }
}

/**
 * Returns true if the given source file path should be emitted into the
 * generated TypeScript client. Excludes paths outside `typesDir`, test files,
 * and `test-cases` fixtures at any nesting depth so the published client
 * mirrors what the rest of the toolchain treats as protocol code.
 */
export function shouldEmitProtocolFile(filePath: string, typesDir: string): boolean {
  const rel = path.relative(typesDir, filePath);
  if (!rel || rel === '..' || rel.startsWith(`..${path.sep}`) || path.isAbsolute(rel)) {
    return false;
  }
  if (rel.endsWith('.test.ts')) return false;
  const segments = rel.split(/[\\/]/);
  if (segments.includes('test-cases')) return false;
  return true;
}

function shouldEmit(sf: SourceFile, typesDir: string): boolean {
  return shouldEmitProtocolFile(sf.getFilePath(), typesDir);
}

/**
 * Generate the TypeScript client source mirror under
 * `clients/typescript/src/types/`.
 *
 * `project` is the shared ts-morph project; `typesDir` is the absolute
 * path of the canonical `types/` directory the project was loaded from.
 * Passing `typesDir` explicitly avoids depending on the non-standard
 * `configFilePath` field that ts-morph adds to the resolved
 * `CompilerOptions` (it is not part of the TypeScript public API).
 *
 * Before copying, the generator runs the action-origin generator to
 * ensure the derived `types/action-origin.generated.ts` is current —
 * this makes `npm run generate:typescript` self-contained when invoked
 * alone.
 *
 * File contents are read from disk rather than from ts-morph's in-memory
 * copy so that the freshly-written `action-origin.generated.ts` is picked
 * up with its final contents.
 */
export function generateTypeScriptClient(project: Project, typesDir: string, outDir: string): void {
  // Refresh the derived action-origin file so the published client
  // doesn't carry stale `RootAction` / `SessionAction` / `TerminalAction`
  // / `ChangesetAction` unions when only `--typescript` is invoked.
  generateActionOrigin(project, typesDir);
  generateWindowExempt(project, typesDir);

  const sources = project.getSourceFiles().filter(sf => shouldEmit(sf, typesDir));

  // Read and prepare all outputs before clearing `outDir` so a missing or
  // unreadable source file fails without leaving `outDir` wiped.
  const staged = sources.map(sf => {
    const rel = path.relative(typesDir, sf.getFilePath());
    const destPath = path.join(outDir, rel);
    const raw = fs.readFileSync(sf.getFilePath(), 'utf-8');
    const content = raw.startsWith(COPY_BANNER_MARKER)
      ? raw
      : `${GENERATED_BANNER}\n${raw}`;
    return { destPath, content };
  });

  rmDirContents(outDir);
  ensureDir(outDir);

  for (const { destPath, content } of staged) {
    ensureDir(path.dirname(destPath));
    fs.writeFileSync(destPath, content);
  }
}
