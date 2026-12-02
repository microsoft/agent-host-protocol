/**
 * Shared helper for the type generators: read the telemetry name enums from a
 * telemetry registry module (any source file whose path ends in
 * `/telemetry/registry.ts` — today the .NET-client-private
 * `clients/dotnet/codegen/telemetry/registry.ts`, or `types/telemetry/registry.ts`
 * if AHP ever specs a shared contract) via ts-morph, returning each name's
 * identifier, wire value, and `getJsDocs()`-extracted description.
 *
 * This is the SAME extraction mechanism the generators use for every protocol
 * enum (`enumDecl.getMembers()` + `member.getJsDocs()`) — telemetry doesn't get
 * a second comment mechanism. The generators consume the returned data and emit
 * a flat per-language constant holder (telemetry names are used as raw strings,
 * not as language enums, so the output shape stays a flat holder).
 *
 * Throws loudly if the registry's expected enums/const are missing or
 * malformed, so a refactor of `registry.ts` fails the generator rather than
 * silently producing stale output.
 */

import { EnumDeclaration, Expression, Node, Project, SyntaxKind } from 'ts-morph';

/** A single telemetry name: its identifier, wire value, and description. */
export interface TelemetryName {
  /** Enum member identifier, e.g. `MessagesSent`. */
  readonly id: string;
  /** Wire value, e.g. `ahp.client.messages.sent`. */
  readonly value: string;
  /** `getJsDocs()`-extracted description (empty if the member has none). */
  readonly doc: string;
}

/** A telemetry metric: a name plus its OTel unit annotation. */
export interface TelemetryMetricName extends TelemetryName {
  /** OTel unit, e.g. `{message}` or `ms`. */
  readonly unit: string;
}

/** A group of attribute values, e.g. the `outcome` values `{ok, error, ...}`. */
export interface TelemetryValueGroup {
  /** Group identifier (enum name minus the `Telemetry` prefix), e.g. `Outcome`. */
  readonly group: string;
  /** The values in the group. */
  readonly members: readonly TelemetryName[];
}

/** Everything the generators need to emit a telemetry-names holder. */
export interface TelemetryData {
  readonly source: { readonly value: string; readonly doc: string };
  readonly spans: readonly TelemetryName[];
  readonly metrics: readonly TelemetryMetricName[];
  readonly attributes: readonly TelemetryName[];
  readonly values: readonly TelemetryValueGroup[];
}

/** Enums that are attribute-VALUE groups (everything except spans/metrics/attributes). */
const VALUE_ENUMS = [
  'TelemetryRpcSystem',
  'TelemetryOutcome',
  'TelemetryMessageKind',
  'TelemetryStream',
] as const;

function unwrapExpression(expr: Expression): Expression {
  let current: Expression = expr;
  while (true) {
    if (
      Node.isParenthesizedExpression(current)
      || Node.isAsExpression(current)
      || Node.isSatisfiesExpression(current)
    ) {
      current = current.getExpression();
      continue;
    }
    if (
      Node.isCallExpression(current)
      && current.getExpression().getText() === 'Object.freeze'
      && current.getArguments().length === 1
    ) {
      const arg = current.getArguments()[0];
      if (Node.isExpression(arg)) {
        current = arg;
        continue;
      }
    }
    return current;
  }
}

function members(enumDecl: EnumDeclaration): TelemetryName[] {
  const seenValues = new Set<string>();
  return enumDecl.getMembers().map((m) => {
    const value = m.getValue();
    if (typeof value !== 'string') {
      throw new Error(
        `readTelemetry: ${enumDecl.getName()}.${m.getName()} is not a string-valued enum member`,
      );
    }
    if (seenValues.has(value)) {
      throw new Error(
        `readTelemetry: duplicate wire value ${JSON.stringify(value)} in ${enumDecl.getName()}`,
      );
    }
    seenValues.add(value);
    return {
      id: m.getName(),
      value,
      doc: m.getJsDocs()[0]?.getDescription().trim() ?? '',
    };
  });
}

/** Read the telemetry registry. The project must include a source file whose path ends in `/telemetry/registry.ts`. */
export function readTelemetry(project: Project): TelemetryData {
  const matches = project
    .getSourceFiles()
    .filter((f) => f.getFilePath().endsWith('/telemetry/registry.ts'));
  if (matches.length === 0) {
    throw new Error('readTelemetry: could not locate a **/telemetry/registry.ts source file in project');
  }
  if (matches.length > 1) {
    throw new Error(
      `readTelemetry: found multiple **/telemetry/registry.ts source files in project: ${matches.map((f) => f.getFilePath()).join(', ')}`,
    );
  }
  const sf = matches[0];
  const getEnum = (name: string): EnumDeclaration => {
    const decl = sf.getEnum(name);
    if (!decl) throw new Error(`readTelemetry: enum ${name} not found in registry.ts`);
    return decl;
  };

  // TELEMETRY_SOURCE — a top-level const; getJsDocs() reads the statement-level doc.
  const sourceDecl = sf.getVariableDeclaration('TELEMETRY_SOURCE');
  if (!sourceDecl) throw new Error('readTelemetry: TELEMETRY_SOURCE not found');
  const sourceInit = sourceDecl.getInitializer();
  const sourceValue = sourceInit
    ? unwrapExpression(sourceInit).asKind(SyntaxKind.StringLiteral)?.getLiteralValue()
    : undefined;
  if (sourceValue === undefined) throw new Error('readTelemetry: TELEMETRY_SOURCE is not a string literal');
  if (sourceValue.trim() === '') throw new Error('readTelemetry: TELEMETRY_SOURCE must not be empty');
  // The first declaration in the file inherits the module-level JSDoc as its
  // first leading doc; the const's OWN doc is the last one immediately above it.
  const sourceJsDocs = sourceDecl.getVariableStatementOrThrow().getJsDocs();
  const sourceDoc = sourceJsDocs.at(-1)?.getDescription().trim() ?? '';

  // TELEMETRY_METRIC_UNITS — Record<TelemetryMetric, string>; map metric VALUE -> unit.
  const unitsDecl = sf.getVariableDeclaration('TELEMETRY_METRIC_UNITS');
  if (!unitsDecl) throw new Error('readTelemetry: TELEMETRY_METRIC_UNITS not found');
  const unitsInit = unitsDecl.getInitializer();
  const unitsObj = unitsInit
    ? unwrapExpression(unitsInit).asKind(SyntaxKind.ObjectLiteralExpression)
    : undefined;
  if (!unitsObj) throw new Error('readTelemetry: TELEMETRY_METRIC_UNITS is not an object literal');
  const metricEnum = getEnum('TelemetryMetric');
  const unitByMetricValue = new Map<string, string>();
  for (const prop of unitsObj.getProperties()) {
    const pa = prop.asKind(SyntaxKind.PropertyAssignment);
    if (!pa) {
      throw new Error(`readTelemetry: unsupported entry in TELEMETRY_METRIC_UNITS: ${prop.getText()}`);
    }
    // key is a computed [TelemetryMetric.X] -> resolve to the enum member's value
    const nameNode = pa.getNameNode();
    const computed = nameNode.asKind(SyntaxKind.ComputedPropertyName);
    const access = computed
      ? unwrapExpression(computed.getExpression()).asKind(SyntaxKind.PropertyAccessExpression)
      : undefined;
    if (!access || unwrapExpression(access.getExpression()).getText() !== 'TelemetryMetric') {
      throw new Error(
        `readTelemetry: TELEMETRY_METRIC_UNITS key must be [TelemetryMetric.<Member>], got ${nameNode.getText()}`,
      );
    }
    const memberId = access.getName();
    const member = metricEnum.getMember(memberId);
    if (!member) {
      throw new Error(`readTelemetry: unknown TelemetryMetric member ${memberId} in TELEMETRY_METRIC_UNITS`);
    }
    const metricValue = member.getValue();
    if (typeof metricValue !== 'string') {
      throw new Error(`readTelemetry: TelemetryMetric.${memberId} is not a string-valued enum member`);
    }
    const unitInit = pa.getInitializer();
    const unit = unitInit
      ? unwrapExpression(unitInit).asKind(SyntaxKind.StringLiteral)?.getLiteralValue()
      : undefined;
    if (unit === undefined) {
      throw new Error(`readTelemetry: unit for TelemetryMetric.${memberId} is not a string literal`);
    }
    if (unitByMetricValue.has(metricValue)) {
      throw new Error(`readTelemetry: duplicate unit for metric ${metricValue}`);
    }
    unitByMetricValue.set(metricValue, unit);
  }

  const metrics: TelemetryMetricName[] = members(metricEnum).map((m) => {
    const unit = unitByMetricValue.get(m.value);
    if (unit === undefined) throw new Error(`readTelemetry: no unit for metric ${m.value}`);
    return { ...m, unit };
  });

  const values: TelemetryValueGroup[] = VALUE_ENUMS.map((enumName) => ({
    group: enumName.replace(/^Telemetry/, ''),
    members: members(getEnum(enumName)),
  }));

  return {
    source: { value: sourceValue, doc: sourceDoc },
    spans: members(getEnum('TelemetrySpan')),
    metrics,
    attributes: members(getEnum('TelemetryAttribute')),
    values,
  };
}
