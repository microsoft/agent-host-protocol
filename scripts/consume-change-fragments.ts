import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

import {
  applyReleaseToChangelog,
  CHANGELOG_TARGETS,
  type ChangelogTarget,
  changelogPathForTarget,
  formatFragmentErrors,
  type ChangeFragment,
  readChangeFragments,
} from './change-fragments.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');

export interface ConsumeOptions {
  readonly version: string;
  readonly date: string;
  readonly dryRun: boolean;
  readonly targets: readonly ChangelogTarget[];
}

export interface ConsumeResult {
  readonly consumedFragmentCount: number;
  readonly updatedTargets: readonly ChangelogTarget[];
}

const USAGE_MESSAGE =
  'Usage: npm run changelog:release -- --version X.Y.Z [--date YYYY-MM-DD] [--targets spec,rust,kotlin,typescript,swift,go,dotnet] [--dry-run]';

class UsageError extends Error {}

function isValidCalendarDate(raw: string): boolean {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(raw);
  if (!match) {
    return false;
  }
  const year = Number(match[1]);
  const month = Number(match[2]);
  const day = Number(match[3]);
  const parsed = new Date(Date.UTC(year, month - 1, day));
  return (
    parsed.getUTCFullYear() === year
    && parsed.getUTCMonth() === month - 1
    && parsed.getUTCDate() === day
  );
}

function parseTargets(raw: string | undefined): readonly ChangelogTarget[] {
  if (!raw) {
    throw new UsageError(USAGE_MESSAGE);
  }
  const targets: ChangelogTarget[] = [];
  const seen = new Set<ChangelogTarget>();
  for (const target of raw.split(',')) {
    if (!(CHANGELOG_TARGETS as readonly string[]).includes(target)) {
      throw new UsageError(USAGE_MESSAGE);
    }
    const typedTarget = target as ChangelogTarget;
    if (seen.has(typedTarget)) {
      throw new UsageError(USAGE_MESSAGE);
    }
    seen.add(typedTarget);
    targets.push(typedTarget);
  }
  if (targets.length === 0) {
    throw new UsageError(USAGE_MESSAGE);
  }
  return targets;
}

export function parseArgs(
  argv: readonly string[],
  defaultDate: string = new Date().toISOString().slice(0, 10),
): ConsumeOptions {
  let version: string | undefined;
  let date: string | undefined = defaultDate;
  let dryRun = false;
  let targets: readonly ChangelogTarget[] = CHANGELOG_TARGETS;

  for (let index = 0; index < argv.length; index++) {
    const arg = argv[index];
    switch (arg) {
      case '--version':
        version = argv[++index];
        break;
      case '--date':
        date = argv[++index];
        break;
      case '--dry-run':
        dryRun = true;
        break;
      case '--targets':
        targets = parseTargets(argv[++index]);
        break;
      default:
        throw new UsageError(USAGE_MESSAGE);
    }
  }

  if (!version || !/^\d+\.\d+\.\d+$/.test(version)) {
    throw new UsageError(USAGE_MESSAGE);
  }
  if (!date || !isValidCalendarDate(date)) {
    throw new UsageError(USAGE_MESSAGE);
  }
  return { version, date, dryRun, targets };
}

function fragmentTouchesTargets(fragment: ChangeFragment, targets: ReadonlySet<ChangelogTarget>): boolean {
  return fragment.targets.some((target) => targets.has(target));
}

function writeRemainingFragment(fragment: ChangeFragment, remainingTargets: readonly ChangelogTarget[]): void {
  const next = {
    type: fragment.type,
    message: fragment.message,
    ...(fragment.details.length > 0 ? { details: fragment.details } : {}),
    targets: remainingTargets,
    ...(fragment.issues.length > 0 ? { issues: fragment.issues } : {}),
  };
  fs.writeFileSync(fragment.filePath, `${JSON.stringify(next, null, 2)}\n`);
}

export function consumeChangeFragments(
  options: ConsumeOptions,
  rootDir: string = ROOT,
): ConsumeResult {
  const { fragments, errors } = readChangeFragments(rootDir);
  if (errors.length > 0) {
    throw new Error(
      `❌ cannot consume invalid change fragments:\n${formatFragmentErrors(errors, rootDir)}`,
    );
  }

  const selectedTargets = new Set(options.targets);
  const fragmentsToConsume = fragments.filter((fragment) => fragmentTouchesTargets(fragment, selectedTargets));
  if (fragmentsToConsume.length === 0) {
    throw new Error(
      '❌ no change fragments found for the selected target(s); refusing to rewrite changelogs',
    );
  }

  // Compute all changelog updates before writing anything to disk so an
  // unreadable or missing changelog file cannot leave earlier targets
  // partially rewritten. Also skip selected targets that have no matching
  // fragments so we never emit an empty release section.
  const plannedUpdates: { target: ChangelogTarget; changelogPath: string; next: string }[] = [];
  for (const target of options.targets) {
    const targetFragments = fragmentsToConsume.filter((fragment) => fragment.targets.includes(target));
    if (targetFragments.length === 0) {
      continue;
    }
    const changelogPath = changelogPathForTarget(target, rootDir);
    const current = fs.readFileSync(changelogPath, 'utf-8');
    const next = applyReleaseToChangelog(current, target, options.version, options.date, targetFragments);
    plannedUpdates.push({ target, changelogPath, next });
  }

  if (!options.dryRun) {
    for (const update of plannedUpdates) {
      fs.writeFileSync(update.changelogPath, update.next);
    }
    for (const fragment of fragments) {
      if (!fragmentTouchesTargets(fragment, selectedTargets)) {
        continue;
      }
      const remainingTargets = fragment.targets.filter((target) => !selectedTargets.has(target));
      if (remainingTargets.length === 0) {
        fs.unlinkSync(fragment.filePath);
      } else {
        writeRemainingFragment(fragment, remainingTargets);
      }
    }
  }

  return {
    consumedFragmentCount: fragmentsToConsume.length,
    updatedTargets: plannedUpdates.map((update) => update.target),
  };
}

function main(): void {
  try {
    const options = parseArgs(process.argv.slice(2));
    const result = consumeChangeFragments(options, ROOT);
    const action = options.dryRun ? 'Would consume' : 'Consumed';
    console.log(
      `${action} ${result.consumedFragmentCount} change fragment(s) for ${options.version} ` +
        `target(s): ${result.updatedTargets.join(', ')}.`,
    );
  } catch (error) {
    console.error(error instanceof Error ? error.message : String(error));
    process.exit(1);
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main();
}
