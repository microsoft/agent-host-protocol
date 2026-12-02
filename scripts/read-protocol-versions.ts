/**
 * Shared helper for the protocol type generators: read the
 * `PROTOCOL_VERSION` string and the `SUPPORTED_PROTOCOL_VERSIONS` array
 * from `types/version/registry.ts` using ts-morph AST traversal so the
 * Rust/Kotlin/Swift generators don't each re-derive them from source
 * text.
 *
 * Returns plain strings for downstream code-emit. Throws if either
 * symbol is missing or has an unexpected shape so that a refactor of
 * `registry.ts` fails the generator loudly rather than silently
 * producing stale or empty output.
 */

import { Node, Project } from 'ts-morph';

/** Parsed values from `types/version/registry.ts`. */
export interface ProtocolVersions {
  /** Value of `PROTOCOL_VERSION` ("the version new code speaks"). */
  readonly current: string;
  /**
   * Every entry of `SUPPORTED_PROTOCOL_VERSIONS`, in source order
   * (most-preferred-first). Guaranteed non-empty.
   */
  readonly supported: readonly string[];
}

/**
 * Read the protocol version constants from `types/version/registry.ts`.
 * Throws if the registry source file is not present in `project`, or if
 * either constant is missing or has an unexpected shape. Released baselines
 * may differ from the development version. Callers building a partial project must include
 * `types/version/registry.ts` among the source files.
 */
export function readProtocolVersions(project: Project): ProtocolVersions {
  const sf = project
    .getSourceFiles()
    .find((f) => f.getFilePath().endsWith('/version/registry.ts'));
  if (!sf) {
    throw new Error(
      'readProtocolVersions: could not locate types/version/registry.ts in project',
    );
  }

  let current: string | undefined;
  let supported: string[] | undefined;

  for (const decl of sf.getVariableDeclarations()) {
    const name = decl.getName();
    if (name === 'PROTOCOL_VERSION') {
      current = stringLiteralValue(decl.getInitializer());
    } else if (name === 'SUPPORTED_PROTOCOL_VERSIONS') {
      supported = stringArrayValues(decl.getInitializer());
    }
  }

  if (!current) {
    throw new Error(
      'readProtocolVersions: PROTOCOL_VERSION missing or not a string literal',
    );
  }
  if (!supported || supported.length === 0) {
    throw new Error(
      'readProtocolVersions: SUPPORTED_PROTOCOL_VERSIONS missing or empty',
    );
  }
  return { current, supported };
}

/** Unwraps parentheses, `as` assertions, and `satisfies` expressions. */
function unwrapExpression(node: Node): Node {
  let current: Node = node;
  for (;;) {
    if (Node.isParenthesizedExpression(current)) {
      current = current.getExpression();
    } else if (Node.isAsExpression(current) || Node.isSatisfiesExpression(current)) {
      current = current.getExpression();
    } else {
      return current;
    }
  }
}

/** Extracts the literal string from a `'x'` / `"x"` initializer. */
function stringLiteralValue(init: Node | undefined): string | undefined {
  if (!init) return undefined;
  const unwrapped = unwrapExpression(init);
  if (Node.isStringLiteral(unwrapped) || Node.isNoSubstitutionTemplateLiteral(unwrapped)) {
    return unwrapped.getLiteralValue();
  }
  return undefined;
}

/**
 * Extracts string-literal elements from an array initializer, unwrapping any
 * nesting of `Object.freeze(...)`, `as const`, `satisfies`, and parentheses.
 */
function stringArrayValues(init: Node | undefined): string[] | undefined {
  if (!init) return undefined;

  let arr: Node = init;
  for (;;) {
    const unwrapped = unwrapExpression(arr);
    if (unwrapped !== arr) {
      arr = unwrapped;
      continue;
    }
    if (Node.isCallExpression(arr) && arr.getExpression().getText() === 'Object.freeze') {
      const [first] = arr.getArguments();
      if (first) {
        arr = first;
        continue;
      }
    }
    break;
  }

  if (!Node.isArrayLiteralExpression(arr)) return undefined;

  const values: string[] = [];
  for (const el of arr.getElements()) {
    const value = stringLiteralValue(el);
    if (value === undefined || value.length === 0) {
      return undefined;
    }
    values.push(value);
  }
  return values;
}
