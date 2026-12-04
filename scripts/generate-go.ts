/**
 * Go Module Generator — Generates Go type definitions for the
 * `ahptypes` package from the TypeScript source of truth parsed via
 * ts-morph.
 *
 * Output: clients/go/ahptypes/{state,actions,commands,notifications,
 * errors,messages,version}.generated.go
 *
 * Mirrors the structure of `generate-rust.ts`. The generated files are
 * always overwritten; the hand-written files (`common.go`,
 * `discriminated_unions.go`) are left alone.
 *
 * Conventions:
 *   - Wire field names (camelCase) are preserved exactly via `json:""`
 *     tags. Go field identifiers are PascalCase.
 *   - Required fields → value types, no `omitempty`.
 *   - Optional fields → pointer types with `,omitempty`.
 *   - TS `number` → Go `int64` unless `@format float` → `float64`.
 *   - TS `unknown` / `object` / `Record<string, unknown>` →
 *     `json.RawMessage` / `map[string]json.RawMessage`.
 *   - Discriminated unions are emitted as a concrete wrapper struct
 *     plus a marker interface, with custom MarshalJSON / UnmarshalJSON
 *     methods. Unknown discriminator values surface as a
 *     `*<Name>Unknown` variant carrying the raw JSON.
 *   - Bitset enums (`@bitset`) are emitted as a typed
 *     `uint32` with named flag constants plus `Has` / `Or` helpers, so
 *     unknown future bits round-trip losslessly.
 *   - The generator runs `gofmt -w` after writing to keep style stable
 *     and to validate the emitted code compiles, unless `gofmt` is missing
 *     and the caller explicitly allows unformatted output.
 */

import {
  Project,
  InterfaceDeclaration,
  EnumDeclaration,
  PropertySignature,
} from 'ts-morph';
import { execFileSync } from 'child_process';
import fs from 'fs';
import path from 'path';
import { findProtocolSourceFiles } from './find-protocol-sources.js';
import { getDocumentation } from './read-stability.js';
import { readProtocolVersions } from './read-protocol-versions.js';
import { readWindowExemptMethods } from './read-window-exempt.js';
import { aliasPreservesUnknownMembers, preservesUnknownMembers } from './read-preserve-unknown-members.js';
import { discriminatedUnionAllowsUnknown, isBitsetEnum } from './enum-compatibility.js';

const GENERATED_BANNER =
  '// Generated from types/*.ts — do not edit.\n' +
  '//\n' +
  '// Regenerate with: npm run generate:go\n\n' +
  'package ahptypes\n';

const HEADER_WITH_IMPORTS =
  GENERATED_BANNER +
  '\n' +
  'import (\n' +
  '\t"encoding/json"\n' +
  ')\n\n' +
  '// Reference the encoding/json import to keep gofmt -d from\n' +
  '// stripping it when a generated file has no struct that mentions\n' +
  '// json.RawMessage directly (rare but possible). Compiled out.\n' +
  'var _ = json.RawMessage(nil)\n';

export interface GenerateGoModuleOptions {
  readonly allowMissingFormatter?: boolean;
}


// ─── Name Mapping ────────────────────────────────────────────────────────────

/** Strips the I prefix from interface names: IRootState → RootState */
function stripIPrefix(tsName: string): string {
  if (
    tsName.length > 1 &&
    tsName[0] === 'I' &&
    tsName[1] === tsName[1].toUpperCase() &&
    tsName[1] !== tsName[1].toLowerCase()
  ) {
    return tsName.substring(1);
  }
  return tsName;
}

const GO_RESERVED = new Set([
  'break', 'case', 'chan', 'const', 'continue', 'default', 'defer', 'else',
  'fallthrough', 'for', 'func', 'go', 'goto', 'if', 'import', 'interface',
  'map', 'package', 'range', 'return', 'select', 'struct', 'switch', 'type', 'var',
]);

/** Coerce a Go identifier to avoid keyword collisions. */
function goIdent(name: string): string {
  return GO_RESERVED.has(name) ? `${name}_` : name;
}

/** camelCase/snake_case/whatever → PascalCase. */
function toPascalCase(name: string): string {
  if (!name) return name;
  // strip leading underscore (e.g. `_meta`)
  const cleaned = name.replace(/^_+/, '');
  const segments = cleaned.split(/[_-]/).filter(Boolean);
  if (segments.length > 1) {
    return segments
      .map((s) => s[0].toUpperCase() + s.slice(1))
      .join('');
  }
  return cleaned[0].toUpperCase() + cleaned.slice(1);
}

/**
 * Map a TS property name to its Go field name. The wire name is always
 * preserved on the `json:""` tag exactly as it appears in TypeScript.
 */
function goFieldName(tsName: string): { goName: string; wireName: string } {
  return { goName: goIdent(toPascalCase(tsName)), wireName: tsName };
}

/** PascalCase enum-variant name from a free-form string. */
function toEnumVariant(value: string): string {
  // root/sessionAdded → RootSessionAdded
  // pending-confirmation → PendingConfirmation
  // single-select → SingleSelect
  const cleaned = value.replace(/[^a-zA-Z0-9]+/g, ' ').trim();
  return cleaned
    .split(' ')
    .filter(Boolean)
    .map((w) => w[0].toUpperCase() + w.slice(1))
    .join('');
}

// ─── Type Mapping ────────────────────────────────────────────────────────────

/** Tracks Partial<T> references encountered so the generator can emit sibling types. */
const requiredPartialStructs = new Set<string>();

function partialGoName(tsInterfaceName: string): string {
  return `Partial${stripIPrefix(tsInterfaceName)}`;
}

/** Map a TypeScript type expression to a Go type expression. */
function mapType(tsType: string): string {
  tsType = tsType.replace(/import\([^)]+\)\./g, '').trim();

  while (tsType.startsWith('(') && tsType.endsWith(')')) {
    tsType = tsType.slice(1, -1).trim();
  }

  if (tsType === 'string') return 'string';
  if (tsType === 'number') return 'int64';
  if (tsType === 'boolean') return 'bool';
  if (tsType === 'unknown') return 'json.RawMessage';
  if (tsType === 'object') return 'json.RawMessage';
  if (tsType === 'true' || tsType === 'false') return 'bool';

  // A primitive JSON value (`string | number | boolean | null`) has no single
  // Go counterpart — represent it as an arbitrary JSON value.
  if (tsType === 'JsonPrimitive') return 'json.RawMessage';

  if (tsType === 'URI') return 'URI';
  if (tsType === 'StringOrMarkdown') return 'StringOrMarkdown';
  if (tsType === 'ToolInput') return 'ToolInput';

  // ChildCustomizationType is a TS-only subset alias of CustomizationType.
  if (tsType === 'ChildCustomizationType') return 'CustomizationType';

  // SessionStatus is a bitset — Go keeps it as the typed alias for round-trip.
  if (tsType === 'SessionStatus') return 'SessionStatus';

  if (
    tsType === 'IRootState | ISessionState' ||
    tsType === 'IRootState | ISessionState | ITerminalState' ||
    tsType === 'RootState | SessionState' ||
    tsType === 'RootState | SessionState | TerminalState' ||
    tsType === 'RootState | SessionState | TerminalState | ChangesetState' ||
    tsType === 'RootState | SessionState | TerminalState | ChangesetState | AnnotationsState' ||
    tsType === 'RootState | SessionState | TerminalState | ChangesetState | ResourceWatchState | AnnotationsState' ||
    tsType === 'RootState | SessionState | TerminalState | ChangesetState | ResourceWatchState | AnnotationsState | ChatState' ||
    tsType === 'RootState | SessionState | TerminalState | ChangesetState | ResourceWatchState | AnnotationsState | ChatState | AutomationState | AutomationRunState' ||
    tsType === 'RootState | SessionState | TerminalState | ChangesetState | ResourceWatchState | AnnotationsState | ChatState | CanvasState | AutomationState | AutomationRunState' ||
    tsType === 'RootState | SessionState | TerminalState | ChangesetState | ResourceWatchState | AnnotationsState | ChatState | CanvasState | AutomationState | AutomationRunState | EmptyState' ||
    tsType === 'RootState | SessionState | TerminalState | ChangesetState | ResourceWatchState | AnnotationsState | ChatState | CanvasState | AutomationState | AutomationRunState | SearchState | EmptyState' ||
    tsType === 'RootState | SessionState | TerminalState | ChangesetState | ResourceWatchState | AnnotationsState | ChatState | CanvasState | AutomationState | AutomationRunState | SearchState | ModelResponseState | EmptyState' ||
    tsType === 'RootState | SessionState | ChatState | TerminalState | ChangesetState' ||
    tsType === 'RootState | SessionState | ChatState | TerminalState | ChangesetState | AnnotationsState'
  ) {
    return 'SnapshotState';
  }

  // `T | null` → pointer to T at the call site; the inner type stays
  // bare here so the caller can decide pointer vs not.
  const nullMatch = tsType.match(/^(.+?)\s*\|\s*null$/);
  if (nullMatch) {
    return `*${mapType(nullMatch[1])}`;
  }

  // `T | undefined` is treated identically to optional `?` — the
  // pointerification is applied later at the property level.
  const undefMatch = tsType.match(/^(.+?)\s*\|\s*undefined$/);
  if (undefMatch) return mapType(undefMatch[1]);

  const arrayMatch = tsType.match(/^(.+)\[\]$/);
  if (arrayMatch) return `[]${mapTypeForSliceElem(arrayMatch[1])}`;

  const arrayGenericMatch = tsType.match(/^Array<(.+)>$/);
  if (arrayGenericMatch) return `[]${mapTypeForSliceElem(arrayGenericMatch[1])}`;

  const recordMatch = tsType.match(/^Record<string,\s*(.+)>$/);
  if (recordMatch) {
    const inner = recordMatch[1].trim();
    // `Record<string, never>` is the MCP-style marker for "empty object";
    // treat it like `Record<string, unknown>` so the wire `{}` round-trips.
    if (inner === 'unknown' || inner === 'never') return 'map[string]json.RawMessage';
    return `map[string]${mapTypeForSliceElem(inner)}`;
  }

  const partialMatch = tsType.match(/^Partial<(\w+)>$/);
  if (partialMatch) {
    requiredPartialStructs.add(partialMatch[1]);
    return partialGoName(partialMatch[1]);
  }

  const enumUnionMatch = tsType.match(/^(\w+)\.\w+(\s*\|\s*\1\.\w+)*$/);
  if (enumUnionMatch) return stripIPrefix(enumUnionMatch[1]);

  const enumMemberMatch = tsType.match(/^(\w+)\.(\w+)$/);
  if (enumMemberMatch) return stripIPrefix(enumMemberMatch[1]);

  // String literal: treat as string for standalone usage. Discriminant
  // fields are filtered out before we reach this function in the union
  // emitter, but variant structs include their discriminator as the
  // string-literal type — emit a typed enum reference instead so the
  // field type matches the union's enum.
  if (tsType.startsWith("'") && tsType.endsWith("'")) return 'string';
  if (/^'[^']*'(\s*\|\s*'[^']*')+$/.test(tsType)) return 'string';

  if (tsType.startsWith('{')) return 'json.RawMessage';

  return stripIPrefix(tsType);
}

/** Wrap a slice/map element type — Go forbids `[]*nil` etc. */
function mapTypeForSliceElem(tsType: string): string {
  const mapped = mapType(tsType);
  return mapped;
}

// ─── Property Extraction ─────────────────────────────────────────────────────

interface GoProp {
  goName: string;
  wireName: string;
  goType: string;
  optional: boolean;
  doc: string;
  /** True iff this property is the union variant's literal discriminant. */
  isLiteralDiscriminant: boolean;
  /** The literal wire value of the discriminator, if applicable. */
  literalValue?: string;
}

function getPropertyType(prop: PropertySignature): string {
  const typeNode = prop.getTypeNode();
  if (typeNode) return typeNode.getText();
  return prop.getType().getText(prop);
}

function getPropertyDoc(prop: PropertySignature): string {
  return getDocumentation(prop);
}

function hasFormatFloat(prop: PropertySignature): boolean {
  for (const doc of prop.getJsDocs()) {
    for (const tag of doc.getTags()) {
      if (tag.getTagName() === 'format' && tag.getCommentText()?.trim() === 'float') {
        return true;
      }
    }
  }
  return false;
}

function getAllProperties(iface: InterfaceDeclaration, project: Project): PropertySignature[] {
  const props: PropertySignature[] = [];
  for (const ext of iface.getExtends()) {
    const baseName = ext.getExpression().getText();
    const baseIface = findInterface(project, baseName);
    if (baseIface) {
      props.push(...getAllProperties(baseIface, project));
    }
  }
  props.push(...iface.getProperties());
  return props;
}

function findInterface(project: Project, name: string): InterfaceDeclaration | undefined {
  for (const sf of project.getSourceFiles()) {
    const iface = sf.getInterface(name);
    if (iface) return iface;
  }
  return undefined;
}

function findEnum(project: Project, name: string): EnumDeclaration | undefined {
  for (const sf of project.getSourceFiles()) {
    const e = sf.getEnum(name);
    if (e) return e;
  }
  return undefined;
}

function extractProps(iface: InterfaceDeclaration, project: Project): GoProp[] {
  const allProps = getAllProperties(iface, project);
  const seen = new Set<string>();
  const result: GoProp[] = [];

  for (const p of allProps) {
    const tsName = p.getName();
    if (seen.has(tsName)) continue;
    seen.add(tsName);

    const tsType = getPropertyType(p);

    // Detect literal discriminant: EnumName.Value or 'value' or a narrow union
    // restricted to the conventional discriminator field names.
    const enumMember = tsType.match(/^(\w+)\.(\w+)$/);
    const stringLiteral = tsType.match(/^'([^']+)'$/);
    let isLiteralDiscriminant = false;
    let literalValue: string | undefined;

    const tsPropLower = tsName.toLowerCase();
    if (['type', 'kind', 'status', 'state', 'role'].includes(tsPropLower)) {
      if (enumMember) {
        const enumName = enumMember[1];
        const memberName = enumMember[2];
        const enumDecl = findEnum(project, enumName);
        if (enumDecl) {
          const mem = enumDecl.getMembers().find((m) => m.getName() === memberName);
          if (mem) {
            const v = mem.getValue();
            isLiteralDiscriminant = true;
            literalValue = typeof v === 'number' ? String(v) : String(v);
          }
        }
      } else if (stringLiteral) {
        isLiteralDiscriminant = true;
        literalValue = stringLiteral[1];
      } else if (/^\w+\.\w+(\s*\|\s*\w+\.\w+)+$/.test(tsType)) {
        isLiteralDiscriminant = true;
      }
    }

    const { goName, wireName } = goFieldName(tsName);
    const hasUnionUndefined = /\|\s*undefined/.test(tsType);
    const hasQuestionToken = p.hasQuestionToken();

    let goType = mapType(tsType);
    if (goType === 'int64' && hasFormatFloat(p)) {
      goType = 'float64';
    }

    // `T | null` already returns `*T`; combine with optional question
    // token: optional null-able stays a single pointer (avoid `**T`).
    const alreadyPointer = goType.startsWith('*');
    const optional = hasQuestionToken || hasUnionUndefined || alreadyPointer;
    const presenceSensitiveCollection = (iface.getName() === 'AutomationDefinitionPatch'
      && (tsName === 'triggers' || tsName === '_meta'))
      || ((iface.getName() === 'AutomationDefinition' || iface.getName() === 'AutomationDefinitionPatch')
        && tsName === 'disableConditions')
      || (tsName === 'backgroundWork' && iface.getName() === 'ChatState')
      || /^Record<string,\s*never>(?:\s*\|\s*undefined)?$/.test(tsType);
    if (optional && !alreadyPointer && (presenceSensitiveCollection || (!goType.startsWith('[]') && !goType.startsWith('map[')))) {
      goType = `*${goType}`;
    }

    result.push({
      goName,
      wireName,
      goType,
      optional,
      doc: getPropertyDoc(p),
      isLiteralDiscriminant,
      literalValue,
    });
  }
  return result;
}

// ─── Enum Generation ─────────────────────────────────────────────────────────

function emitDocComment(prefix: string, doc: string | undefined, lines: string[]): void {
  if (!doc) return;
  for (const line of doc.split('\n')) {
    const trimmed = line.trimEnd();
    if (trimmed.length === 0) {
      lines.push(`${prefix}//`);
    } else {
      lines.push(`${prefix}// ${trimmed}`);
    }
  }
}

/**
 * String enum:
 *   type PolicyState string
 *   const (
 *     PolicyStateEnabled       PolicyState = "enabled"
 *     ...
 *   )
 */
function generateStringEnum(enumDecl: EnumDeclaration): string {
  const name = enumDecl.getName();
  const lines: string[] = [];
  const desc = getDocumentation(enumDecl);
  emitDocComment('', desc, lines);
  lines.push(`type ${name} string`);
  lines.push('');
  lines.push('const (');
  for (const mem of enumDecl.getMembers()) {
    const memberName = mem.getName();
    const memberDoc = mem.getJsDocs()[0]?.getDescription().trim();
    emitDocComment('\t', memberDoc, lines);
    lines.push(`\t${name}${memberName} ${name} = ${JSON.stringify(String(mem.getValue()))}`);
  }
  lines.push(')');
  return lines.join('\n');
}

/**
 * Numeric enum, with flag helpers when annotated `@bitset`:
 *   type SessionStatus uint32
 *   const ( SessionStatusIdle SessionStatus = 1 ... )
 *   func (s SessionStatus) Has(other SessionStatus) bool
 *   func (s SessionStatus) Or(other SessionStatus) SessionStatus
 */
function generateNumericEnum(enumDecl: EnumDeclaration): string {
  const name = enumDecl.getName();
  const lines: string[] = [];
  const desc = getDocumentation(enumDecl);
  emitDocComment('', desc, lines);
  lines.push(`type ${name} uint32`);
  lines.push('');
  lines.push('const (');
  for (const mem of enumDecl.getMembers()) {
    const memberName = mem.getName();
    const memberDoc = mem.getJsDocs()[0]?.getDescription().trim();
    emitDocComment('\t', memberDoc, lines);
    lines.push(`\t${name}${memberName} ${name} = ${mem.getValue()}`);
  }
  lines.push(')');
  if (isBitsetEnum(enumDecl)) {
    lines.push('');
    lines.push(`// Has reports whether every flag in other is also set in s.`);
    lines.push(`func (s ${name}) Has(other ${name}) bool { return s&other == other }`);
    lines.push('');
    lines.push(`// Or returns s combined with the flags in other.`);
    lines.push(`func (s ${name}) Or(other ${name}) ${name} { return s | other }`);
  }
  return lines.join('\n');
}

/** Choose between string-enum and numeric-enum emission. */
function generateEnum(enumDecl: EnumDeclaration): string {
  const values = enumDecl.getMembers().map((m) => m.getValue());
  const isNumeric = values.every((v) => typeof v === 'number');
  return isNumeric ? generateNumericEnum(enumDecl) : generateStringEnum(enumDecl);
}

// ─── Struct Generation ───────────────────────────────────────────────────────

interface StructOpts {
  preserveUnknownMembers?: boolean;
  /** Omit fields flagged as literal discriminants (for union variants). */
  omitDiscriminants?: boolean;
  /** Docstring for the struct itself. */
  doc?: string;
  /**
   * Force inclusion of the literal-discriminant field even when emitting
   * a union variant. Useful for the actions and notifications wrappers
   * where the literal value differs from the inner struct's own enum.
   */
  includeDiscriminants?: boolean;
  /** Wire properties to leave out of the struct (handled by custom (un)marshalers). */
  omitProps?: string[];
}

function generateGoStruct(goName: string, props: GoProp[], opts: StructOpts = {}): string {
  const lines: string[] = [];
  emitDocComment('', opts.doc, lines);
  const include = opts.includeDiscriminants === true;
  const emittedProps = props.filter((p) => include || !(opts.omitDiscriminants && p.isLiteralDiscriminant));

  lines.push(`type ${goName} struct {`);
  for (const p of emittedProps) {
    if (p.doc) {
      emitDocComment('\t', p.doc, lines);
    }
    const tagParts: string[] = [p.wireName];
    if (p.optional) tagParts.push('omitempty');
    // Box self-referential value types in a pointer so the struct has
    // a finite size on the stack.
    let goType = p.goType;
    if (
      goType === goName ||
      goType.startsWith(`${goName}<`) ||
      new RegExp(`\\b${goName}\\b`).test(goType.replace(/^\*/, '')) &&
        !goType.startsWith('*') &&
        !goType.startsWith('[]') &&
        !goType.startsWith('map[')
    ) {
      goType = `*${goType}`;
    }
    const tag = `\`json:"${tagParts.join(',')}"\``;
    lines.push(`\t${p.goName} ${goType} ${tag}`);
  }
  if (opts.preserveUnknownMembers) {
    lines.push('\t// Extra contains unrecognized wire members retained for full-object edits.');
    lines.push('\tExtra map[string]json.RawMessage `json:"-"`');
  }
  lines.push('}');
  if (opts.preserveUnknownMembers) {
    lines.push(generateUnknownMembersMethods(goName, props.map(p => p.wireName)));
  }
  return lines.join('\n');
}

function generateUnknownMembersMethods(name: string, knownKeys: string[]): string {
  const keys = knownKeys.map(key => JSON.stringify(key)).join(', ');
  return `
func (v *${name}) UnmarshalJSON(data []byte) error {
    type wire ${name}
    return unmarshalWithExtra(data, (*wire)(v), &v.Extra, ${keys})
}

func (v ${name}) MarshalJSON() ([]byte, error) {
    type wire ${name}
    return marshalWithExtra(wire(v), v.Extra, ${keys})
}`;
}

function generateStructFromInterface(
  project: Project,
  tsInterfaceName: string,
  goNameOverride?: string,
  opts: StructOpts = {},
): string {
  const iface = findInterface(project, tsInterfaceName);
  if (!iface) throw new Error(`Interface ${tsInterfaceName} not found`);
  const name = goNameOverride ?? stripIPrefix(tsInterfaceName);
  const omitted = new Set(opts.omitProps ?? []);
  const props = extractProps(iface, project).filter((p) => !omitted.has(p.wireName));
  const ifaceDoc = getDocumentation(iface);
  return generateGoStruct(name, props, { doc: ifaceDoc, preserveUnknownMembers: preservesUnknownMembers(iface), ...opts });
}

function generateFixedDiscriminantMethods(
  goName: string,
  discriminantField: string,
  discriminantValue: string,
  discriminantType: string,
): string {
  return `func (v *${goName}) UnmarshalJSON(data []byte) error {
\tdisc, ok, err := readDiscriminator(data, ${JSON.stringify(discriminantField)})
\tif err != nil {
\t\treturn err
\t}
\tif !ok {
\t\treturn missingDiscriminatorError(${JSON.stringify(goName)}, ${JSON.stringify(discriminantField)})
\t}
\tif disc != ${JSON.stringify(discriminantValue)} {
\t\treturn unknownDiscriminatorError(${JSON.stringify(goName)}, ${JSON.stringify(discriminantField)}, disc)
\t}
\ttype wire ${goName}
\tvar raw wire
\tif err := json.Unmarshal(data, &raw); err != nil {
\t\treturn err
\t}
\t*v = ${goName}(raw)
\tv.${toPascalCase(discriminantField)} = ${discriminantType}${toPascalCase(discriminantValue)}
\treturn nil
}

func (v ${goName}) MarshalJSON() ([]byte, error) {
\ttype wire ${goName}
\traw := wire(v)
\traw.${toPascalCase(discriminantField)} = ${discriminantType}${toPascalCase(discriminantValue)}
\treturn json.Marshal(raw)
}`;
}

// ─── Partial Struct Generation ───────────────────────────────────────────────

function generatePartialStruct(project: Project, tsInterfaceName: string): string {
  const iface = findInterface(project, tsInterfaceName);
  if (!iface) throw new Error(`Interface ${tsInterfaceName} not found`);
  const props = extractProps(iface, project).map((p) => {
    if (p.optional) return p;
    // Pointer-ify, except for slice/map (already nilable in Go).
    if (p.goType.startsWith('*') || p.goType.startsWith('[]') || p.goType.startsWith('map[')) {
      return { ...p, optional: true };
    }
    return { ...p, optional: true, goType: `*${p.goType}` };
  });
  return generateGoStruct(partialGoName(tsInterfaceName), props, {
    doc: `Partial${stripIPrefix(tsInterfaceName)} is the partial equivalent of ${stripIPrefix(tsInterfaceName)} — every field is optional for delta updates.`,
  });
}

// ─── Discriminated Union Generation ──────────────────────────────────────────

interface UnionVariant {
  /** Wrapper-side variant name, e.g. `Markdown` for `ResponsePartMarkdown`. */
  variantName: string;
  /** Inner concrete struct, e.g. `MarkdownResponsePart`. */
  innerType: string;
  /** Discriminator wire value, e.g. `"markdown"`. */
  wireValue: string;
  doc?: string;
}

interface UnionConfig {
  /** Union name, e.g. `ResponsePart`. */
  name: string;
  /** JSON field used as the discriminator, e.g. `"kind"`. */
  discriminantField: string;
  doc?: string;
  variants: UnionVariant[];
  /** Emit an `XUnknown` variant for forward-compat. */
  unknown?: boolean;
  /** Discriminator enum when a generated wrapper lacks the field itself. */
  discriminatorEnum?: string;
  /**
   * For action-like unions where the inner-struct's own discriminator
   * type would not match the wrapper's wireValue (e.g. unique inner
   * structs that intentionally omit the discriminator), force the wrapper
   * to re-inject the discriminator on marshal.
   */
  injectDiscriminantOnMarshal?: boolean;
}

function generateDiscriminatedUnion(project: Project, cfg: UnionConfig): string {
  const unknown = discriminatedUnionAllowsUnknown(
    project,
    cfg.discriminantField,
    cfg.variants.map(variant => variant.innerType),
    cfg.unknown,
    cfg.discriminatorEnum,
  );
  const lines: string[] = [];
  emitDocComment('', cfg.doc, lines);
  lines.push(`type ${cfg.name} struct {`);
  lines.push(`\tValue is${cfg.name}`);
  lines.push('}');
  lines.push('');
  lines.push(`// is${cfg.name} is the marker interface implemented by every`);
  lines.push(`// concrete variant of ${cfg.name}.`);
  lines.push(`type is${cfg.name} interface{ is${cfg.name}() }`);
  lines.push('');

  const seenInner = new Set<string>();
  for (const v of cfg.variants) {
    if (seenInner.has(v.innerType)) continue;
    seenInner.add(v.innerType);
    lines.push(`func (*${v.innerType}) is${cfg.name}() {}`);
  }
  if (unknown) {
    lines.push('');
    emitDocComment('', `${cfg.name}Unknown carries an unrecognized ${cfg.name} variant — typically a discriminator value introduced by a newer protocol version. The original JSON object is preserved verbatim so that re-encoding round-trips faithfully.`, lines);
    lines.push(`type ${cfg.name}Unknown struct {`);
    lines.push('\tRaw json.RawMessage');
    lines.push('}');
    lines.push('');
    lines.push(`func (*${cfg.name}Unknown) is${cfg.name}() {}`);
  }
  lines.push('');

  // UnmarshalJSON
  lines.push(`// UnmarshalJSON decodes the variant indicated by the ${JSON.stringify(cfg.discriminantField)} discriminator.`);
  lines.push(`func (u *${cfg.name}) UnmarshalJSON(data []byte) error {`);
  lines.push(
    `\tdisc, ${unknown ? '_' : 'ok'}, err := readDiscriminator(data, ${JSON.stringify(cfg.discriminantField)})`,
  );
  lines.push('\tif err != nil {');
  lines.push('\t\treturn err');
  lines.push('\t}');
  if (!unknown) {
    lines.push('\tif !ok {');
    lines.push(
      `\t\treturn missingDiscriminatorError(${JSON.stringify(cfg.name)}, ${JSON.stringify(cfg.discriminantField)})`,
    );
    lines.push('\t}');
  }
  lines.push('\tswitch disc {');
  for (const v of cfg.variants) {
    lines.push(`\tcase ${JSON.stringify(v.wireValue)}:`);
    lines.push(`\t\tvar value ${v.innerType}`);
    lines.push('\t\tif err := json.Unmarshal(data, &value); err != nil {');
    lines.push('\t\t\treturn err');
    lines.push('\t\t}');
    lines.push('\t\tu.Value = &value');
  }
  lines.push('\tdefault:');
  if (unknown) {
    lines.push('\t\traw := make(json.RawMessage, len(data))');
    lines.push('\t\tcopy(raw, data)');
    lines.push(`\t\tu.Value = &${cfg.name}Unknown{Raw: raw}`);
  } else {
    lines.push(
      `\t\treturn unknownDiscriminatorError(${JSON.stringify(cfg.name)}, ${JSON.stringify(cfg.discriminantField)}, disc)`,
    );
  }
  lines.push('\t}');
  lines.push('\treturn nil');
  lines.push('}');
  lines.push('');

  // MarshalJSON
  lines.push(`// MarshalJSON encodes the active variant back to JSON.`);
  lines.push(`func (u ${cfg.name}) MarshalJSON() ([]byte, error) {`);
  if (unknown) {
    lines.push(`\tif unk, ok := u.Value.(*${cfg.name}Unknown); ok {`);
    lines.push('\t\tif len(unk.Raw) == 0 {');
    lines.push('\t\t\treturn []byte("null"), nil');
    lines.push('\t\t}');
    lines.push('\t\treturn unk.Raw, nil');
    lines.push('\t}');
  }
  lines.push('\tif u.Value == nil {');
  lines.push('\t\treturn []byte("null"), nil');
  lines.push('\t}');
  if (cfg.injectDiscriminantOnMarshal) {
    lines.push('\tdata, err := json.Marshal(u.Value)');
    lines.push('\tif err != nil { return nil, err }');
    lines.push('\tvar object map[string]json.RawMessage');
    lines.push('\tif err := json.Unmarshal(data, &object); err != nil { return nil, err }');
    lines.push('\tif object == nil { return data, nil }');
    lines.push('\tswitch u.Value.(type) {');
    for (const v of cfg.variants) {
      lines.push(`\tcase *${v.innerType}: object[${JSON.stringify(cfg.discriminantField)}] = json.RawMessage(${JSON.stringify(JSON.stringify(v.wireValue))})`);
    }
    lines.push('\t}');
    lines.push('\treturn json.Marshal(object)');
  } else {
    lines.push('\treturn json.Marshal(u.Value)');
  }
  lines.push('}');
  return lines.join('\n');
}

// ─── State File Generator ────────────────────────────────────────────────────

const STATE_ENUMS = [
  'ChannelRecoveryKind',
  'PolicyState', 'SessionLifecycle', 'SessionStatus',
  'ChatOriginKind', 'ChatInteractivity', 'PendingMessageKind', 'ChatInputAnswerState', 'ChatInputAnswerValueKind', 'ChatInputQuestionKind',
  'ChatInputResponseKind', 'SessionInputRequestKind',
  'TurnState', 'MessageKind', 'MessageAttachmentKind', 'ResponsePartKind', 'ToolCallStatus',
  'ToolCallConfirmationReason', 'ToolCallRiskAssessmentKind',
  'ToolCallRiskAssessmentStatus',
  'ToolCallCancellationReason',
  'ConfirmationOptionKind', 'ToolCallContributorKind',
  'ToolResultContentType', 'CustomizationType', 'CustomizationEnablementKind', 'CustomizationLoadStatus',
  'TerminalClaimKind', 'TerminalLifecycleStatus',
  'BackgroundWorkKind',
  'McpServerStatus', 'McpAuthRequiredReason',
  'ModelSourceStatus', 'ModelSourceRetentionPolicy', 'ModelSourceAuthRequiredReason',
  'ChangesetStatus', 'ChangesetFileStatus', 'ChangesetOperationStatus', 'ChangesetOperationScope', 'ResourceChangeType',
  'SessionOriginKind',
  'AutomationOperation', 'AutomationMisfirePolicy', 'AutomationTriggerKind',
  'AutomationDisableConditionKind',
  'AutomationTargetKind',
  'AutomationRunStatus', 'AutomationRunOriginKind',
  'SearchTargetKind', 'SearchResultKind',
  'SearchLifecycleStatus', 'SearchCompletionReason',
  'ModelMessageRole', 'ModelInputPartKind',
  'ModelResponseLifecycleStatus', 'ModelStopReason',
];

const STATE_STRUCTS: { name: string; omitDiscriminants?: boolean; goName?: string; omitProps?: string[] }[] = [
  { name: 'TcpConnectionsCapability' },
  { name: 'ChannelReceiveLimits' },
  { name: 'ChannelFlowControl' }, { name: 'ResumedChannelSubscription' },
  { name: 'Icon' },
  { name: 'ProtectedResourceMetadata' },
  { name: 'RootState' },
  { name: 'RootConfigState' },
  { name: 'AgentInfo' },
  { name: 'AgentCapabilities' },
  { name: 'MultipleChatsCapability' },
  { name: 'MultipleWorkingDirectoriesCapability' },
  { name: 'ModelSourceRegistrationCapability' },
  { name: 'ModelSourceFormatInfo' },
  { name: 'ModelSourceRegistration' },
  { name: 'ModelSource' },
  { name: 'ModelSourceStartingState' },
  { name: 'ModelSourceReadyState' },
  { name: 'ModelSourceAuthRequirement' },
  { name: 'ModelSourceAuthRequiredState' },
  { name: 'ModelSourceErrorState' },
  { name: 'SessionModelInfo' },
  { name: 'ModelResponsesCapability' },
  { name: 'ModelSelection' },
  { name: 'AgentSelection' },
  { name: 'ConfigPropertySchema' },
  { name: 'ConfigSchema' },
  { name: 'SessionState' },
  { name: 'SessionActiveClient' },
  { name: 'SessionChatInputRequest' },
  { name: 'SessionToolConfirmationRequest' },
  { name: 'SessionToolClientExecutionRequest' },
  { name: 'SessionToolAuthenticationRequest' },
  { name: 'SessionSummary' },
  { name: 'SessionChatSummary' },
  { name: 'ChangesSummary' },
  { name: 'ChatState' },
  { name: 'CanvasReference' },
  { name: 'CanvasState' },
  { name: 'ChatSummary' },
  { name: 'BackgroundShellWork' },
  { name: 'BackgroundSubagentWork' },
  { name: 'SideChatSelection' },
  { name: 'PendingMessage' },
  { name: 'ProjectInfo' },
  { name: 'SessionConfigPropertySchema' },
  { name: 'SessionConfigSchema' },
  { name: 'SessionConfigState' },
  { name: 'ChatConfigState' },
  // `isDeferred` is the Turn union discriminator, handled by
  // generateTurnUnion().
  { name: 'MaterializedTurn', omitProps: ['isDeferred'] },
  { name: 'DeferredTurn', omitProps: ['isDeferred'] },
  { name: 'ActiveTurn' },
  { name: 'Message' },
  { name: 'MessageOrigin' },
  { name: 'ChatInputOption' },
  { name: 'ChatInputTextAnswerValue' },
  { name: 'ChatInputNumberAnswerValue' },
  { name: 'ChatInputBooleanAnswerValue' },
  { name: 'ChatInputSelectedAnswerValue' },
  { name: 'ChatInputSelectedManyAnswerValue' },
  { name: 'ChatInputAnswered' },
  { name: 'ChatInputSkipped' },
  { name: 'ChatInputTextQuestion' },
  { name: 'ChatInputNumberQuestion' },
  { name: 'ChatInputBooleanQuestion' },
  { name: 'ChatInputSingleSelectQuestion' },
  { name: 'ChatInputMultiSelectQuestion' },
  { name: 'ChatInputRequest' },
  { name: 'TextPosition' },
  { name: 'TextRange' },
  { name: 'TextSelection' },
  { name: 'SimpleMessageAttachment' },
  { name: 'MessageEmbeddedResourceAttachment' },
  { name: 'MessageResourceAttachment' },
  { name: 'MessageAnnotationsAttachment' },
  { name: 'MessageChatAttachment' },
  { name: 'MarkdownResponsePart' },
  { name: 'ContentRef' },
  { name: 'ResourceResponsePart' },
  { name: 'ToolCallResponsePart' },
  { name: 'ReasoningResponsePart' },
  { name: 'SystemNotificationResponsePart' },
  { name: 'InputRequestResponsePart' },
  { name: 'ErrorResponsePart' },
  { name: 'ToolCallResult' },
  { name: 'ToolCallRiskAssessmentLoadingState' },
  { name: 'ToolCallRiskAssessmentCompleteState' },
  { name: 'ConfirmationOption' },
  { name: 'ToolCallStreamingState' },
  { name: 'ToolCallPendingConfirmationState' },
  { name: 'ToolCallRunningState' },
  { name: 'ToolCallAuthRequiredState' },
  { name: 'ToolCallPendingResultConfirmationState' },
  { name: 'ToolCallCompletedState' },
  { name: 'ToolCallCancelledState' },
  { name: 'ToolDefinition' },
  { name: 'ToolAnnotations' },
  { name: 'ToolResultTextContent' },
  { name: 'ToolResultEmbeddedResourceContent' },
  { name: 'ToolResultResourceContent' },
  { name: 'ToolResultFileEditContent' },
  { name: 'ToolResultTerminalContent' },
  { name: 'ToolResultSubagentContent' },
  { name: 'CustomizationLoadingState' },
  { name: 'CustomizationLoadedState' },
  { name: 'CustomizationDegradedState' },
  { name: 'CustomizationErrorState' },
  { name: 'PluginCustomization' },
  { name: 'ClientPluginCustomization' },
  { name: 'DirectoryCustomization' },
  { name: 'AgentCustomization' },
  { name: 'SkillCustomization' },
  { name: 'PromptCustomization' },
  { name: 'RuleCustomization' },
  { name: 'HookCustomization' },
  { name: 'McpServerCustomization' },
  { name: 'McpServerCustomizationApps' },
  { name: 'AhpMcpUiHostCapabilities' },
  { name: 'McpServerStartingState' },
  { name: 'McpServerReadyState' },
  { name: 'McpServerAuthRequiredState' },
  { name: 'McpServerErrorState' },
  { name: 'McpServerStoppedState' },
  { name: 'McpOAuthClient' },
  { name: 'McpAuthRequirement' },
  { name: 'ToolCallClientContributor' },
  { name: 'ToolCallMcpContributor' },
  { name: 'FileEditSide' },
  { name: 'FileEditDiffStats' },
  { name: 'FileEdit' },
  { name: 'FileEditCollection' },
  { name: 'TerminalCommandResult' },
  { name: 'TerminalInfo' },
  { name: 'TerminalClientClaim' },
  { name: 'TerminalSessionClaim' },
  { name: 'TerminalRunningLifecycleState' },
  { name: 'TerminalExitedLifecycleState' },
  { name: 'TerminalState' },
  { name: 'TerminalUnclassifiedPart' },
  { name: 'TerminalCommandPart' },
  { name: 'UsageInfo' },
  { name: 'ErrorInfo' },
  { name: 'Snapshot' },
  { name: 'EmptyState' },
  { name: 'Changeset' },
  { name: 'ChangesetCapabilities' },
  { name: 'ChangesetState' },
  { name: 'ChangesetFile' },
  { name: 'ChangesetOperation' },
  { name: 'AnnotationsSummary' },
  { name: 'AnnotationsState' },
  { name: 'AnnotationOrigin' },
  { name: 'Annotation' },
  { name: 'AnnotationEntry' },
  { name: 'TelemetryCapabilities' },
  { name: 'ResourceWatchState' },
  { name: 'ResourceChange' },
  { name: 'AutomationSessionOrigin' },
  { name: 'AutomationSchedule' },
  { name: 'AutomationScheduleTrigger' },
  { name: 'AutomationEventTrigger' },
  { name: 'AutomationOneTimeTrigger' },
  { name: 'AutomationTriggerEventDefinition' },
  { name: 'AutomationTriggerDefinition' },
  { name: 'AutomationSessionTemplate' },
  { name: 'AutomationDefinition' },
  { name: 'AutomationDefinitionPatch' },
  { name: 'AutomationAfterRunsCondition' },
  { name: 'AutomationAfterDateCondition' },
  { name: 'AutomationNewSessionTarget' },
  { name: 'AutomationPreviousSessionTarget' },
  { name: 'AutomationChatTarget' },
  { name: 'AutomationEntry' },
  { name: 'AutomationState' },
  { name: 'AutomationManualRunOrigin' },
  { name: 'AutomationTriggeredRunOrigin' },
  { name: 'AutomationPendingRunLifecycle' },
  { name: 'AutomationRunningRunLifecycle' },
  { name: 'AutomationCompletedRunLifecycle' },
  { name: 'AutomationFailedRunLifecycle' },
  { name: 'AutomationCancelledRunLifecycle' },
  { name: 'AutomationRunSummary' },
  { name: 'AutomationRunState' },
  { name: 'SearchCapability' },
  { name: 'SearchQuery' },
  { name: 'FileNamesSearchTarget' },
  { name: 'FileTextSearchTarget' },
  { name: 'SessionsSearchTarget' },
  { name: 'ChatMessagesSearchTarget' },
  { name: 'SearchHighlight' },
  { name: 'SearchMatch' },
  { name: 'FileNameSearchResult' },
  { name: 'FileTextSearchResult' },
  { name: 'SessionSearchResult' },
  { name: 'ChatMessageSearchResult' },
  { name: 'SearchPendingLifecycleState' },
  { name: 'SearchRunningLifecycleState' },
  { name: 'SearchCompletedLifecycleState' },
  { name: 'SearchFailedLifecycleState' },
  { name: 'SearchState' },
  { name: 'ModelSystemMessage' },
  { name: 'ModelUserMessage' },
  { name: 'ModelAssistantMessage' },
  { name: 'ModelToolCall' },
  { name: 'ModelToolCallResponsePart' },
  { name: 'ModelTextPart' },
  { name: 'ModelDataPart' },
  { name: 'ModelToolResultPart' },
  { name: 'ModelResponseRunningLifecycleState' },
  { name: 'ModelResponseCompletedLifecycleState' },
  { name: 'ModelResponseFailedLifecycleState' },
  { name: 'ModelResponseState' },
];

const RESPONSE_PART_UNION: UnionConfig = {
  name: 'ResponsePart',
  discriminantField: 'kind',
  doc: 'ResponsePart is a single part of a response stream (text, tool call, reasoning, content reference).',
  variants: [
    { variantName: 'Markdown', innerType: 'MarkdownResponsePart', wireValue: 'markdown' },
    { variantName: 'ContentRef', innerType: 'ResourceResponsePart', wireValue: 'contentRef' },
    { variantName: 'ToolCall', innerType: 'ToolCallResponsePart', wireValue: 'toolCall' },
    { variantName: 'Reasoning', innerType: 'ReasoningResponsePart', wireValue: 'reasoning' },
    { variantName: 'SystemNotification', innerType: 'SystemNotificationResponsePart', wireValue: 'systemNotification' },
    { variantName: 'InputRequest', innerType: 'InputRequestResponsePart', wireValue: 'inputRequest' },
    { variantName: 'Error', innerType: 'ErrorResponsePart', wireValue: 'error' },
  ],
  unknown: true,
};

const TOOL_CALL_STATE_UNION: UnionConfig = {
  name: 'ToolCallState',
  discriminantField: 'status',
  doc: 'ToolCallState is the full tool call lifecycle state.',
  variants: [
    { variantName: 'Streaming', innerType: 'ToolCallStreamingState', wireValue: 'streaming' },
    { variantName: 'PendingConfirmation', innerType: 'ToolCallPendingConfirmationState', wireValue: 'pending-confirmation' },
    { variantName: 'Running', innerType: 'ToolCallRunningState', wireValue: 'running' },
    { variantName: 'AuthRequired', innerType: 'ToolCallAuthRequiredState', wireValue: 'auth-required' },
    { variantName: 'PendingResultConfirmation', innerType: 'ToolCallPendingResultConfirmationState', wireValue: 'pending-result-confirmation' },
    { variantName: 'Completed', innerType: 'ToolCallCompletedState', wireValue: 'completed' },
    { variantName: 'Cancelled', innerType: 'ToolCallCancelledState', wireValue: 'cancelled' },
  ],
  unknown: true,
};

const TOOL_CALL_CONFIRMATION_STATE_UNION: UnionConfig = {
  name: 'ToolCallConfirmationState',
  discriminantField: 'status',
  doc: 'ToolCallConfirmationState is a tool call blocked on parameter- or result-confirmation.',
  variants: [
    { variantName: 'PendingConfirmation', innerType: 'ToolCallPendingConfirmationState', wireValue: 'pending-confirmation' },
    { variantName: 'PendingResultConfirmation', innerType: 'ToolCallPendingResultConfirmationState', wireValue: 'pending-result-confirmation' },
  ],
  unknown: true,
};

const TERMINAL_CLAIM_UNION: UnionConfig = {
  name: 'TerminalClaim',
  discriminantField: 'kind',
  doc: 'TerminalClaim identifies who currently holds a terminal.',
  variants: [
    { variantName: 'Client', innerType: 'TerminalClientClaim', wireValue: 'client' },
    { variantName: 'Session', innerType: 'TerminalSessionClaim', wireValue: 'session' },
  ],
  unknown: true,
};

const TERMINAL_CONTENT_PART_UNION: UnionConfig = {
  name: 'TerminalContentPart',
  discriminantField: 'type',
  doc: 'TerminalContentPart is a content part within terminal output.',
  variants: [
    { variantName: 'Unclassified', innerType: 'TerminalUnclassifiedPart', wireValue: 'unclassified' },
    { variantName: 'Command', innerType: 'TerminalCommandPart', wireValue: 'command' },
  ],
  unknown: true,
};

const CHAT_INPUT_QUESTION_UNION: UnionConfig = {
  name: 'ChatInputQuestion',
  discriminantField: 'kind',
  doc: 'ChatInputQuestion is one question within a chat input request.',
  variants: [
    { variantName: 'Text', innerType: 'ChatInputTextQuestion', wireValue: 'text' },
    { variantName: 'Number', innerType: 'ChatInputNumberQuestion', wireValue: 'number' },
    { variantName: 'Integer', innerType: 'ChatInputNumberQuestion', wireValue: 'integer' },
    { variantName: 'Boolean', innerType: 'ChatInputBooleanQuestion', wireValue: 'boolean' },
    { variantName: 'SingleSelect', innerType: 'ChatInputSingleSelectQuestion', wireValue: 'single-select' },
    { variantName: 'MultiSelect', innerType: 'ChatInputMultiSelectQuestion', wireValue: 'multi-select' },
  ],
  unknown: true,
};

const CHAT_INPUT_ANSWER_VALUE_UNION: UnionConfig = {
  name: 'ChatInputAnswerValue',
  discriminantField: 'kind',
  doc: 'ChatInputAnswerValue is the value captured for one answer.',
  variants: [
    { variantName: 'Text', innerType: 'ChatInputTextAnswerValue', wireValue: 'text' },
    { variantName: 'Number', innerType: 'ChatInputNumberAnswerValue', wireValue: 'number' },
    { variantName: 'Boolean', innerType: 'ChatInputBooleanAnswerValue', wireValue: 'boolean' },
    { variantName: 'Selected', innerType: 'ChatInputSelectedAnswerValue', wireValue: 'selected' },
    { variantName: 'SelectedMany', innerType: 'ChatInputSelectedManyAnswerValue', wireValue: 'selected-many' },
  ],
  unknown: true,
};

const CHAT_INPUT_ANSWER_UNION: UnionConfig = {
  name: 'ChatInputAnswer',
  discriminantField: 'state',
  doc: 'ChatInputAnswer is a draft, submitted, or skipped answer for one question.',
  variants: [
    { variantName: 'Draft', innerType: 'ChatInputAnswered', wireValue: 'draft' },
    { variantName: 'Submitted', innerType: 'ChatInputAnswered', wireValue: 'submitted' },
    { variantName: 'Skipped', innerType: 'ChatInputSkipped', wireValue: 'skipped' },
  ],
  unknown: true,
};

const TOOL_RESULT_CONTENT_UNION: UnionConfig = {
  name: 'ToolResultContent',
  discriminantField: 'type',
  doc: 'ToolResultContent is a content block in a tool result.',
  variants: [
    { variantName: 'Text', innerType: 'ToolResultTextContent', wireValue: 'text' },
    { variantName: 'EmbeddedResource', innerType: 'ToolResultEmbeddedResourceContent', wireValue: 'embeddedResource' },
    { variantName: 'Resource', innerType: 'ToolResultResourceContent', wireValue: 'resource' },
    { variantName: 'FileEdit', innerType: 'ToolResultFileEditContent', wireValue: 'fileEdit' },
    { variantName: 'Terminal', innerType: 'ToolResultTerminalContent', wireValue: 'terminal' },
    { variantName: 'Subagent', innerType: 'ToolResultSubagentContent', wireValue: 'subagent' },
  ],
  unknown: true,
};

const MESSAGE_ATTACHMENT_UNION: UnionConfig = {
  name: 'MessageAttachment',
  discriminantField: 'type',
  doc: 'MessageAttachment is an attachment associated with a Message.',
  variants: [
    { variantName: 'Simple', innerType: 'SimpleMessageAttachment', wireValue: 'simple' },
    { variantName: 'EmbeddedResource', innerType: 'MessageEmbeddedResourceAttachment', wireValue: 'embeddedResource' },
    { variantName: 'Resource', innerType: 'MessageResourceAttachment', wireValue: 'resource' },
    { variantName: 'Annotations', innerType: 'MessageAnnotationsAttachment', wireValue: 'annotations' },
    { variantName: 'Chat', innerType: 'MessageChatAttachment', wireValue: 'chat' },
  ],
  unknown: true,
};

const CUSTOMIZATION_UNION: UnionConfig = {
  name: 'Customization',
  discriminantField: 'type',
  doc: 'Customization is a top-level customization (plugin, directory, or bare MCP server).',
  variants: [
    { variantName: 'Plugin', innerType: 'PluginCustomization', wireValue: 'plugin' },
    { variantName: 'Directory', innerType: 'DirectoryCustomization', wireValue: 'directory' },
    { variantName: 'McpServer', innerType: 'McpServerCustomization', wireValue: 'mcpServer' },
  ],
  unknown: true,
};

const CHILD_CUSTOMIZATION_UNION: UnionConfig = {
  name: 'ChildCustomization',
  discriminantField: 'type',
  doc: 'ChildCustomization is a child customization living inside a plugin or directory.',
  variants: [
    { variantName: 'Agent', innerType: 'AgentCustomization', wireValue: 'agent' },
    { variantName: 'Skill', innerType: 'SkillCustomization', wireValue: 'skill' },
    { variantName: 'Prompt', innerType: 'PromptCustomization', wireValue: 'prompt' },
    { variantName: 'Rule', innerType: 'RuleCustomization', wireValue: 'rule' },
    { variantName: 'Hook', innerType: 'HookCustomization', wireValue: 'hook' },
    { variantName: 'McpServer', innerType: 'McpServerCustomization', wireValue: 'mcpServer' },
  ],
  unknown: true,
};

const CUSTOMIZATION_LOAD_STATE_UNION: UnionConfig = {
  name: 'CustomizationLoadState',
  discriminantField: 'kind',
  doc: 'CustomizationLoadState is the host-reported load state for a container customization.',
  variants: [
    { variantName: 'Loading', innerType: 'CustomizationLoadingState', wireValue: 'loading' },
    { variantName: 'Loaded', innerType: 'CustomizationLoadedState', wireValue: 'loaded' },
    { variantName: 'Degraded', innerType: 'CustomizationDegradedState', wireValue: 'degraded' },
    { variantName: 'Error', innerType: 'CustomizationErrorState', wireValue: 'error' },
  ],
  unknown: true,
};

const MCP_SERVER_STATUS_UNION: UnionConfig = {
  name: 'McpServerState',
  discriminantField: 'kind',
  doc: 'McpServerState is the discriminated lifecycle status of an MCP server customization.',
  variants: [
    { variantName: 'Starting', innerType: 'McpServerStartingState', wireValue: 'starting' },
    { variantName: 'Ready', innerType: 'McpServerReadyState', wireValue: 'ready' },
    { variantName: 'AuthRequired', innerType: 'McpServerAuthRequiredState', wireValue: 'authRequired' },
    { variantName: 'Error', innerType: 'McpServerErrorState', wireValue: 'error' },
    { variantName: 'Stopped', innerType: 'McpServerStoppedState', wireValue: 'stopped' },
  ],
  unknown: true,
};

const MODEL_SOURCE_STATUS_UNION: UnionConfig = {
  name: 'ModelSourceState',
  discriminantField: 'kind',
  doc: 'ModelSourceState is the discriminated lifecycle status of a registered model source.',
  variants: [
    { variantName: 'Starting', innerType: 'ModelSourceStartingState', wireValue: 'starting' },
    { variantName: 'Ready', innerType: 'ModelSourceReadyState', wireValue: 'ready' },
    { variantName: 'AuthRequired', innerType: 'ModelSourceAuthRequiredState', wireValue: 'authRequired' },
    { variantName: 'Error', innerType: 'ModelSourceErrorState', wireValue: 'error' },
  ],
  unknown: true,
};

const TOOL_CALL_CONTRIBUTOR_UNION: UnionConfig = {
  name: 'ToolCallContributor',
  discriminantField: 'kind',
  doc: 'ToolCallContributor identifies the contributor (client or MCP server) of a tool call.',
  variants: [
    { variantName: 'Client', innerType: 'ToolCallClientContributor', wireValue: 'client' },
    { variantName: 'Mcp', innerType: 'ToolCallMcpContributor', wireValue: 'mcp' },
  ],
  unknown: true,
};

const TOOL_CALL_RISK_ASSESSMENT_UNION: UnionConfig = {
  name: 'ToolCallRiskAssessment',
  discriminantField: 'status',
  doc: 'ToolCallRiskAssessment is an asynchronous model-judge risk assessment.',
  variants: [
    { variantName: 'Loading', innerType: 'ToolCallRiskAssessmentLoadingState', wireValue: 'loading' },
    { variantName: 'Complete', innerType: 'ToolCallRiskAssessmentCompleteState', wireValue: 'complete' },
  ],
  unknown: true,
};

const TERMINAL_LIFECYCLE_STATE_UNION: UnionConfig = {
  name: 'TerminalLifecycleState',
  discriminantField: 'status',
  doc: 'TerminalLifecycleState is the current lifecycle of a terminal process.',
  variants: [
    { variantName: 'Running', innerType: 'TerminalRunningLifecycleState', wireValue: 'running' },
    { variantName: 'Exited', innerType: 'TerminalExitedLifecycleState', wireValue: 'exited' },
  ],
};

const SESSION_INPUT_REQUEST_UNION: UnionConfig = {
  name: 'SessionInputRequest',
  discriminantField: 'kind',
  doc: 'SessionInputRequest is one outstanding piece of input a session is blocked on, aggregated across all chats.',
  variants: [
    { variantName: 'ChatInput', innerType: 'SessionChatInputRequest', wireValue: 'chatInput' },
    { variantName: 'ToolConfirmation', innerType: 'SessionToolConfirmationRequest', wireValue: 'toolConfirmation' },
    { variantName: 'ToolClientExecution', innerType: 'SessionToolClientExecutionRequest', wireValue: 'toolClientExecution' },
    { variantName: 'ToolAuthentication', innerType: 'SessionToolAuthenticationRequest', wireValue: 'toolAuthentication' },
  ],
  unknown: true,
};

const BACKGROUND_WORK_UNION: UnionConfig = {
  name: 'BackgroundWork',
  discriminantField: 'kind',
  doc: 'BackgroundWork is work that keeps running after the tool call that started it returns and will resume the owning chat when it finishes.',
  variants: [
    { variantName: 'Shell', innerType: 'BackgroundShellWork', wireValue: 'shell' },
    { variantName: 'Subagent', innerType: 'BackgroundSubagentWork', wireValue: 'subagent' },
  ],
  unknown: true,
};

const SESSION_ORIGIN_UNION: UnionConfig = {
  name: 'SessionOrigin',
  discriminantField: 'kind',
  doc: 'SessionOrigin is the durable origin of a session.',
  variants: [
    { variantName: 'Automation', innerType: 'AutomationSessionOrigin', wireValue: 'automation' },
  ],
  injectDiscriminantOnMarshal: true,
};

const AUTOMATION_TRIGGER_UNION: UnionConfig = {
  name: 'AutomationTrigger',
  discriminantField: 'kind',
  doc: 'AutomationTrigger is an automatic trigger for an automation.',
  variants: [
    { variantName: 'Schedule', innerType: 'AutomationScheduleTrigger', wireValue: 'schedule' },
    { variantName: 'Event', innerType: 'AutomationEventTrigger', wireValue: 'event' },
    { variantName: 'OneTime', innerType: 'AutomationOneTimeTrigger', wireValue: 'oneTime' },
  ],
  injectDiscriminantOnMarshal: true,
};

const AUTOMATION_DISABLE_CONDITION_UNION: UnionConfig = {
  name: 'AutomationDisableCondition',
  discriminantField: 'kind',
  doc: 'AutomationDisableCondition is an automation\'s self-disable rule.',
  variants: [
    { variantName: 'AfterRuns', innerType: 'AutomationAfterRunsCondition', wireValue: 'afterRuns' },
    { variantName: 'AfterDate', innerType: 'AutomationAfterDateCondition', wireValue: 'afterDate' },
  ],
  injectDiscriminantOnMarshal: true,
};

const AUTOMATION_TARGET_UNION: UnionConfig = {
  name: 'AutomationTarget',
  discriminantField: 'kind',
  doc: 'AutomationTarget is where an automation\'s runs send their message.',
  variants: [
    { variantName: 'NewSession', innerType: 'AutomationNewSessionTarget', wireValue: 'newSession' },
    { variantName: 'PreviousSession', innerType: 'AutomationPreviousSessionTarget', wireValue: 'previousSession' },
    { variantName: 'Chat', innerType: 'AutomationChatTarget', wireValue: 'chat' },
  ],
  injectDiscriminantOnMarshal: true,
};

const AUTOMATION_RUN_ORIGIN_UNION: UnionConfig = {
  name: 'AutomationRunOrigin',
  discriminantField: 'kind',
  doc: 'AutomationRunOrigin describes how an automation run was created.',
  variants: [
    { variantName: 'Manual', innerType: 'AutomationManualRunOrigin', wireValue: 'manual' },
    { variantName: 'Trigger', innerType: 'AutomationTriggeredRunOrigin', wireValue: 'trigger' },
  ],
  injectDiscriminantOnMarshal: true,
};

const AUTOMATION_RUN_LIFECYCLE_UNION: UnionConfig = {
  name: 'AutomationRunLifecycle',
  discriminantField: 'status',
  doc: 'AutomationRunLifecycle is the lifecycle of an automation run.',
  variants: [
    { variantName: 'Pending', innerType: 'AutomationPendingRunLifecycle', wireValue: 'pending' },
    { variantName: 'Running', innerType: 'AutomationRunningRunLifecycle', wireValue: 'running' },
    { variantName: 'Completed', innerType: 'AutomationCompletedRunLifecycle', wireValue: 'completed' },
    { variantName: 'Failed', innerType: 'AutomationFailedRunLifecycle', wireValue: 'failed' },
    { variantName: 'Cancelled', innerType: 'AutomationCancelledRunLifecycle', wireValue: 'cancelled' },
  ],
  injectDiscriminantOnMarshal: true,
};

const SEARCH_TARGET_UNION: UnionConfig = {
  name: 'SearchTarget',
  discriminantField: 'kind',
  doc: 'SearchTarget is one place to search.',
  variants: [
    { variantName: 'FileNames', innerType: 'FileNamesSearchTarget', wireValue: 'fileNames' },
    { variantName: 'FileText', innerType: 'FileTextSearchTarget', wireValue: 'fileText' },
    { variantName: 'Sessions', innerType: 'SessionsSearchTarget', wireValue: 'sessions' },
    { variantName: 'ChatMessages', innerType: 'ChatMessagesSearchTarget', wireValue: 'chatMessages' },
  ],
  unknown: true,
};

const SEARCH_RESULT_UNION: UnionConfig = {
  name: 'SearchResult',
  discriminantField: 'kind',
  doc: 'SearchResult is one search match.',
  variants: [
    { variantName: 'FileName', innerType: 'FileNameSearchResult', wireValue: 'fileName' },
    { variantName: 'FileText', innerType: 'FileTextSearchResult', wireValue: 'fileText' },
    { variantName: 'Session', innerType: 'SessionSearchResult', wireValue: 'session' },
    { variantName: 'ChatMessage', innerType: 'ChatMessageSearchResult', wireValue: 'chatMessage' },
  ],
  unknown: true,
};

const SEARCH_LIFECYCLE_UNION: UnionConfig = {
  name: 'SearchLifecycleState',
  discriminantField: 'status',
  doc: 'SearchLifecycleState is the lifecycle of a search.',
  variants: [
    { variantName: 'Pending', innerType: 'SearchPendingLifecycleState', wireValue: 'pending' },
    { variantName: 'Running', innerType: 'SearchRunningLifecycleState', wireValue: 'running' },
    { variantName: 'Completed', innerType: 'SearchCompletedLifecycleState', wireValue: 'completed' },
    { variantName: 'Failed', innerType: 'SearchFailedLifecycleState', wireValue: 'failed' },
  ],
  unknown: true,
  injectDiscriminantOnMarshal: true,
};

const MODEL_MESSAGE_UNION: UnionConfig = {
  name: 'ModelMessage',
  discriminantField: 'role',
  doc: 'ModelMessage is one message in the conversation a client sends in createModelResponse.',
  variants: [
    { variantName: 'System', innerType: 'ModelSystemMessage', wireValue: 'system' },
    { variantName: 'User', innerType: 'ModelUserMessage', wireValue: 'user' },
    { variantName: 'Assistant', innerType: 'ModelAssistantMessage', wireValue: 'assistant' },
  ],
  unknown: true,
  injectDiscriminantOnMarshal: true,
};

// A second union over chat's ResponsePartKind: it reuses chat's markdown and
// reasoning parts, with its own tool call variant.
const MODEL_ASSISTANT_PART_UNION: UnionConfig = {
  name: 'ModelAssistantPart',
  discriminantField: 'kind',
  doc: 'ModelAssistantPart is one part of a model\'s output: markdown, reasoning, or a tool call for the caller to run.',
  variants: [
    { variantName: 'Markdown', innerType: 'MarkdownResponsePart', wireValue: 'markdown' },
    { variantName: 'Reasoning', innerType: 'ReasoningResponsePart', wireValue: 'reasoning' },
    { variantName: 'ToolCall', innerType: 'ModelToolCallResponsePart', wireValue: 'toolCall' },
  ],
  unknown: true,
  injectDiscriminantOnMarshal: true,
};

const MODEL_USER_PART_UNION: UnionConfig = {
  name: 'ModelUserPart',
  discriminantField: 'kind',
  doc: 'ModelUserPart is one part of a user message: text, inline data, or a tool result.',
  variants: [
    { variantName: 'Text', innerType: 'ModelTextPart', wireValue: 'text' },
    { variantName: 'Data', innerType: 'ModelDataPart', wireValue: 'data' },
    { variantName: 'ToolResult', innerType: 'ModelToolResultPart', wireValue: 'toolResult' },
  ],
  unknown: true,
  injectDiscriminantOnMarshal: true,
};

// A subset of ToolResultContent over the same `type` discriminant.
const MODEL_TOOL_RESULT_CONTENT_UNION: UnionConfig = {
  name: 'ModelToolResultContent',
  discriminantField: 'type',
  doc: 'ModelToolResultContent is the tool result content a model takes: text or an embedded resource.',
  variants: [
    { variantName: 'Text', innerType: 'ToolResultTextContent', wireValue: 'text' },
    { variantName: 'EmbeddedResource', innerType: 'ToolResultEmbeddedResourceContent', wireValue: 'embeddedResource' },
  ],
  unknown: true,
  injectDiscriminantOnMarshal: true,
};

const MODEL_RESPONSE_LIFECYCLE_UNION: UnionConfig = {
  name: 'ModelResponseLifecycleState',
  discriminantField: 'status',
  doc: 'ModelResponseLifecycleState is the lifecycle of a model response.',
  variants: [
    { variantName: 'Running', innerType: 'ModelResponseRunningLifecycleState', wireValue: 'running' },
    { variantName: 'Completed', innerType: 'ModelResponseCompletedLifecycleState', wireValue: 'completed' },
    { variantName: 'Failed', innerType: 'ModelResponseFailedLifecycleState', wireValue: 'failed' },
  ],
  unknown: true,
  injectDiscriminantOnMarshal: true,
};

/**
 * `Turn = MaterializedTurn | DeferredTurn` is discriminated by the boolean
 * `isDeferred`, which the string-discriminant union emitter cannot express:
 * `true` selects `DeferredTurn`, anything else (absent, `false`) selects
 * `MaterializedTurn`. Neither variant struct carries the field;
 * `DeferredTurn` injects it on encode and `MaterializedTurn` never emits it.
 */
function generateTurnUnion(): string {
  return `// MarshalJSON encodes the deferred turn with its \`"isDeferred": true\` marker.
func (v DeferredTurn) MarshalJSON() ([]byte, error) {
\ttype wire DeferredTurn
\treturn json.Marshal(struct {
\t\twire
\t\tIsDeferred bool \`json:"isDeferred"\`
\t}{wire(v), true})
}

// Turn is a completed turn in ChatState.Turns: either a *MaterializedTurn
// with its full response or a *DeferredTurn, discriminated by the boolean
// "isDeferred" field.
type Turn struct {
\tValue isTurn
}

// isTurn is the marker interface implemented by every concrete variant of
// Turn.
type isTurn interface{ isTurn() }

func (*MaterializedTurn) isTurn() {}
func (*DeferredTurn) isTurn()     {}

// UnmarshalJSON decodes a *DeferredTurn when "isDeferred" is true and a
// *MaterializedTurn otherwise.
func (u *Turn) UnmarshalJSON(data []byte) error {
\tvar probe struct {
\t\tIsDeferred json.RawMessage \`json:"isDeferred"\`
\t}
\tif err := json.Unmarshal(data, &probe); err != nil {
\t\treturn err
\t}
\tif string(probe.IsDeferred) == "true" {
\t\tvar value DeferredTurn
\t\tif err := json.Unmarshal(data, &value); err != nil {
\t\t\treturn err
\t\t}
\t\tu.Value = &value
\t\treturn nil
\t}
\tvar value MaterializedTurn
\tif err := json.Unmarshal(data, &value); err != nil {
\t\treturn err
\t}
\tu.Value = &value
\treturn nil
}

// MarshalJSON encodes the active variant back to JSON.
func (u Turn) MarshalJSON() ([]byte, error) {
\tif u.Value == nil {
\t\treturn []byte("null"), nil
\t}
\treturn json.Marshal(u.Value)
}

// Materialized returns the materialized variant, if active.
func (u Turn) Materialized() (*MaterializedTurn, bool) {
\tv, ok := u.Value.(*MaterializedTurn)
\treturn v, ok
}

// Deferred returns the deferred variant, if active.
func (u Turn) Deferred() (*DeferredTurn, bool) {
\tv, ok := u.Value.(*DeferredTurn)
\treturn v, ok
}

// TurnId returns the id of the active variant, or "" when Value is nil.
func (u Turn) TurnId() string {
\tswitch v := u.Value.(type) {
\tcase *MaterializedTurn:
\t\treturn v.Id
\tcase *DeferredTurn:
\t\treturn v.Id
\t}
\treturn ""
}`;
}

function generateChatOriginGo(): string {
  return `// ChatOrigin describes how a chat came into existence.
type ChatOrigin struct {
\tValue isChatOrigin
}

// isChatOrigin is the marker interface for chat origin variants.
type isChatOrigin interface{ isChatOrigin() }

type ChatUserOrigin struct {
\tKind ChatOriginKind \`json:"kind"\`
}

func (*ChatUserOrigin) isChatOrigin() {}

type ChatForkOrigin struct {
\tKind   ChatOriginKind \`json:"kind"\`
\tChat   URI            \`json:"chat"\`
\tTurnId string         \`json:"turnId"\`
}

func (*ChatForkOrigin) isChatOrigin() {}

type ChatSideChatOrigin struct {
\tKind   ChatOriginKind \`json:"kind"\`
\tChat   URI            \`json:"chat"\`
\tTurnId string         \`json:"turnId"\`
\tSelection *SideChatSelection \`json:"selection,omitempty"\`
}

func (*ChatSideChatOrigin) isChatOrigin() {}

type ChatToolOrigin struct {
\tKind       ChatOriginKind \`json:"kind"\`
\tChat       URI            \`json:"chat"\`
\tToolCallId string         \`json:"toolCallId"\`
}

func (*ChatToolOrigin) isChatOrigin() {}

type ChatOriginUnknown struct {
\tRaw json.RawMessage
}

func (*ChatOriginUnknown) isChatOrigin() {}

func (o *ChatOrigin) UnmarshalJSON(data []byte) error {
\tdisc, _, err := readDiscriminator(data, "kind")
\tif err != nil {
\t\treturn err
\t}
\tswitch disc {
\tcase "user":
\t\tvar v ChatUserOrigin
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\to.Value = &v
\tcase "fork":
\t\tvar v ChatForkOrigin
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\to.Value = &v
\tcase "sideChat":
\t\tvar v ChatSideChatOrigin
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\to.Value = &v
\tcase "tool":
\t\tvar v ChatToolOrigin
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\to.Value = &v
\tdefault:
\t\traw := make(json.RawMessage, len(data))
\t\tcopy(raw, data)
\t\to.Value = &ChatOriginUnknown{Raw: raw}
\t}
\treturn nil
}

func (o ChatOrigin) MarshalJSON() ([]byte, error) {
\tif unk, ok := o.Value.(*ChatOriginUnknown); ok {
\t\tif len(unk.Raw) == 0 {
\t\t\treturn []byte("null"), nil
\t\t}
\t\treturn unk.Raw, nil
\t}
\tif o.Value == nil {
\t\treturn []byte("null"), nil
\t}
\treturn json.Marshal(o.Value)
}`;
}

function generateSnapshotState(): string {
  return `// SnapshotState is the state payload of a snapshot — root, session,
// chat, canvas, terminal, changeset, resource-watch, annotations, automation catalogue,
// automation-run, search, model response, or empty state. The active
// variant is chosen by which pointer field is non-nil; UnmarshalJSON probes
// for required fields in the canonical order
// (empty → automationRun → automations → search → modelResponse → session → chat → canvas →
// terminal → changeset → resourceWatch → annotations → root). An object with no members
// is an empty state, used by channels whose state has no fields. A state that
// matches none of these, such as the state of a channel added in a later
// protocol version, is kept as raw JSON in Unknown.
type SnapshotState struct {
\tEmpty         *EmptyState         \`json:"-"\`
\tUnknown       json.RawMessage     \`json:"-"\`
\tRoot          *RootState          \`json:"-"\`
\tSession       *SessionState       \`json:"-"\`
\tChat          *ChatState          \`json:"-"\`
\tCanvas        *CanvasState        \`json:"-"\`
\tTerminal      *TerminalState      \`json:"-"\`
\tChangeset     *ChangesetState     \`json:"-"\`
\tResourceWatch *ResourceWatchState \`json:"-"\`
\tAnnotations   *AnnotationsState   \`json:"-"\`
\tAutomations   *AutomationState       \`json:"-"\`
\tAutomationRun *AutomationRunState \`json:"-"\`
\tSearch        *SearchState        \`json:"-"\`
\tModelResponse *ModelResponseState  \`json:"-"\`
}

// MarshalJSON encodes whichever variant is currently populated.
func (s SnapshotState) MarshalJSON() ([]byte, error) {
\tswitch {
\tcase s.Empty != nil:
\t\treturn json.Marshal(s.Empty)
\tcase s.AutomationRun != nil:
\t\treturn json.Marshal(s.AutomationRun)
\tcase s.Automations != nil:
\t\treturn json.Marshal(s.Automations)
\tcase s.Session != nil:
\t\treturn json.Marshal(s.Session)
\tcase s.Chat != nil:
\t\treturn json.Marshal(s.Chat)
\tcase s.Canvas != nil:
\t\treturn json.Marshal(s.Canvas)
\tcase s.Search != nil:
\t\treturn json.Marshal(s.Search)
\tcase s.ModelResponse != nil:
\t\treturn json.Marshal(s.ModelResponse)
\tcase s.Terminal != nil:
\t\treturn json.Marshal(s.Terminal)
\tcase s.Changeset != nil:
\t\treturn json.Marshal(s.Changeset)
\tcase s.ResourceWatch != nil:
\t\treturn json.Marshal(s.ResourceWatch)
\tcase s.Annotations != nil:
\t\treturn json.Marshal(s.Annotations)
\tcase s.Root != nil:
\t\treturn json.Marshal(s.Root)
\tcase s.Unknown != nil:
\t\treturn s.Unknown, nil
\tdefault:
\t\treturn []byte("null"), nil
\t}
}

// UnmarshalJSON tries each concrete variant in turn and keeps the first
// one that decodes without losing any of its required fields.
func (s *SnapshotState) UnmarshalJSON(data []byte) error {
\t*s = SnapshotState{}
\tvar probe map[string]json.RawMessage
\tif err := json.Unmarshal(data, &probe); err != nil {
\t\treturn err
\t}
\tswitch {
\tcase len(probe) == 0:
\t\ts.Empty = &EmptyState{}
\tcase containsAll(probe, "automation", "origin", "sessions"):
\t\tvar v AutomationRunState
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\ts.AutomationRun = &v
\tcase containsAll(probe, "entries"):
\t\tvar v AutomationState
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\ts.Automations = &v
\t// SearchState also has a required \`lifecycle\`, so probe it before SessionState.
\tcase containsAll(probe, "query", "results"):
\t\tvar v SearchState
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\ts.Search = &v
\t// ModelResponseState also has a required \`lifecycle\`, so probe it before SessionState.
\tcase containsAll(probe, "parts", "lifecycle"):
\t\tvar v ModelResponseState
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\ts.ModelResponse = &v
\tcase containsAll(probe, "lifecycle"):
\t\tvar v SessionState
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\ts.Session = &v
\tcase containsAll(probe, "turns"):
\t\tvar v ChatState
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\ts.Chat = &v
\tcase containsAll(probe, "instanceId", "extensionId", "canvasId"):
\t\tvar v CanvasState
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\ts.Canvas = &v
\tcase containsAll(probe, "content"):
\t\tvar v TerminalState
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\ts.Terminal = &v
\tcase containsAll(probe, "status", "files"):
\t\tvar v ChangesetState
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\ts.Changeset = &v
\tcase containsAll(probe, "root", "recursive"):
\t\tvar v ResourceWatchState
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\ts.ResourceWatch = &v
\tcase containsAll(probe, "annotations"):
\t\tvar v AnnotationsState
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\ts.Annotations = &v
\tcase containsAll(probe, "agents"):
\t\tvar v RootState
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\ts.Root = &v
\tdefault:
\t\t// A state from a later protocol version: keep it rather than fail.
\t\ts.Unknown = append(json.RawMessage(nil), data...)
\t}
\treturn nil
}

func containsAll(m map[string]json.RawMessage, keys ...string) bool {
\tfor _, k := range keys {
\t\tif _, ok := m[k]; !ok {
\t\t\treturn false
\t\t}
\t}
\treturn true
}`;
}

function generateToolInput(): string {
  return `// ToolInput is raw tool input represented inline or by content reference.
type ToolInput struct {
\tInline     *string
\tContentRef *ContentRef
}

func (t ToolInput) MarshalJSON() ([]byte, error) {
\tif t.Inline != nil {
\t\treturn json.Marshal(*t.Inline)
\t}
\tif t.ContentRef != nil {
\t\treturn json.Marshal(t.ContentRef)
\t}
\treturn []byte("null"), nil
}

func (t *ToolInput) UnmarshalJSON(data []byte) error {
\t*t = ToolInput{}
\tvar inline string
\tif err := json.Unmarshal(data, &inline); err == nil {
\t\tt.Inline = &inline
\t\treturn nil
\t}
\tvar ref ContentRef
\tif err := json.Unmarshal(data, &ref); err != nil {
\t\treturn err
\t}
\tt.ContentRef = &ref
\treturn nil
}`;
}

function generateStateFile(project: Project): string {
  const lines: string[] = [HEADER_WITH_IMPORTS];

  lines.push('// ─── Enums ────────────────────────────────────────────────────────────\n');
  for (const enumName of STATE_ENUMS) {
    const decl = findEnum(project, enumName);
    if (decl) {
      lines.push(generateEnum(decl));
      lines.push('');
    }
  }

  lines.push('// ─── Structs ──────────────────────────────────────────────────────────\n');
  for (const entry of STATE_STRUCTS) {
    try {
      lines.push(
        generateStructFromInterface(project, entry.name, entry.goName, {
          omitDiscriminants: entry.omitDiscriminants,
          omitProps: entry.omitProps,
        }),
      );
      lines.push('');
    } catch (e) {
      lines.push(`// TODO: could not generate ${entry.name}: ${e}`);
      lines.push('');
    }
  }

  lines.push('// ─── Customization Enablement Union ───────────────────────────────────────');
  lines.push('');
  lines.push(generateCustomizationEnablementGo(project));
  lines.push('');

  lines.push(generateToolInput());
  lines.push('');

  lines.push('// ─── Discriminated Unions ─────────────────────────────────────────────\n');
  lines.push(generateDiscriminatedUnion(project, RESPONSE_PART_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, TOOL_CALL_STATE_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, TOOL_CALL_CONFIRMATION_STATE_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, TERMINAL_CLAIM_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, TERMINAL_CONTENT_PART_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, CHAT_INPUT_QUESTION_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, CHAT_INPUT_ANSWER_VALUE_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, CHAT_INPUT_ANSWER_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, TOOL_RESULT_CONTENT_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, MESSAGE_ATTACHMENT_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, CUSTOMIZATION_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, CHILD_CUSTOMIZATION_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, CUSTOMIZATION_LOAD_STATE_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, MCP_SERVER_STATUS_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, MODEL_SOURCE_STATUS_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, TOOL_CALL_CONTRIBUTOR_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, TOOL_CALL_RISK_ASSESSMENT_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, TERMINAL_LIFECYCLE_STATE_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, SESSION_INPUT_REQUEST_UNION));
  lines.push(generateDiscriminatedUnion(project, BACKGROUND_WORK_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, SESSION_ORIGIN_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, AUTOMATION_TRIGGER_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, AUTOMATION_DISABLE_CONDITION_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, AUTOMATION_TARGET_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, AUTOMATION_RUN_ORIGIN_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, AUTOMATION_RUN_LIFECYCLE_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, SEARCH_TARGET_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, SEARCH_RESULT_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, SEARCH_LIFECYCLE_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, MODEL_MESSAGE_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, MODEL_ASSISTANT_PART_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, MODEL_USER_PART_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, MODEL_TOOL_RESULT_CONTENT_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, MODEL_RESPONSE_LIFECYCLE_UNION));
  lines.push('');
  lines.push(generateTurnUnion());
  lines.push('');
  lines.push(generateChatOriginGo());
  lines.push('');
  lines.push(generateSnapshotState());
  lines.push('');

  return lines.join('\n');
}

// ─── Actions File Generator ──────────────────────────────────────────────────

const ACTION_VARIANTS: {
  type: string;
  variantName: string;
  tsInterface: string;
}[] = [
  { type: 'root/agentsChanged', variantName: 'RootAgentsChanged', tsInterface: 'RootAgentsChangedAction' },
  { type: 'root/activeSessionsChanged', variantName: 'RootActiveSessionsChanged', tsInterface: 'RootActiveSessionsChangedAction' },
  { type: 'root/configChanged', variantName: 'RootConfigChanged', tsInterface: 'RootConfigChangedAction' },
  { type: 'root/modelSourceSet', variantName: 'RootModelSourceSet', tsInterface: 'RootModelSourceSetAction' },
  { type: 'root/modelSourceRemoved', variantName: 'RootModelSourceRemoved', tsInterface: 'RootModelSourceRemovedAction' },
  { type: 'root/modelSourceRegisterRequested', variantName: 'RootModelSourceRegisterRequested', tsInterface: 'RootModelSourceRegisterRequestedAction' },
  { type: 'session/ready', variantName: 'SessionReady', tsInterface: 'SessionReadyAction' },
  { type: 'session/creationFailed', variantName: 'SessionCreationFailed', tsInterface: 'SessionCreationFailedAction' },
  { type: 'session/chatAdded', variantName: 'SessionChatAdded', tsInterface: 'SessionChatAddedAction' },
  { type: 'session/chatRemoved', variantName: 'SessionChatRemoved', tsInterface: 'SessionChatRemovedAction' },
  { type: 'session/chatUpdated', variantName: 'SessionChatUpdated', tsInterface: 'SessionChatUpdatedAction' },
  { type: 'session/chatsReordered', variantName: 'SessionChatsReordered', tsInterface: 'SessionChatsReorderedAction' },
  { type: 'session/defaultChatChanged', variantName: 'SessionDefaultChatChanged', tsInterface: 'SessionDefaultChatChangedAction' },
  { type: 'chat/turnStarted', variantName: 'ChatTurnStarted', tsInterface: 'ChatTurnStartedAction' },
  { type: 'chat/delta', variantName: 'ChatDelta', tsInterface: 'ChatDeltaAction' },
  { type: 'chat/responsePart', variantName: 'ChatResponsePart', tsInterface: 'ChatResponsePartAction' },
  { type: 'chat/toolCallStart', variantName: 'ChatToolCallStart', tsInterface: 'ChatToolCallStartAction' },
  { type: 'chat/toolCallDelta', variantName: 'ChatToolCallDelta', tsInterface: 'ChatToolCallDeltaAction' },
  { type: 'chat/toolCallReady', variantName: 'ChatToolCallReady', tsInterface: 'ChatToolCallReadyAction' },
  { type: 'chat/toolCallConfirmed', variantName: 'ChatToolCallConfirmed', tsInterface: '_chat_tool_call_confirmed_' },
  { type: 'chat/toolCallComplete', variantName: 'ChatToolCallComplete', tsInterface: 'ChatToolCallCompleteAction' },
  { type: 'chat/toolCallResultConfirmed', variantName: 'ChatToolCallResultConfirmed', tsInterface: 'ChatToolCallResultConfirmedAction' },
  { type: 'chat/toolCallContentChanged', variantName: 'ChatToolCallContentChanged', tsInterface: 'ChatToolCallContentChangedAction' },
  { type: 'chat/toolCallAuthRequired', variantName: 'ChatToolCallAuthRequired', tsInterface: 'ChatToolCallAuthRequiredAction' },
  { type: 'chat/toolCallAuthResolved', variantName: 'ChatToolCallAuthResolved', tsInterface: 'ChatToolCallAuthResolvedAction' },
  { type: 'chat/turnComplete', variantName: 'ChatTurnComplete', tsInterface: 'ChatTurnCompleteAction' },
  { type: 'chat/turnCancelled', variantName: 'ChatTurnCancelled', tsInterface: 'ChatTurnCancelledAction' },
  { type: 'chat/error', variantName: 'ChatError', tsInterface: 'ChatErrorAction' },
  { type: 'chat/turnResume', variantName: 'ChatTurnResume', tsInterface: 'ChatTurnResumeAction' },
  { type: 'chat/activityChanged', variantName: 'ChatActivityChanged', tsInterface: 'ChatActivityChangedAction' },
  { type: 'chat/backgroundWorkSet', variantName: 'ChatBackgroundWorkSet', tsInterface: 'ChatBackgroundWorkSetAction' },
  { type: 'chat/backgroundWorkRemoved', variantName: 'ChatBackgroundWorkRemoved', tsInterface: 'ChatBackgroundWorkRemovedAction' },
  { type: 'chat/movableChanged', variantName: 'ChatMovableChanged', tsInterface: 'ChatMovableChangedAction' },
  { type: 'chat/changesetsChanged', variantName: 'ChatChangesetsChanged', tsInterface: 'ChatChangesetsChangedAction' },
  { type: 'chat/canvasesChanged', variantName: 'ChatCanvasesChanged', tsInterface: 'ChatCanvasesChangedAction' },
  { type: 'canvas/stateChanged', variantName: 'CanvasStateChanged', tsInterface: 'CanvasStateChangedAction' },
  { type: 'session/titleChanged', variantName: 'SessionTitleChanged', tsInterface: 'SessionTitleChangedAction' },
  { type: 'chat/usage', variantName: 'ChatUsage', tsInterface: 'ChatUsageAction' },
  { type: 'chat/reasoning', variantName: 'ChatReasoning', tsInterface: 'ChatReasoningAction' },
  { type: 'chat/pendingMessageSet', variantName: 'ChatPendingMessageSet', tsInterface: 'ChatPendingMessageSetAction' },
  { type: 'chat/pendingMessageRemoved', variantName: 'ChatPendingMessageRemoved', tsInterface: 'ChatPendingMessageRemovedAction' },
  { type: 'chat/queuedMessagesReordered', variantName: 'ChatQueuedMessagesReordered', tsInterface: 'ChatQueuedMessagesReorderedAction' },
  { type: 'chat/draftChanged', variantName: 'ChatDraftChanged', tsInterface: 'ChatDraftChangedAction' },
  { type: 'chat/isReadChanged', variantName: 'ChatIsReadChanged', tsInterface: 'ChatIsReadChangedAction' },
  { type: 'chat/isArchivedChanged', variantName: 'ChatIsArchivedChanged', tsInterface: 'ChatIsArchivedChangedAction' },
  { type: 'chat/configChanged', variantName: 'ChatConfigChanged', tsInterface: 'ChatConfigChangedAction' },
  { type: 'chat/moved', variantName: 'ChatMoved', tsInterface: 'ChatMovedAction' },
  { type: 'chat/inputRequested', variantName: 'ChatInputRequested', tsInterface: 'ChatInputRequestedAction' },
  { type: 'chat/inputAnswerChanged', variantName: 'ChatInputAnswerChanged', tsInterface: 'ChatInputAnswerChangedAction' },
  { type: 'chat/inputCompleted', variantName: 'ChatInputCompleted', tsInterface: 'ChatInputCompletedAction' },
  { type: 'chat/truncated', variantName: 'ChatTruncated', tsInterface: 'ChatTruncatedAction' },
  { type: 'chat/turnsLoaded', variantName: 'ChatTurnsLoaded', tsInterface: 'ChatTurnsLoadedAction' },
  { type: 'chat/turnsMaterialized', variantName: 'ChatTurnsMaterialized', tsInterface: 'ChatTurnsMaterializedAction' },
  { type: 'session/isReadChanged', variantName: 'SessionIsReadChanged', tsInterface: 'SessionIsReadChangedAction' },
  { type: 'session/isArchivedChanged', variantName: 'SessionIsArchivedChanged', tsInterface: 'SessionIsArchivedChangedAction' },
  { type: 'session/activityChanged', variantName: 'SessionActivityChanged', tsInterface: 'SessionActivityChangedAction' },
  { type: 'session/changesetsChanged', variantName: 'SessionChangesetsChanged', tsInterface: 'SessionChangesetsChangedAction' },
  { type: 'session/serverToolsChanged', variantName: 'SessionServerToolsChanged', tsInterface: 'SessionServerToolsChangedAction' },
  { type: 'session/activeClientSet', variantName: 'SessionActiveClientSet', tsInterface: 'SessionActiveClientSetAction' },
  { type: 'session/activeClientRemoved', variantName: 'SessionActiveClientRemoved', tsInterface: 'SessionActiveClientRemovedAction' },
  { type: 'session/workingDirectorySet', variantName: 'SessionWorkingDirectorySet', tsInterface: 'SessionWorkingDirectorySetAction' },
  { type: 'session/workingDirectoryRemoved', variantName: 'SessionWorkingDirectoryRemoved', tsInterface: 'SessionWorkingDirectoryRemovedAction' },
  { type: 'session/workingDirectoryReplaced', variantName: 'SessionWorkingDirectoryReplaced', tsInterface: 'SessionWorkingDirectoryReplacedAction' },
  { type: 'chat/workingDirectorySet', variantName: 'ChatWorkingDirectorySet', tsInterface: 'ChatWorkingDirectorySetAction' },
  { type: 'chat/workingDirectoryRemoved', variantName: 'ChatWorkingDirectoryRemoved', tsInterface: 'ChatWorkingDirectoryRemovedAction' },
  { type: 'session/inputNeededSet', variantName: 'SessionInputNeededSet', tsInterface: 'SessionInputNeededSetAction' },
  { type: 'session/inputNeededRemoved', variantName: 'SessionInputNeededRemoved', tsInterface: 'SessionInputNeededRemovedAction' },
  { type: 'session/customizationsChanged', variantName: 'SessionCustomizationsChanged', tsInterface: 'SessionCustomizationsChangedAction' },
  { type: 'session/customizationToggled', variantName: 'SessionCustomizationToggled', tsInterface: 'SessionCustomizationToggledAction' },
  { type: 'session/customizationUpdated', variantName: 'SessionCustomizationUpdated', tsInterface: 'SessionCustomizationUpdatedAction' },
  { type: 'session/customizationRemoved', variantName: 'SessionCustomizationRemoved', tsInterface: 'SessionCustomizationRemovedAction' },
  { type: 'session/mcpServerStateChanged', variantName: 'SessionMcpServerStateChanged', tsInterface: 'SessionMcpServerStateChangedAction' },
  { type: 'session/mcpServerStartRequested', variantName: 'SessionMcpServerStartRequested', tsInterface: 'SessionMcpServerStartRequestedAction' },
  { type: 'session/mcpServerStopRequested', variantName: 'SessionMcpServerStopRequested', tsInterface: 'SessionMcpServerStopRequestedAction' },
  { type: 'session/mcpServerBackgroundRequested', variantName: 'SessionMcpServerBackgroundRequested', tsInterface: 'SessionMcpServerBackgroundRequestedAction' },
  { type: 'session/configChanged', variantName: 'SessionConfigChanged', tsInterface: 'SessionConfigChangedAction' },
  { type: 'session/metaChanged', variantName: 'SessionMetaChanged', tsInterface: 'SessionMetaChangedAction' },
  { type: 'changeset/statusChanged', variantName: 'ChangesetStatusChanged', tsInterface: 'ChangesetStatusChangedAction' },
  { type: 'changeset/fileSet', variantName: 'ChangesetFileSet', tsInterface: 'ChangesetFileSetAction' },
  { type: 'changeset/fileRemoved', variantName: 'ChangesetFileRemoved', tsInterface: 'ChangesetFileRemovedAction' },
  { type: 'changeset/filesReviewChanged', variantName: 'ChangesetFilesReviewChanged', tsInterface: 'ChangesetFilesReviewChangedAction' },
  { type: 'changeset/contentChanged', variantName: 'ChangesetContentChanged', tsInterface: 'ChangesetContentChangedAction' },
  { type: 'changeset/operationsChanged', variantName: 'ChangesetOperationsChanged', tsInterface: 'ChangesetOperationsChangedAction' },
  { type: 'changeset/operationStatusChanged', variantName: 'ChangesetOperationStatusChanged', tsInterface: 'ChangesetOperationStatusChangedAction' },
  { type: 'changeset/cleared', variantName: 'ChangesetCleared', tsInterface: 'ChangesetClearedAction' },
  { type: 'annotations/set', variantName: 'AnnotationsSet', tsInterface: 'AnnotationsSetAction' },
  { type: 'annotations/updated', variantName: 'AnnotationsUpdated', tsInterface: 'AnnotationsUpdatedAction' },
  { type: 'annotations/removed', variantName: 'AnnotationsRemoved', tsInterface: 'AnnotationsRemovedAction' },
  { type: 'annotations/entrySet', variantName: 'AnnotationsEntrySet', tsInterface: 'AnnotationsEntrySetAction' },
  { type: 'annotations/entryRemoved', variantName: 'AnnotationsEntryRemoved', tsInterface: 'AnnotationsEntryRemovedAction' },
  { type: 'root/terminalsChanged', variantName: 'RootTerminalsChanged', tsInterface: 'RootTerminalsChangedAction' },
  { type: 'terminal/data', variantName: 'TerminalData', tsInterface: 'TerminalDataAction' },
  { type: 'terminal/input', variantName: 'TerminalInput', tsInterface: 'TerminalInputAction' },
  { type: 'terminal/resized', variantName: 'TerminalResized', tsInterface: 'TerminalResizedAction' },
  { type: 'terminal/claimed', variantName: 'TerminalClaimed', tsInterface: 'TerminalClaimedAction' },
  { type: 'terminal/titleChanged', variantName: 'TerminalTitleChanged', tsInterface: 'TerminalTitleChangedAction' },
  { type: 'terminal/cwdChanged', variantName: 'TerminalCwdChanged', tsInterface: 'TerminalCwdChangedAction' },
  { type: 'terminal/exited', variantName: 'TerminalExited', tsInterface: 'TerminalExitedAction' },
  { type: 'terminal/cleared', variantName: 'TerminalCleared', tsInterface: 'TerminalClearedAction' },
  { type: 'terminal/commandDetectionAvailable', variantName: 'TerminalCommandDetectionAvailable', tsInterface: 'TerminalCommandDetectionAvailableAction' },
  { type: 'terminal/commandExecuted', variantName: 'TerminalCommandExecuted', tsInterface: 'TerminalCommandExecutedAction' },
  { type: 'terminal/commandFinished', variantName: 'TerminalCommandFinished', tsInterface: 'TerminalCommandFinishedAction' },
  { type: 'resourceWatch/changed', variantName: 'ResourceWatchChanged', tsInterface: 'ResourceWatchChangedAction' },
  { type: 'search/queryChanged', variantName: 'SearchQueryChanged', tsInterface: 'SearchQueryChangedAction' },
  { type: 'search/resultsChanged', variantName: 'SearchResultsChanged', tsInterface: 'SearchResultsChangedAction' },
  { type: 'search/lifecycleChanged', variantName: 'SearchLifecycleChanged', tsInterface: 'SearchLifecycleChangedAction' },
  { type: 'modelResponse/part', variantName: 'ModelResponsePart', tsInterface: 'ModelResponsePartAction' },
  { type: 'modelResponse/delta', variantName: 'ModelResponseDelta', tsInterface: 'ModelResponseDeltaAction' },
  { type: 'modelResponse/reasoning', variantName: 'ModelResponseReasoning', tsInterface: 'ModelResponseReasoningAction' },
  { type: 'modelResponse/lifecycleChanged', variantName: 'ModelResponseLifecycleChanged', tsInterface: 'ModelResponseLifecycleChangedAction' },
  { type: 'automation/createRequested', variantName: 'AutomationCreateRequested', tsInterface: 'AutomationCreateRequestedAction' },
  { type: 'automation/updateRequested', variantName: 'AutomationUpdateRequested', tsInterface: 'AutomationUpdateRequestedAction' },
  { type: 'automation/set', variantName: 'AutomationSet', tsInterface: 'AutomationSetAction' },
  { type: 'automation/removed', variantName: 'AutomationRemoved', tsInterface: 'AutomationRemovedAction' },
  { type: 'automationRun/lifecycleChanged', variantName: 'AutomationRunLifecycleChanged', tsInterface: 'AutomationRunLifecycleChangedAction' },
  { type: 'automationRun/sessionSet', variantName: 'AutomationRunSessionSet', tsInterface: 'AutomationRunSessionSetAction' },
  { type: 'automationRun/sessionRemoved', variantName: 'AutomationRunSessionRemoved', tsInterface: 'AutomationRunSessionRemovedAction' },
  { type: 'automationRun/primarySessionChanged', variantName: 'AutomationRunPrimarySessionChanged', tsInterface: 'AutomationRunPrimarySessionChangedAction' },
  { type: 'automationRun/cancelRequested', variantName: 'AutomationRunCancelRequested', tsInterface: 'AutomationRunCancelRequestedAction' },
];

function generateMergedChatToolCallConfirmedStruct(): string {
  return `// ChatToolCallConfirmedAction is the client approves or denies a
// pending tool call (merged approved + denied variants on the wire).
type ChatToolCallConfirmedAction struct {
\tType            ActionType                     \`json:"type"\`
\tTurnId          string                         \`json:"turnId"\`
\tToolCallId      string                         \`json:"toolCallId"\`
\tMeta            map[string]json.RawMessage     \`json:"_meta,omitempty"\`
\tApproved        bool                           \`json:"approved"\`
\tConfirmed       *ToolCallConfirmationReason    \`json:"confirmed,omitempty"\`
\tReason          *ToolCallCancellationReason    \`json:"reason,omitempty"\`
\tEditedToolInput *string                        \`json:"editedToolInput,omitempty"\`
\tUserSuggestion  *Message                       \`json:"userSuggestion,omitempty"\`
\tReasonMessage   *StringOrMarkdown              \`json:"reasonMessage,omitempty"\`
\tSelectedOptionId *string                       \`json:"selectedOptionId,omitempty"\`
}`;
}

function generateActionEnvelope(): string {
  // origin is `ActionOrigin | undefined`; the `| undefined` sentinel serializes to ABSENT,
  // so it omits when empty — consistent with activity/usage and every other client.
  return `// ActionEnvelope wraps every action with the channel URI it
// belongs to, the server-assigned monotonic sequence number, and an
// optional origin record.
type ActionEnvelope struct {
\tChannel         URI           \`json:"channel"\`
\tAction          StateAction   \`json:"action"\`
\tServerSeq       int64         \`json:"serverSeq"\`
\tOrigin          *ActionOrigin \`json:"origin,omitempty"\`
\tRejectionReason *string       \`json:"rejectionReason,omitempty"\`
}`;
}

function generateActionTypeEnum(project: Project): string {
  const decl = findEnum(project, 'ActionType');
  if (!decl) return '// TODO: ActionType enum not found';
  return generateEnum(decl);
}

function generateActionsUnion(project: Project): string {
  const cfg: UnionConfig = {
    name: 'StateAction',
    discriminantField: 'type',
    doc: 'StateAction is the discriminated union of every state action.',
    variants: ACTION_VARIANTS.map((v) => ({
      variantName: v.variantName,
      innerType:
        v.tsInterface === '_chat_tool_call_confirmed_'
          ? 'ChatToolCallConfirmedAction'
          : stripIPrefix(v.tsInterface),
      wireValue: v.type,
    })),
    discriminatorEnum: 'ActionType',
  };
  return generateDiscriminatedUnion(project, cfg);
}

function generateActionsFile(project: Project): string {
  const lines: string[] = [HEADER_WITH_IMPORTS];

  lines.push('// ─── ActionType ──────────────────────────────────────────────────────\n');
  lines.push(generateActionTypeEnum(project));
  lines.push('');

  lines.push('// ─── Action Envelope ─────────────────────────────────────────────────\n');
  lines.push(generateStructFromInterface(project, 'ActionOrigin'));
  lines.push('');
  lines.push(generateActionEnvelope());
  lines.push('');

  lines.push('// ─── Action Payloads ─────────────────────────────────────────────────\n');
  for (const v of ACTION_VARIANTS) {
    if (v.tsInterface === '_chat_tool_call_confirmed_') {
      lines.push(generateMergedChatToolCallConfirmedStruct());
      lines.push('');
      continue;
    }
    try {
      lines.push(
        generateStructFromInterface(project, v.tsInterface, undefined, {
          includeDiscriminants: true,
        }),
      );
      lines.push('');
    } catch (e) {
      lines.push(`// TODO: could not generate ${v.tsInterface}: ${e}`);
      lines.push('');
    }
  }

  lines.push('// ─── StateAction Union ───────────────────────────────────────────────\n');
  lines.push(generateActionsUnion(project));
  lines.push('');

  return lines.join('\n');
}

// ─── Commands File Generator ─────────────────────────────────────────────────

const COMMAND_ENUMS = ['ReconnectResultType', 'ChatSourceKind', 'ChatMoveDestinationKind', 'PathStyle', 'ContentEncoding', 'CompletionItemKind', 'ResourceType', 'ResourceWriteMode', 'AuthenticateTargetKind', 'AutomationProblemSeverity', 'ModelToolMode', 'ModelRequesterKind'];

const COMMAND_STRUCTS: { name: string; omitDiscriminants?: boolean; goName?: string }[] = [
  { name: 'CreateTcpConnectionParams' }, { name: 'CreateTcpConnectionResult' },
  { name: 'InitializeParams' }, { name: 'HostEnvironment' }, { name: 'InitializeResult' },
  { name: 'ClientCapabilities' }, { name: 'DeferredTurnsCapability' }, { name: 'AutomationCapabilities' },
  { name: 'AutomationCreateCapability' },
  { name: 'AutomationValidateCapability' },
  { name: 'AutomationScheduleCapabilities' },
  { name: 'AutomationRunCancellationCapability' },
  { name: 'AutomationCustomizationsCapability' },
  { name: 'AutomationTargetsCapabilities' },
  { name: 'AutomationPreviousSessionTargetCapability' },
  { name: 'AutomationChatTargetCapability' },
  { name: 'AutomationOneTimeCapability' },
  { name: 'MultipleChatProvidersCapability' },
  { name: 'Implementation' },
  { name: 'ReconnectParams' },
  { name: 'ChannelDeliveryResumeParams' }, { name: 'ChannelDeliveryResumeOptions' },
  { name: 'ChannelDeliveryResumeResult' }, { name: 'SubscriptionFlowControlOptions' },
  { name: 'ReconnectReplayResult', omitDiscriminants: true },
  { name: 'ReconnectSnapshotResult', omitDiscriminants: true },
  { name: 'SubscribeParams' }, { name: 'SubscribeView' }, { name: 'SubscriptionDeliveryOptions' }, { name: 'SubscribeResult' },
  { name: 'CreateSessionParams' },
  { name: 'DisposeSessionParams' },
  { name: 'ForkChatSource' }, { name: 'SideChatSource' }, { name: 'CreateChatParams' }, { name: 'DisposeChatParams' },
  { name: 'ChatMoveToSessionDestination' }, { name: 'ChatMoveToNewSessionDestination' }, { name: 'MoveChatParams' }, { name: 'MoveChatResult' },
  { name: 'FetchDeferredTurnsParams' }, { name: 'FetchDeferredTurnsResult' },
  { name: 'ListSessionsParams' }, { name: 'ListSessionsResult' },
  { name: 'ResourceReadParams' }, { name: 'ResourceReadResult' },
  { name: 'ResourceWriteParams' }, { name: 'ResourceWriteResult' },
  { name: 'ResourceListParams' }, { name: 'ResourceListResult' },
  { name: 'DirectoryEntry' },
  { name: 'ResourceCopyParams' }, { name: 'ResourceCopyResult' },
  { name: 'ResourceDeleteParams' }, { name: 'ResourceDeleteResult' },
  { name: 'ResourceMoveParams' }, { name: 'ResourceMoveResult' },
  { name: 'ResourceResolveParams' }, { name: 'ResourceResolveResult' },
  { name: 'ResourceMkdirParams' }, { name: 'ResourceMkdirResult' },
  { name: 'ResourceRequestParams' }, { name: 'ResourceRequestResult' },
  { name: 'CreateResourceWatchParams' }, { name: 'CreateResourceWatchResult' },
  { name: 'CreateSearchParams' }, { name: 'CreateSearchResult' },
  { name: 'ModelRequester' }, { name: 'CreateModelResponseParams' }, { name: 'CreateModelResponseResult' },
  { name: 'FetchTurnsParams' }, { name: 'FetchTurnsResult' },
  { name: 'UnsubscribeParams' }, { name: 'DispatchActionParams' },
  { name: 'McpServerAuthenticateTarget' },
  { name: 'ModelSourceAuthenticateTarget' },
  { name: 'AuthenticateParams' }, { name: 'AuthenticateResult' },
  { name: 'CreateTerminalParams' }, { name: 'DisposeTerminalParams' },
  { name: 'ResolveSessionConfigParams' }, { name: 'ResolveSessionConfigResult' },
  { name: 'SessionConfigCompletionsParams' }, { name: 'SessionConfigCompletionsResult' },
  { name: 'SessionConfigValueItem' },
  { name: 'CompletionsParams' }, { name: 'CompletionItem' }, { name: 'CompletionsResult' },
  { name: 'InvokeChangesetOperationParams' }, { name: 'InvokeChangesetOperationResult' },
  { name: 'ChangesetOperationFollowUp' },
  { name: 'ListAutomationTriggerDefinitionsParams' }, { name: 'ListAutomationTriggerDefinitionsResult' },
  { name: 'RunAutomationParams' }, { name: 'RunAutomationResult' },
  { name: 'FetchAutomationRunsParams' }, { name: 'FetchAutomationRunsResult' },
  { name: 'AutomationProblem' },
  { name: 'ValidateAutomationParams' }, { name: 'ValidateAutomationResult' },
];

const AUTHENTICATE_TARGET_UNION: UnionConfig = {
  name: 'AuthenticateTarget',
  discriminantField: 'kind',
  doc: 'AuthenticateTarget identifies the consumer of an authentication token.',
  variants: [
    { variantName: 'McpServer', innerType: 'McpServerAuthenticateTarget', wireValue: 'mcpServer' },
    { variantName: 'ModelSource', innerType: 'ModelSourceAuthenticateTarget', wireValue: 'modelSource' },
  ],
  injectDiscriminantOnMarshal: true,
};

const RECONNECT_RESULT_UNION: UnionConfig = {
  name: 'ReconnectResult',
  discriminantField: 'type',
  injectDiscriminantOnMarshal: true,
  doc: 'ReconnectResult is the result of the `reconnect` command.',
  variants: [
    { variantName: 'Replay', innerType: 'ReconnectReplayResult', wireValue: 'replay' },
    { variantName: 'Snapshot', innerType: 'ReconnectSnapshotResult', wireValue: 'snapshot' },
  ],
};

const CHAT_SOURCE_UNION: UnionConfig = {
  name: 'ChatSource',
  discriminantField: 'kind',
  doc: 'ChatSource identifies how a new chat uses a source chat.',
  variants: [
    { variantName: 'Fork', innerType: 'ForkChatSource', wireValue: 'fork' },
    { variantName: 'SideChat', innerType: 'SideChatSource', wireValue: 'sideChat' },
  ],
};

const CHAT_MOVE_DESTINATION_UNION: UnionConfig = {
  name: 'ChatMoveDestination',
  discriminantField: 'kind',
  doc: 'Destination of an atomic chat move.',
  variants: [
    { variantName: 'Session', innerType: 'ChatMoveToSessionDestination', wireValue: 'session' },
    { variantName: 'NewSession', innerType: 'ChatMoveToNewSessionDestination', wireValue: 'newSession' },
  ],
};

function generateCustomizationEnablementGo(project: Project): string {
  const preserve = aliasPreservesUnknownMembers(project, 'CustomizationEnablement');
  const variant = (name: string, workspace = false): string => generateGoStruct(name, [
    { goName: 'Kind', wireName: 'kind', goType: 'string', optional: false, doc: '', isLiteralDiscriminant: false },
    ...(workspace ? [{ goName: 'URI', wireName: 'uri', goType: 'URI', optional: false, doc: '', isLiteralDiscriminant: false }] : []),
    { goName: 'Enabled', wireName: 'enabled', goType: 'bool', optional: false, doc: '', isLiteralDiscriminant: false },
  ], { preserveUnknownMembers: preserve });
  return `// CustomizationEnablement is a single explicit customization enablement decision.
type CustomizationEnablement struct {
\tValue isCustomizationEnablement
}

type isCustomizationEnablement interface{ isCustomizationEnablement() }

${variant('CustomizationEnablementGlobal')}

func (*CustomizationEnablementGlobal) isCustomizationEnablement() {}

${variant('CustomizationEnablementWorkspace', true)}

func (*CustomizationEnablementWorkspace) isCustomizationEnablement() {}

${variant('CustomizationEnablementSession')}

func (*CustomizationEnablementSession) isCustomizationEnablement() {}

func (e *CustomizationEnablement) UnmarshalJSON(data []byte) error {
\tdisc, _, err := readDiscriminator(data, "kind")
\tif err != nil {
\t\treturn err
\t}
\tswitch disc {
\tcase "global":
\t\tvar value CustomizationEnablementGlobal
\t\tif err := json.Unmarshal(data, &value); err != nil {
\t\t\treturn err
\t\t}
\t\te.Value = &value
\tcase "workspace":
\t\tvar value CustomizationEnablementWorkspace
\t\tif err := json.Unmarshal(data, &value); err != nil {
\t\t\treturn err
\t\t}
\t\te.Value = &value
\tcase "session":
\t\tvar value CustomizationEnablementSession
\t\tif err := json.Unmarshal(data, &value); err != nil {
\t\t\treturn err
\t\t}
\t\te.Value = &value
\tdefault:
\t\treturn &json.UnmarshalTypeError{Value: "CustomizationEnablement"}
\t}
\treturn nil
}

func (e CustomizationEnablement) MarshalJSON() ([]byte, error) {
\tif e.Value == nil {
\t\treturn []byte("null"), nil
\t}
\treturn json.Marshal(e.Value)
}`;
}

function generateChangesetOperationTargetGo(): string {
  return `// ChangesetOperationTarget identifies the file or range a
// ChangesetOperation should act on.
type ChangesetOperationTarget struct {
\tValue isChangesetOperationTarget
}

// isChangesetOperationTarget is the marker interface for the two variants.
type isChangesetOperationTarget interface{ isChangesetOperationTarget() }

// ChangesetOperationResourceTarget targets an entire resource.
type ChangesetOperationResourceTarget struct {
\tKind     string  \`json:"kind"\`
\tResource URI     \`json:"resource"\`
\tSide     *string \`json:"side,omitempty"\`
\tNonce    *string \`json:"nonce,omitempty"\`
}

func (*ChangesetOperationResourceTarget) isChangesetOperationTarget() {}

// ChangesetOperationRangeTarget targets a range within a resource.
type ChangesetOperationRangeTarget struct {
\tKind     string  \`json:"kind"\`
\tResource URI     \`json:"resource"\`
\tSide     *string \`json:"side,omitempty"\`
\tRange    TextRange \`json:"range"\`
\tNonce    *string \`json:"nonce,omitempty"\`
}

func (*ChangesetOperationRangeTarget) isChangesetOperationTarget() {}

// UnmarshalJSON dispatches on the \`kind\` discriminator.
func (t *ChangesetOperationTarget) UnmarshalJSON(data []byte) error {
\tdisc, _, err := readDiscriminator(data, "kind")
\tif err != nil {
\t\treturn err
\t}
\tswitch disc {
\tcase "resource":
\t\tvar v ChangesetOperationResourceTarget
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\tt.Value = &v
\tcase "range":
\t\tvar v ChangesetOperationRangeTarget
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\tt.Value = &v
\tdefault:
\t\treturn &json.UnmarshalTypeError{Value: "ChangesetOperationTarget"}
\t}
\treturn nil
}

// MarshalJSON encodes the active variant.
func (t ChangesetOperationTarget) MarshalJSON() ([]byte, error) {
\tif t.Value == nil {
\t\treturn []byte("null"), nil
\t}
\treturn json.Marshal(t.Value)
}`;
}

function generateCommandsFile(project: Project): string {
  const lines: string[] = [HEADER_WITH_IMPORTS];

  lines.push('// ─── Enums ────────────────────────────────────────────────────────────\n');
  for (const enumName of COMMAND_ENUMS) {
    const decl = findEnum(project, enumName);
    if (decl) {
      lines.push(generateEnum(decl));
      lines.push('');
    }
  }

  lines.push('// ─── Command Payloads ─────────────────────────────────────────────────\n');
  const generated = new Set<string>();
  for (const entry of COMMAND_STRUCTS) {
    if (generated.has(entry.name)) continue;
    generated.add(entry.name);
    try {
      lines.push(
        generateStructFromInterface(project, entry.name, entry.goName, {
          omitDiscriminants: entry.omitDiscriminants,
        }),
      );
      lines.push('');
    } catch (e) {
      lines.push(`// TODO: could not generate ${entry.name}: ${e}`);
      lines.push('');
    }
  }

  lines.push(generateFixedDiscriminantMethods('ForkChatSource', 'kind', 'fork', 'ChatSourceKind'));
  lines.push('');
  lines.push(generateFixedDiscriminantMethods('SideChatSource', 'kind', 'sideChat', 'ChatSourceKind'));
  lines.push('');
  lines.push(generateFixedDiscriminantMethods('ChatMoveToSessionDestination', 'kind', 'session', 'ChatMoveDestinationKind'));
  lines.push('');
  lines.push(generateFixedDiscriminantMethods('ChatMoveToNewSessionDestination', 'kind', 'newSession', 'ChatMoveDestinationKind'));
  lines.push('');
  lines.push('// ─── ChatSource Union ─────────────────────────────────────────────────\n');
  lines.push(generateDiscriminatedUnion(project, CHAT_SOURCE_UNION));
  lines.push('');
  lines.push('// ─── ChatMoveDestination Union ────────────────────────────────────────\n');
  lines.push(generateDiscriminatedUnion(project, CHAT_MOVE_DESTINATION_UNION));
  lines.push('');
  lines.push('// ─── AuthenticateTarget Union ─────────────────────────────────────────\n');
  lines.push(generateDiscriminatedUnion(project, AUTHENTICATE_TARGET_UNION));
  lines.push('');

  lines.push('// ─── ReconnectResult Union ────────────────────────────────────────────\n');
  lines.push(generateDiscriminatedUnion(project, RECONNECT_RESULT_UNION));
  lines.push('');

  lines.push('// ─── Changeset Operation Unions ───────────────────────────────────────\n');
  lines.push(generateChangesetOperationTargetGo());
  lines.push('');

  return lines.join('\n');
}

// ─── Notifications File Generator ────────────────────────────────────────────

const NOTIFICATION_ENUMS = ['AuthRequiredReason'];

const NOTIFICATION_STRUCTS = [
  'TcpDataParams', 'TcpEofParams', 'TcpResetParams',
  'ChannelFrameParams', 'ChannelCreditParams',
  'ChannelSnapshotParams',
  'SessionAddedParams',
  'SessionRemovedParams',
  'SessionSummaryChangedParams',
  'ProgressParams',
  'AuthRequiredParams',
  'OtlpExportLogsParams',
  'OtlpExportTracesParams',
  'OtlpExportMetricsParams',
];

function generateNotificationsFile(project: Project): string {
  const lines: string[] = [HEADER_WITH_IMPORTS];

  lines.push('// ─── Enums ────────────────────────────────────────────────────────────\n');
  for (const enumName of NOTIFICATION_ENUMS) {
    const decl = findEnum(project, enumName);
    if (decl) {
      lines.push(generateEnum(decl));
      lines.push('');
    }
  }

  const priorPartials = new Set(requiredPartialStructs);

  lines.push('// ─── Notification Payloads ────────────────────────────────────────────\n');
  for (const tsName of NOTIFICATION_STRUCTS) {
    try {
      lines.push(
        generateStructFromInterface(project, tsName, undefined, {
          omitDiscriminants: true,
        }),
      );
      lines.push('');
    } catch (e) {
      lines.push(`// TODO: could not generate ${tsName}: ${e}`);
      lines.push('');
    }
  }

  const newPartials = [...requiredPartialStructs].filter((n) => !priorPartials.has(n));
  if (newPartials.length > 0) {
    lines.push('// ─── Partial Summaries ────────────────────────────────────────────────\n');
    for (const tsName of newPartials) {
      try {
        lines.push(generatePartialStruct(project, tsName));
        lines.push('');
      } catch (e) {
        lines.push(`// TODO: could not generate Partial<${tsName}>: ${e}`);
        lines.push('');
      }
    }
  }

  lines.push(generateWindowExemptGo(project));

  return lines.join('\n');
}

function generateWindowExemptGo(project: Project): string {
  const methods = readWindowExemptMethods(project).map((m) => `\t${JSON.stringify(m)},`).join('\n');
  return `// ─── Windowed Delivery ────────────────────────────────────────────────

// WindowExemptMethods lists the notification methods that do not count against
// the window on a windowed subscription. Every other notification for a
// subscription counts.
var WindowExemptMethods = []string{
${methods}
}

// CountsAgainstWindow reports whether a notification with this method counts
// against the window on a windowed subscription. Methods that are not
// recognized count.
func CountsAgainstWindow(method string) bool {
\tfor _, exempt := range WindowExemptMethods {
\t\tif method == exempt {
\t\t\treturn false
\t\t}
\t}
\treturn true
}
`;
}

// ─── Errors File Generator ───────────────────────────────────────────────────

function generateErrorsFile(): string {
  return `${GENERATED_BANNER}
// ─── Standard JSON-RPC Error Codes ─────────────────────────────────────────

// Standard JSON-RPC 2.0 error codes.
const (
\t// ErrorCodeParseError indicates the request body was invalid JSON.
\tErrorCodeParseError int32 = -32700
\t// ErrorCodeInvalidRequest indicates the payload was not a valid
\t// JSON-RPC request.
\tErrorCodeInvalidRequest int32 = -32600
\t// ErrorCodeMethodNotFound indicates the requested method does not
\t// exist on the server.
\tErrorCodeMethodNotFound int32 = -32601
\t// ErrorCodeInvalidParams indicates the method parameters did not
\t// match the declared schema.
\tErrorCodeInvalidParams int32 = -32602
\t// ErrorCodeInternalError indicates an unspecified server failure.
\tErrorCodeInternalError int32 = -32603
)

// AHP application-specific error codes (above the JSON-RPC reserved
// range).
const (
\tErrorCodeSessionNotFound             int32 = -32001
\tErrorCodeProviderNotFound            int32 = -32002
\tErrorCodeSessionAlreadyExists        int32 = -32003
\tErrorCodeTurnInProgress              int32 = -32004
\tErrorCodeUnsupportedProtocolVersion  int32 = -32005
\t// -32006 is intentionally reserved and unassigned.
\tErrorCodeAuthRequired                int32 = -32007
\tErrorCodeNotFound                    int32 = -32008
\tErrorCodePermissionDenied            int32 = -32009
\tErrorCodeAlreadyExists               int32 = -32010
\t// ErrorCodeTcpConnectionOpenFailed indicates that the host could not open a TCP connection.
\tErrorCodeTcpConnectionOpenFailed     int32 = -32012
\t// ErrorCodeModelSourceUnavailable indicates that a request or turn needs a registered model source that can't serve it.
\tErrorCodeModelSourceUnavailable       int32 = -32013
)

// AhpErrorCode is the type alias used by AHP application error codes.
type AhpErrorCode = int32

// JsonRpcErrorCode is the type alias used by standard JSON-RPC codes.
type JsonRpcErrorCode = int32

// ─── Error Detail Payloads ────────────────────────────────────────────────

// AuthRequiredErrorData is the detail payload of an AuthRequired
// (-32007) error.
type AuthRequiredErrorData struct {
\tResources []ProtectedResourceMetadata \`json:"resources"\`
}

// PermissionDeniedErrorData is the detail payload of a
// PermissionDenied (-32009) error.
type PermissionDeniedErrorData struct {
\tRequest *ResourceRequestParams \`json:"request,omitempty"\`
}

// UnsupportedProtocolVersionErrorData is the detail payload of an
// UnsupportedProtocolVersion (-32005) error.
type UnsupportedProtocolVersionErrorData struct {
\tSupportedVersions []string \`json:"supportedVersions"\`
}
`;
}

// ─── Messages File Generator ─────────────────────────────────────────────────

function generateMessagesFile(): string {
  return `${GENERATED_BANNER}
import (
\t"encoding/json"
\t"fmt"
)

// ─── JSON-RPC Envelope ────────────────────────────────────────────────────

// JsonRpcVersion is the sole allowed value of the \`jsonrpc\` field
// (\`"2.0"\`).
type JsonRpcVersion string

// JsonRpcV2 is the canonical \`"2.0"\` JSON-RPC version literal.
const JsonRpcV2 JsonRpcVersion = "2.0"

// JsonRpcRequest is a JSON-RPC 2.0 request (method + id).
type JsonRpcRequest struct {
\tJsonRpc JsonRpcVersion  \`json:"jsonrpc"\`
\tID      uint64          \`json:"id"\`
\tMethod  string          \`json:"method"\`
\tParams  json.RawMessage \`json:"params,omitempty"\`
}

// JsonRpcSuccessResponse is a JSON-RPC 2.0 success response.
type JsonRpcSuccessResponse struct {
\tJsonRpc JsonRpcVersion  \`json:"jsonrpc"\`
\tID      uint64          \`json:"id"\`
\tResult  json.RawMessage \`json:"result"\`
}

// JsonRpcErrorResponse is a JSON-RPC 2.0 error response.
type JsonRpcErrorResponse struct {
\tJsonRpc JsonRpcVersion \`json:"jsonrpc"\`
\tID      uint64         \`json:"id"\`
\tError   JsonRpcError   \`json:"error"\`
}

// JsonRpcError is the standard JSON-RPC 2.0 error object.
type JsonRpcError struct {
\tCode    int32           \`json:"code"\`
\tMessage string          \`json:"message"\`
\tData    json.RawMessage \`json:"data,omitempty"\`
}

// Error implements the standard error interface.
func (e *JsonRpcError) Error() string {
\treturn fmt.Sprintf("jsonrpc error %d: %s", e.Code, e.Message)
}

// JsonRpcNotification is a JSON-RPC 2.0 notification (method, no id).
type JsonRpcNotification struct {
\tJsonRpc JsonRpcVersion  \`json:"jsonrpc"\`
\tMethod  string          \`json:"method"\`
\tParams  json.RawMessage \`json:"params,omitempty"\`
}

// JsonRpcMessage is a discriminated union over the four JSON-RPC
// message shapes. Use [DecodeJsonRpcMessage] to parse an inbound frame
// into the correct variant.
type JsonRpcMessage struct {
\tRequest         *JsonRpcRequest
\tSuccessResponse *JsonRpcSuccessResponse
\tErrorResponse   *JsonRpcErrorResponse
\tNotification    *JsonRpcNotification
}

// MarshalJSON encodes whichever variant is populated.
func (m JsonRpcMessage) MarshalJSON() ([]byte, error) {
\tswitch {
\tcase m.Request != nil:
\t\treturn json.Marshal(m.Request)
\tcase m.SuccessResponse != nil:
\t\treturn json.Marshal(m.SuccessResponse)
\tcase m.ErrorResponse != nil:
\t\treturn json.Marshal(m.ErrorResponse)
\tcase m.Notification != nil:
\t\treturn json.Marshal(m.Notification)
\tdefault:
\t\treturn []byte("null"), nil
\t}
}

// UnmarshalJSON inspects the raw object's shape to pick a variant.
//
// JSON-RPC 2.0's shape rules:
//   - request:        has \`id\` and \`method\`
//   - notification:   has \`method\` but no \`id\`
//   - success-resp:   has \`id\` and \`result\` (no \`error\`)
//   - error-resp:     has \`id\` and \`error\` (no \`result\`)
func (m *JsonRpcMessage) UnmarshalJSON(data []byte) error {
\t*m = JsonRpcMessage{}
\tvar probe map[string]json.RawMessage
\tif err := json.Unmarshal(data, &probe); err != nil {
\t\treturn err
\t}
\t_, hasMethod := probe["method"]
\t_, hasID := probe["id"]
\t_, hasResult := probe["result"]
\t_, hasError := probe["error"]
\tswitch {
\tcase hasMethod && hasID:
\t\tvar v JsonRpcRequest
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\tm.Request = &v
\tcase hasMethod:
\t\tvar v JsonRpcNotification
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\tm.Notification = &v
\tcase hasError:
\t\tvar v JsonRpcErrorResponse
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\tm.ErrorResponse = &v
\tcase hasResult:
\t\tvar v JsonRpcSuccessResponse
\t\tif err := json.Unmarshal(data, &v); err != nil {
\t\t\treturn err
\t\t}
\t\tm.SuccessResponse = &v
\tdefault:
\t\treturn fmt.Errorf("ahptypes: JSON-RPC message has no method/result/error")
\t}
\treturn nil
}

// ActionNotificationParams is the params shape of the server → client
// \`action\` JSON-RPC method.
type ActionNotificationParams = ActionEnvelope
`;
}

// ─── Version File Generator ──────────────────────────────────────────────────

function generateVersionFile(project: Project): string {
  const { current, supported } = readProtocolVersions(project);
  const supportedLiteral = supported.map((v) => `\t${JSON.stringify(v)},`).join('\n');
  return `${GENERATED_BANNER}
import (
    "fmt"
    "strconv"
    "strings"
)

// ProtocolVersion is the current protocol version (SemVer
// MAJOR.MINOR.PATCH) that this generated source speaks.
const ProtocolVersion = ${JSON.stringify(current)}

// supportedProtocolVersions backs [SupportedProtocolVersions] — held
// in an unexported slice so callers cannot accidentally mutate the
// shared backing array.
var supportedProtocolVersions = []string{
${supportedLiteral}
}

// SupportedProtocolVersions returns every protocol version this client
// is willing to negotiate, ordered most-preferred-first, independently
// of the development [ProtocolVersion]. The returned slice is a fresh
// copy on every call so callers may mutate it freely.
func SupportedProtocolVersions() []string {
\tout := make([]string, len(supportedProtocolVersions))
\tcopy(out, supportedProtocolVersions)
\treturn out
}

// NegotiateProtocolVersion selects the highest offered version in a supported
// caret range. An empty result means the host must send UnsupportedProtocolVersion
// and close. Malformed versions return an error.
func NegotiateProtocolVersion(offered []string) (string, error) {
    parse := func(version string) ([3]uint64, error) {
        var result [3]uint64
        parts := strings.Split(version, ".")
        if len(parts) != 3 { return result, fmt.Errorf("invalid protocol version: %s", version) }
        for i, part := range parts {
            if part == "" || (len(part) > 1 && part[0] == '0') {
                return result, fmt.Errorf("invalid protocol version: %s", version)
            }
            for _, digit := range part {
                if digit < '0' || digit > '9' { return result, fmt.Errorf("invalid protocol version: %s", version) }
            }
            value, err := strconv.ParseUint(part, 10, 64)
            if err != nil { return result, fmt.Errorf("invalid protocol version: %s", version) }
            result[i] = value
        }
        return result, nil
    }
    compare := func(a, b [3]uint64) int {
        for i := range a {
            if a[i] < b[i] { return -1 }
            if a[i] > b[i] { return 1 }
        }
        return 0
    }
    var baselines [][3]uint64
    for _, baseline := range supportedProtocolVersions {
        parts, err := parse(baseline)
        if err != nil { return "", err }
        baselines = append(baselines, parts)
    }
    var selected string
    var previous [3]uint64
    for _, version := range offered {
        parts, err := parse(version)
        if err != nil { return "", err }
        for _, base := range baselines {
            if parts[0] == base[0] && (parts[0] > 0 || parts[1] == base[1]) &&
                (parts[0] > 0 || parts[1] > 0 || parts[2] == base[2]) &&
                compare(parts, base) >= 0 && (selected == "" || compare(parts, previous) > 0) {
                selected, previous = version, parts
            }
        }
    }
    return selected, nil
}
`;
}

// ─── Exhaustiveness ─────────────────────────────────────────────────────────

function checkExhaustiveness(project: Project): void {
  const protocolModules = ['state.ts', 'actions.ts', 'commands.ts', 'notifications.ts', 'errors.ts'];
  const imported = new Set<string>();
  for (const baseName of protocolModules) {
    for (const sf of findProtocolSourceFiles(project, baseName)) {
      for (const decl of sf.getInterfaces()) {
        if (decl.isExported()) imported.add(decl.getName());
      }
      for (const decl of sf.getTypeAliases()) {
        if (decl.isExported()) imported.add(decl.getName());
      }
    }
  }

  const coveredByLists = new Set<string>([
    ...STATE_STRUCTS.map((s) => s.name),
    ...STATE_ENUMS,
    ...COMMAND_STRUCTS.map((s) => s.name),
    ...COMMAND_ENUMS,
    ...NOTIFICATION_STRUCTS,
    ...NOTIFICATION_ENUMS,
    ...ACTION_VARIANTS.filter((v) => !v.tsInterface.startsWith('_')).map((v) => v.tsInterface),
  ]);

  const knownSpecial = new Set<string>([
    'AuthenticateTarget',
    'URI',
    'JsonPrimitive',
    'BaseParams',
    'PaginatedParams',
    'PaginatedResult',
    'StringOrMarkdown',
    'ToolInput',
    'ToolCallState',
    'StateAction',
    'ActionEnvelope',
    'ActionOrigin',
    'ResponsePart',
    'TurnBase',
    'Turn',
    'ToolResultContent',
    'SessionToolCallApprovedAction',
    'SessionToolCallDeniedAction',
    'SessionToolCallConfirmedAction',
    'ChatToolCallApprovedAction',
    'ChatToolCallDeniedAction',
    'ChatToolCallConfirmedAction',
    'ChatAction',
    'PingParams',
    'TerminalClaim',
    'TerminalContentPart',
    'ChatOrigin',
    'ChatSource',
    'ChatMoveDestination',
    'ChatInputQuestion',
    'ChatInputAnswerValue',
    'ChatInputAnswer',
    'MessageAttachment',
    'MessageAttachmentBase',
    'SessionMetadata',
    'Customization',
    'ChildCustomization',
    'ChildCustomizationType',
    'CustomizationLoadState',
    'McpServerState',
    'ModelSourceState',
    'ToolCallContributor',
    'ToolCallRiskAssessment',
    'TerminalLifecycleState',
    'SessionInputRequest',
    'BackgroundWork',
    'SearchTarget',
    'SearchResult',
    'SearchLifecycleState',
    'ModelMessage',
    'ModelAssistantPart',
    'ModelUserPart',
    'ModelToolResultContent',
    'ModelResponseLifecycleState',
    'FileSearchTargetBase',
    'SearchResultBase',
    'ToolCallConfirmationState',
    'ReconnectResult',
    'SessionOrigin',
    'AutomationTrigger',
    'AutomationDisableCondition',
    'AutomationTarget',
    'AutomationRunOrigin',
    'AutomationRunLifecycle',
    'AuthRequiredErrorData',
    'PermissionDeniedErrorData',
    'UnsupportedProtocolVersionErrorData',
    'AhpError',
    'AhpErrorDetailsMap',
    'AhpErrorCode',
    'AhpErrorCodeWithData',
    'JsonRpcErrorCode',
    'ChangesetOperationTarget',
    'CustomizationEnablement',
  ]);

  const missing = [...imported].filter((n) => !coveredByLists.has(n) && !knownSpecial.has(n));
  if (missing.length > 0) {
    console.warn(
      `generate-go.ts exhaustiveness: the following types are exported from ` +
        `the protocol source modules but not covered by the Go generator:\n` +
        missing.map((n) => `  - ${n}`).join('\n'),
    );
  }
}

function gofmtCandidates(): string[] {
  const candidates = ['gofmt'];
  const goRoot = process.env.GOROOT;
  if (goRoot) {
    candidates.push(path.join(goRoot, 'bin', process.platform === 'win32' ? 'gofmt.exe' : 'gofmt'));
  }
  if (process.platform === 'win32') {
    const programFiles = [process.env.ProgramFiles, process.env['ProgramFiles(x86)']].filter((value): value is string => !!value);
    for (const root of programFiles) {
      candidates.push(path.join(root, 'Go', 'bin', 'gofmt.exe'));
    }
  }
  const orderedCandidates: string[] = [];
  for (const candidate of candidates) {
    if (!orderedCandidates.includes(candidate)) {
      orderedCandidates.push(candidate);
    }
  }
  return orderedCandidates;
}

function resolveGoFmt(allowMissingFormatter: boolean): string | undefined {
  for (const candidate of gofmtCandidates()) {
    try {
      execFileSync(candidate, [], { input: '', stdio: ['pipe', 'ignore', 'ignore'] });
      return candidate;
    } catch {
      // Try the next candidate.
    }
  }

  if (allowMissingFormatter) {
    console.warn(
      `gofmt was not found, so the generated Go module may not be formatted.\n` +
      `Generated Go files must be formatted before they can be merged.\n` +
      `Install Go or add gofmt to PATH to restore formatting,\n` +
      `or run the "Format Generated Sources" GitHub Actions workflow\n` +
      `(Actions tab → "Format Generated Sources" → "Run workflow" on your\n` +
      `branch) to format and commit the generated sources for you.\n`
    );
    return undefined;
  }

  throw new Error(
    `gofmt was not found, so the Go generator cannot produce stable output.\n` +
    `Generated Go files must be formatted before they can be merged.\n` +
    `Install Go or add gofmt to PATH, then rerun npm run generate:go.\n` +
    `To generate anyway without formatting, rerun with --allow-missing-formatter,\n` +
    `then run the "Format Generated Sources" GitHub Actions workflow (Actions tab\n` +
    `→ "Format Generated Sources" → "Run workflow" on your branch) to format and\n` +
    `commit the generated sources for you.`
  );
}

// ─── Main Entry Point ────────────────────────────────────────────────────────

export function generateGoModule(project: Project, outputDir: string, options: GenerateGoModuleOptions = {}): void {
  const gofmt = resolveGoFmt(options.allowMissingFormatter ?? false);

  checkExhaustiveness(project);

  const srcDir = path.join(outputDir, 'ahptypes');
  fs.mkdirSync(srcDir, { recursive: true });

  fs.writeFileSync(path.join(srcDir, 'state.generated.go'), generateStateFile(project));
  fs.writeFileSync(path.join(srcDir, 'actions.generated.go'), generateActionsFile(project));
  fs.writeFileSync(path.join(srcDir, 'commands.generated.go'), generateCommandsFile(project));
  fs.writeFileSync(path.join(srcDir, 'notifications.generated.go'), generateNotificationsFile(project));
  fs.writeFileSync(path.join(srcDir, 'errors.generated.go'), generateErrorsFile());
  fs.writeFileSync(path.join(srcDir, 'messages.generated.go'), generateMessagesFile());
  fs.writeFileSync(path.join(srcDir, 'version.generated.go'), generateVersionFile(project));

  if (gofmt) {
    try {
      execFileSync(gofmt, ['-w', 'ahptypes'], { cwd: outputDir, stdio: 'inherit' });
    } catch (e) {
      throw new Error(`gofmt -w failed for the generated Go module: ${String(e)}`);
    }
  }
}
