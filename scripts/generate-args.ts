export const KNOWN_FLAGS = new Set([
  '--docs',
  '--schema',
  '--action-origin',
  '--swift',
  '--rust',
  '--kotlin',
  '--typescript',
  '--go',
  '--dotnet',
  '--metadata',
  '--allow-missing-formatter',
]);

export interface GenerateOptions {
  readonly docsOnly: boolean;
  readonly schemaOnly: boolean;
  readonly actionOriginOnly: boolean;
  readonly swiftOnly: boolean;
  readonly rustOnly: boolean;
  readonly kotlinOnly: boolean;
  readonly typescriptOnly: boolean;
  readonly goOnly: boolean;
  readonly dotnetOnly: boolean;
  readonly metadataOnly: boolean;
  readonly allowMissingFormatter: boolean;
  readonly generateAll: boolean;
}

/** Parse and validate CLI flags for `scripts/generate.ts`. */
export function parseGenerateArgs(args: readonly string[]): GenerateOptions {
  const unknown = args.filter(arg => !KNOWN_FLAGS.has(arg));
  if (unknown.length > 0) {
    throw new Error(
      `Unknown generate flag(s): ${unknown.join(', ')}. ` +
      `Supported flags: ${[...KNOWN_FLAGS].join(', ')}.`,
    );
  }

  const docsOnly = args.includes('--docs');
  const schemaOnly = args.includes('--schema');
  const actionOriginOnly = args.includes('--action-origin');
  const swiftOnly = args.includes('--swift');
  const rustOnly = args.includes('--rust');
  const kotlinOnly = args.includes('--kotlin');
  const typescriptOnly = args.includes('--typescript');
  const goOnly = args.includes('--go');
  const dotnetOnly = args.includes('--dotnet');
  const metadataOnly = args.includes('--metadata');
  const allowMissingFormatter = args.includes('--allow-missing-formatter');
  const generateAll =
    !docsOnly &&
    !schemaOnly &&
    !actionOriginOnly &&
    !swiftOnly &&
    !rustOnly &&
    !kotlinOnly &&
    !typescriptOnly &&
    !goOnly &&
    !dotnetOnly &&
    !metadataOnly;

  return {
    docsOnly,
    schemaOnly,
    actionOriginOnly,
    swiftOnly,
    rustOnly,
    kotlinOnly,
    typescriptOnly,
    goOnly,
    dotnetOnly,
    metadataOnly,
    allowMissingFormatter,
    generateAll,
  };
}
