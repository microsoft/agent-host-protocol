import { consumeChangeFragments, parseArgs, ROOT } from './consume-change-fragments-lib.js';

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

main();
