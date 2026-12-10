/**
 * Rust Crate Generator — Generates Rust type definitions for the `ahp-types`
 * crate from the TypeScript source of truth parsed via ts-morph.
 *
 * Output: clients/rust/crates/ahp-types/src/{state,actions,commands,
 * notifications,errors,messages,version}.rs
 *
 * Mirrors the structure of `generate-swift.ts`. The generated files are
 * always overwritten; the hand-written files (`lib.rs`, `common.rs`) are
 * left alone.
 */

import {
  Project,
  InterfaceDeclaration,
  EnumDeclaration,
  PropertySignature,
  SourceFile,
} from 'ts-morph';
import { execFileSync } from 'child_process';
import fs from 'fs';
import path from 'path';
import { findProtocolSourceFiles } from './find-protocol-sources.js';
import { getDocumentation } from './read-stability.js';
import { readProtocolVersions } from './read-protocol-versions.js';
import { readWindowExemptMethods } from './read-window-exempt.js';
import { SNAPSHOT_CHANNELS } from './snapshot-channels.js';
import { aliasPreservesUnknownMembers, preservesUnknownMembers } from './read-preserve-unknown-members.js';
import {
  discriminatedUnionAllowsUnknown,
  getEnumCompatibility,
  isBitsetEnum,
} from './enum-compatibility.js';

const GENERATED_BANNER = '// Generated from types/*.ts — do not edit.\n//\n// Regenerate with: npm run generate:rust\n\n#![allow(missing_docs)]\n';

const GENERATED_HEADER = `${GENERATED_BANNER}
#[allow(unused_imports)]
use serde::{Deserialize, Serialize};
#[allow(unused_imports)]
use serde_repr::{Deserialize_repr, Serialize_repr};
#[allow(unused_imports)]
use crate::common::{AnyValue, JsonObject, StringOrMarkdown, Uri};
`;

export interface GenerateRustCrateOptions {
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

const RUST_RESERVED = new Set([
  'as', 'break', 'const', 'continue', 'crate', 'else', 'enum', 'extern',
  'false', 'fn', 'for', 'if', 'impl', 'in', 'let', 'loop', 'match', 'mod',
  'move', 'mut', 'pub', 'ref', 'return', 'self', 'Self', 'static', 'struct',
  'super', 'trait', 'true', 'type', 'unsafe', 'use', 'where', 'while',
  'async', 'await', 'dyn', 'abstract', 'become', 'box', 'do', 'final',
  'macro', 'override', 'priv', 'typeof', 'unsized', 'virtual', 'yield', 'try',
]);

/** Escape a Rust identifier with `r#` if it collides with a keyword. */
function rustIdent(name: string): string {
  return RUST_RESERVED.has(name) ? `r#${name}` : name;
}

/** camelCase/PascalCase → snake_case */
function toSnakeCase(name: string): string {
  return name
    .replace(/_/g, '_')
    .replace(/([a-z0-9])([A-Z])/g, '$1_$2')
    .replace(/([A-Z])([A-Z][a-z])/g, '$1_$2')
    .toLowerCase();
}

/**
 * Property name policy: TypeScript wire name → Rust field name.
 *
 * - `_meta` → `meta` (drop the leading underscore, preserve wire name via rename)
 * - otherwise camelCase → snake_case
 */
function rustFieldName(tsName: string): { rustName: string; wireName: string; renamed: boolean } {
  let wireName = tsName;
  let cleanName = tsName;
  if (cleanName.startsWith('_')) {
    cleanName = cleanName.substring(1);
  }
  const snake = toSnakeCase(cleanName);
  const rustName = rustIdent(snake);
  const effectiveName = rustName.startsWith('r#') ? rustName.slice(2) : rustName;
  // Apply a rename whenever the serde rename_all = "camelCase" would produce
  // a different wire name than `tsName`, or whenever the leading underscore was
  // dropped, or whenever reserved-keyword escape is in play.
  const snakeToCamel = effectiveName.replace(/_([a-z0-9])/g, (_, c) => c.toUpperCase());
  const renamed = snakeToCamel !== wireName;
  return { rustName, wireName, renamed };
}

/** PascalCase enum variant from a string literal (for explicit-rename variants). */
function toEnumVariant(value: string): string {
  // root/sessionAdded → RootSessionAdded
  // session/toolCallStart → SessionToolCallStart
  // pending-confirmation → PendingConfirmation
  // single-select → SingleSelect
  const cleaned = value.replace(/[^a-zA-Z0-9]+/g, ' ').trim();
  return cleaned
    .split(' ')
    .filter(Boolean)
    .map(w => w[0].toUpperCase() + w.slice(1))
    .join('');
}

// ─── Type Mapping ────────────────────────────────────────────────────────────

/** Tracks Partial<T> references encountered so the generator can emit sibling types. */
const requiredPartialStructs = new Set<string>();

function partialRustName(tsInterfaceName: string): string {
  return `Partial${stripIPrefix(tsInterfaceName)}`;
}

/** Map a TypeScript type expression to a Rust type expression. */
function mapType(tsType: string, propName?: string, containerName?: string): string {
  tsType = tsType.replace(/import\([^)]+\)\./g, '').trim();

  while (tsType.startsWith('(') && tsType.endsWith(')')) {
    tsType = tsType.slice(1, -1).trim();
  }

  if (tsType === 'string') return 'String';
  if (tsType === 'number') {
    return 'i64';
  }
  if (tsType === 'boolean') return 'bool';
  if (tsType === 'unknown') return 'AnyValue';
  if (tsType === 'object') return 'AnyValue';
  if (tsType === 'true' || tsType === 'false') return 'bool';

  // A primitive JSON value (`string | number | boolean | null`) has no single
  // Rust counterpart — represent it as an arbitrary JSON value.
  if (tsType === 'JsonPrimitive') return 'AnyValue';

  if (tsType === 'URI') return 'Uri';
  if (tsType === 'AhpErrorCode') return 'i32';
  if (tsType === 'StringOrMarkdown') return 'StringOrMarkdown';
  if (tsType === 'ToolInput') return 'ToolInput';

  // ChildCustomizationType is a TS-only subset alias of CustomizationType.
  if (tsType === 'ChildCustomizationType') return 'CustomizationType';

  // SessionStatus is a bitfield — represent as raw u32 rather than enum.
  if (tsType === 'SessionStatus') return 'u32';

  if (tsType === 'IRootState | ISessionState' || tsType === 'IRootState | ISessionState | ITerminalState'
    || tsType === 'RootState | SessionState' || tsType === 'RootState | SessionState | TerminalState'
    || tsType === 'RootState | SessionState | TerminalState | ChangesetState'
    || tsType === 'RootState | SessionState | TerminalState | ChangesetState | AnnotationsState'
    || tsType === 'RootState | SessionState | TerminalState | ChangesetState | ResourceWatchState | AnnotationsState'
    || tsType === 'RootState | SessionState | TerminalState | ChangesetState | ResourceWatchState | AnnotationsState | ChatState'
    || tsType === 'RootState | SessionState | TerminalState | ChangesetState | ResourceWatchState | AnnotationsState | ChatState | AutomationState | AutomationRunState'
    || tsType === 'RootState | SessionState | TerminalState | ChangesetState | ResourceWatchState | AnnotationsState | ChatState | CanvasState | AutomationState | AutomationRunState'
    || tsType === 'RootState | SessionState | TerminalState | ChangesetState | ResourceWatchState | AnnotationsState | ChatState | CanvasState | AutomationState | AutomationRunState | EmptyState'
    || tsType === 'RootState | SessionState | TerminalState | ChangesetState | ResourceWatchState | AnnotationsState | ChatState | CanvasState | AutomationState | AutomationRunState | SearchState | EmptyState'
    || tsType === 'RootState | SessionState | TerminalState | ChangesetState | ResourceWatchState | AnnotationsState | ChatState | CanvasState | AutomationState | AutomationRunState | SearchState | ModelResponseState | EmptyState'
    || tsType === 'RootState | SessionState | ChatState'
    || tsType === 'RootState | SessionState | ChatState | TerminalState'
    || tsType === 'RootState | SessionState | ChatState | TerminalState | ChangesetState'
    || tsType === 'RootState | SessionState | ChatState | TerminalState | ChangesetState | AnnotationsState') {
    return 'SnapshotState';
  }

  const nullMatch = tsType.match(/^(.+?)\s*\|\s*null$/);
  if (nullMatch) return `Option<${mapType(nullMatch[1], propName, containerName)}>`;

  const undefMatch = tsType.match(/^(.+?)\s*\|\s*undefined$/);
  if (undefMatch) return mapType(undefMatch[1], propName, containerName);

  const arrayMatch = tsType.match(/^(.+)\[\]$/);
  if (arrayMatch) return `Vec<${mapType(arrayMatch[1], propName, containerName)}>`;

  const arrayGenericMatch = tsType.match(/^Array<(.+)>$/);
  if (arrayGenericMatch) return `Vec<${mapType(arrayGenericMatch[1], propName, containerName)}>`;

  const recordMatch = tsType.match(/^Record<string,\s*(.+)>$/);
  if (recordMatch) {
    const inner = recordMatch[1].trim();
    // `Record<string, never>` is the MCP-style marker for "empty object";
    // treat it like `Record<string, unknown>` so the wire `{}` round-trips.
    if (inner === 'unknown' || inner === 'never') return 'JsonObject';
    return `std::collections::HashMap<String, ${mapType(inner, propName, containerName)}>`;
  }

  const partialMatch = tsType.match(/^Partial<(\w+)>$/);
  if (partialMatch) {
    requiredPartialStructs.add(partialMatch[1]);
    return partialRustName(partialMatch[1]);
  }

  const enumUnionMatch = tsType.match(/^(\w+)\.\w+(\s*\|\s*\1\.\w+)*$/);
  if (enumUnionMatch) return stripIPrefix(enumUnionMatch[1]);

  const enumMemberMatch = tsType.match(/^(\w+)\.(\w+)$/);
  if (enumMemberMatch) return stripIPrefix(enumMemberMatch[1]);

  // String literal: treat as String for standalone usage. Discriminant fields
  // are filtered out before we reach this function.
  if (tsType.startsWith("'") && tsType.endsWith("'")) return 'String';
  if (/^'[^']*'(\s*\|\s*'[^']*')+$/.test(tsType)) return 'String';

  if (tsType.startsWith('{')) return 'AnyValue';

  return stripIPrefix(tsType);
}

// ─── Property Extraction ─────────────────────────────────────────────────────

interface RustProp {
  rustName: string;
  wireName: string;
  rustType: string;
  optional: boolean;
  renamed: boolean;
  doc: string;
  isLiteralDiscriminant: boolean;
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

/** Returns true if the property has a `@format float` JSDoc tag. */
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

function extractProps(iface: InterfaceDeclaration, project: Project): RustProp[] {
  const allProps = getAllProperties(iface, project);
  const seen = new Set<string>();
  const result: RustProp[] = [];

  for (const p of allProps) {
    const tsName = p.getName();
    if (seen.has(tsName)) continue;
    seen.add(tsName);

    const tsType = getPropertyType(p);

    // Detect literal discriminant: a TS type matching `EnumName.Value` or `'value'`
    // or a narrow string-literal union. These become the enum tag and are not
    // stored as fields on the inner struct.
    const enumMember = tsType.match(/^(\w+)\.(\w+)$/);
    const stringLiteral = tsType.match(/^'([^']+)'$/);
    let isLiteralDiscriminant = false;
    let literalValue: string | undefined;

    // Only treat as discriminant if it's the `type`, `kind`, `status`, `state`, or `role` field.
    const tsPropLower = tsName.toLowerCase();
    if (['type', 'kind', 'status', 'state', 'role'].includes(tsPropLower)) {
      if (enumMember) {
        // Resolve enum member value to its wire string/number.
        const enumName = enumMember[1];
        const memberName = enumMember[2];
        const enumDecl = findEnum(project, enumName);
        if (enumDecl) {
          const mem = enumDecl.getMembers().find(m => m.getName() === memberName);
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
        // Union of enum members like `E.A | E.B` — still a discriminant.
        isLiteralDiscriminant = true;
      }
    }

    const { rustName, wireName, renamed } = rustFieldName(tsName);
    const hasUnionUndefined = /\|\s*undefined/.test(tsType);
    const hasQuestionToken = p.hasQuestionToken();

    let rustType = mapType(tsType, tsName, iface.getName());
    // `@format float` overrides the default i64 → f64 for number properties.
    if (rustType === 'i64' && hasFormatFloat(p)) {
      rustType = 'f64';
    }
    const optional = hasQuestionToken || hasUnionUndefined || rustType.startsWith('Option<');
    if (optional && !rustType.startsWith('Option<')) {
      rustType = `Option<${rustType}>`;
    }

    result.push({
      rustName,
      wireName,
      rustType,
      optional,
      renamed,
      doc: getPropertyDoc(p),
      isLiteralDiscriminant,
      literalValue,
    });
  }
  return result;
}

function findEnum(project: Project, name: string): EnumDeclaration | undefined {
  for (const sf of project.getSourceFiles()) {
    const e = sf.getEnum(name);
    if (e) return e;
  }
  return undefined;
}

// ─── Rust Bitset Generation ──────────────────────────────────────────────────

/**
 * Emit a numeric-flag TS enum (a *bitset*, e.g. `SessionStatus`) as a `u32`
 * newtype rather than a closed `#[repr(u32)]` enum.
 *
 * A `#[repr(u32)]` enum can only hold a value equal to one of its declared
 * discriminants, so it cannot represent a *combination* of flags
 * (`InProgress | IsArchived == 72`) nor forward-compatibility bits set by a
 * newer host. The wire form of a bitset is a bare integer, and the round-trip
 * corpus (`types/test-cases/round-trips/004,005-session-status-*.json`)
 * requires that arbitrary `u32` values decode, expose their set bits, and
 * re-encode unchanged — including bits this client does not recognize.
 *
 * The emitted newtype:
 *   - is `#[serde(transparent)]`, so it (de)serializes as a bare JSON number;
 *   - carries the TS enum members as associated `const`s (so existing
 *     `SessionStatus::InProgress` references keep resolving — now as a const
 *     of the newtype rather than an enum variant);
 *   - provides `bits()` / `from_bits()` / `contains()` plus the bitwise
 *     operators for ergonomic flag math.
 */
function generateRustBitset(enumDecl: EnumDeclaration): string {
  const name = enumDecl.getName();
  const lines: string[] = [];
  const desc = getDocumentation(enumDecl);

  if (desc) {
    for (const d of desc.split('\n')) lines.push(`/// ${d.trimEnd()}`);
    lines.push('///');
  }
  lines.push(`/// Wire form: a bare \`u32\` bitset. Unknown/forward-compat bits are`);
  lines.push(`/// preserved across a decode→encode round-trip.`);
  lines.push('#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize, Default)]');
  lines.push('#[serde(transparent)]');
  lines.push(`pub struct ${name}(pub u32);`);
  lines.push('');
  // Associated flag constants keep the TS member names (PascalCase), which
  // trips Rust's non_upper_case_globals lint; allow it on the impl block.
  lines.push('#[allow(non_upper_case_globals)]');
  lines.push(`impl ${name} {`);
  for (const mem of enumDecl.getMembers()) {
    const doc = mem.getJsDocs()[0]?.getDescription().trim();
    if (doc) {
      for (const d of doc.split('\n')) lines.push(`    /// ${d.trimEnd()}`);
    }
    lines.push(`    pub const ${mem.getName()}: ${name} = ${name}(${mem.getValue()});`);
  }
  lines.push('');
  lines.push('    /// The raw `u32` bitset value (every set bit, known or not).');
  lines.push('    #[inline]');
  lines.push('    pub const fn bits(self) -> u32 {');
  lines.push('        self.0');
  lines.push('    }');
  lines.push('');
  lines.push('    /// Wrap a raw `u32` bitset value, preserving every bit verbatim.');
  lines.push('    #[inline]');
  lines.push(`    pub const fn from_bits(bits: u32) -> Self {`);
  lines.push(`        ${name}(bits)`);
  lines.push('    }');
  lines.push('');
  lines.push('    /// True when every bit set in `other` is also set in `self`.');
  lines.push('    #[inline]');
  lines.push(`    pub const fn contains(self, other: ${name}) -> bool {`);
  lines.push('        (self.0 & other.0) == other.0');
  lines.push('    }');
  lines.push('}');
  lines.push('');
  lines.push(`impl From<u32> for ${name} {`);
  lines.push('    #[inline]');
  lines.push(`    fn from(value: u32) -> Self {`);
  lines.push(`        ${name}(value)`);
  lines.push('    }');
  lines.push('}');
  lines.push('');
  lines.push(`impl From<${name}> for u32 {`);
  lines.push('    #[inline]');
  lines.push(`    fn from(value: ${name}) -> Self {`);
  lines.push('        value.0');
  lines.push('    }');
  lines.push('}');
  lines.push('');
  lines.push(`impl std::ops::BitOr for ${name} {`);
  lines.push(`    type Output = ${name};`);
  lines.push('    #[inline]');
  lines.push(`    fn bitor(self, rhs: ${name}) -> ${name} {`);
  lines.push(`        ${name}(self.0 | rhs.0)`);
  lines.push('    }');
  lines.push('}');
  lines.push('');
  lines.push(`impl std::ops::BitOrAssign for ${name} {`);
  lines.push('    #[inline]');
  lines.push(`    fn bitor_assign(&mut self, rhs: ${name}) {`);
  lines.push('        self.0 |= rhs.0;');
  lines.push('    }');
  lines.push('}');
  lines.push('');
  lines.push(`impl std::ops::BitAnd for ${name} {`);
  lines.push(`    type Output = ${name};`);
  lines.push('    #[inline]');
  lines.push(`    fn bitand(self, rhs: ${name}) -> ${name} {`);
  lines.push(`        ${name}(self.0 & rhs.0)`);
  lines.push('    }');
  lines.push('}');
  lines.push('');
  lines.push(`impl std::ops::Not for ${name} {`);
  lines.push(`    type Output = ${name};`);
  lines.push('    #[inline]');
  lines.push(`    fn not(self) -> ${name} {`);
  lines.push(`        ${name}(!self.0)`);
  lines.push('    }');
  lines.push('}');
  return lines.join('\n');
}

// ─── Rust Enum Generation ────────────────────────────────────────────────────

function generateRustEnum(enumDecl: EnumDeclaration): string {
  const name = enumDecl.getName();
  const lines: string[] = [];
  const desc = getDocumentation(enumDecl);
  const values = enumDecl.getMembers().map(m => m.getValue());
  const isNumeric = values.every(v => typeof v === 'number');
  const isNonexhaustive = getEnumCompatibility(enumDecl) === 'nonexhaustive';

  if (desc) {
    for (const d of desc.split('\n')) {
      lines.push(`/// ${d.trimEnd()}`);
    }
  }

  if (isNonexhaustive) {
    const rawType = isNumeric ? 'i64' : 'String';
    lines.push('#[derive(Debug, Clone, PartialEq, Eq, Hash)]');
    lines.push(`pub enum ${name} {`);
    for (const mem of enumDecl.getMembers()) {
      const doc = mem.getJsDocs()[0]?.getDescription().trim();
      if (doc) {
        for (const d of doc.split('\n')) lines.push(`    /// ${d.trimEnd()}`);
      }
      lines.push(`    ${mem.getName()},`);
    }
    lines.push(`    /// Unknown raw value from a newer protocol version, preserved verbatim.`);
    lines.push(`    Unknown(${rawType}),`);
    lines.push('}');
    lines.push('');
    lines.push(`impl serde::Serialize for ${name} {`);
    lines.push('    fn serialize<S>(&self, serializer: S) -> Result<S::Ok, S::Error>');
    lines.push('    where S: serde::Serializer {');
    lines.push('        match self {');
    for (const mem of enumDecl.getMembers()) {
      const value = mem.getValue();
      const serialized = isNumeric ? `serializer.serialize_i64(${value})` : `serializer.serialize_str(${JSON.stringify(String(value))})`;
      lines.push(`            Self::${mem.getName()} => ${serialized},`);
    }
    lines.push(`            Self::Unknown(value) => ${isNumeric ? 'serializer.serialize_i64(*value)' : 'serializer.serialize_str(value)'},`);
    lines.push('        }');
    lines.push('    }');
    lines.push('}');
    lines.push('');
    lines.push(`impl<'de> serde::Deserialize<'de> for ${name} {`);
    lines.push('    fn deserialize<D>(deserializer: D) -> Result<Self, D::Error>');
    lines.push('    where D: serde::Deserializer<\'de> {');
    lines.push(`        let raw = <${rawType} as serde::Deserialize>::deserialize(deserializer)?;`);
    if (isNumeric) {
      lines.push('        Ok(match raw {');
      for (const mem of enumDecl.getMembers()) {
        lines.push(`            ${mem.getValue()} => Self::${mem.getName()},`);
      }
      lines.push('            value => Self::Unknown(value),');
      lines.push('        })');
    } else {
      lines.push('        Ok(match raw.as_str() {');
      for (const mem of enumDecl.getMembers()) {
        lines.push(`            ${JSON.stringify(String(mem.getValue()))} => Self::${mem.getName()},`);
      }
      lines.push('            _ => Self::Unknown(raw),');
      lines.push('        })');
    }
    lines.push('    }');
    lines.push('}');
  } else if (isNumeric) {
    lines.push('#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize_repr, Deserialize_repr)]');
    lines.push('#[repr(u32)]');
    lines.push(`pub enum ${name} {`);
    for (const mem of enumDecl.getMembers()) {
      const doc = mem.getJsDocs()[0]?.getDescription().trim();
      if (doc) {
        for (const d of doc.split('\n')) lines.push(`    /// ${d.trimEnd()}`);
      }
      lines.push(`    ${mem.getName()} = ${mem.getValue()},`);
    }
    lines.push('}');
  } else {
    lines.push('#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]');
    lines.push(`pub enum ${name} {`);
    for (const mem of enumDecl.getMembers()) {
      const doc = mem.getJsDocs()[0]?.getDescription().trim();
      if (doc) {
        for (const d of doc.split('\n')) lines.push(`    /// ${d.trimEnd()}`);
      }
      lines.push(`    #[serde(rename = ${JSON.stringify(String(mem.getValue()))})]`);
      lines.push(`    ${mem.getName()},`);
    }
    lines.push('}');
  }
  return lines.join('\n');
}

// ─── Rust Struct Generation ──────────────────────────────────────────────────

interface StructOpts {
  preserveUnknownMembers?: boolean;
  /** Omit fields flagged as literal discriminants (for union variants). */
  omitDiscriminants?: boolean;
  /** Omit Serialize derive when a hand-written implementation is emitted. */
  omitSerialize?: boolean;
  /** Omit Deserialize derive when a hand-written implementation is emitted. */
  omitDeserialize?: boolean;
  /** Force `Default` derive (synthesizes Default impl when all fields optional). */
  deriveDefault?: boolean;
  /** Docstring for the struct itself. */
  doc?: string;
  /** Wire names of fields to leave off the struct (e.g. a union's boolean discriminator). */
  omitFields?: readonly string[];
}

function generateRustStruct(rustName: string, props: RustProp[], opts: StructOpts = {}): string {
  const lines: string[] = [];
  const emittedProps = props.filter(p =>
    !(opts.omitDiscriminants && p.isLiteralDiscriminant) && !opts.omitFields?.includes(p.wireName));
  const allOptional = emittedProps.length > 0 && emittedProps.every(p => p.optional);
  const wantsDefault = opts.deriveDefault || allOptional;

  if (opts.doc) {
    for (const d of opts.doc.split('\n')) lines.push(`/// ${d.trimEnd()}`);
  }

  const derives = ['Debug', 'Clone', 'PartialEq'];
  if (!opts.omitSerialize) {
    derives.push('Serialize');
  }
  if (!opts.omitDeserialize) derives.push('Deserialize');
  if (wantsDefault) derives.push('Default');
  lines.push(`#[derive(${derives.join(', ')})]`);
  lines.push('#[serde(rename_all = "camelCase")]');
  lines.push(`pub struct ${rustName} {`);

  for (const p of emittedProps) {
    if (p.doc) {
      for (const d of p.doc.split('\n')) lines.push(`    /// ${d.trimEnd()}`);
    }
    const attrs: string[] = [];
    if (p.renamed) attrs.push(`rename = ${JSON.stringify(p.wireName)}`);
    if (p.optional) {
      attrs.push('default');
      attrs.push('skip_serializing_if = "Option::is_none"');
    }
    if (rustName === 'SessionToolClientExecutionRequest' && p.rustName === 'tool_call') {
      attrs.push('serialize_with = "serialize_running_tool_call"');
      attrs.push('deserialize_with = "deserialize_running_tool_call"');
    }
    const taggedList = TAGGED_VARIANT_LISTS.find(list => list.owner === rustName && list.field === p.rustName);
    if (taggedList) {
      attrs.push(`serialize_with = "serialize_${taggedList.fnSuffix}"`);
      attrs.push(`deserialize_with = "deserialize_${taggedList.fnSuffix}"`);
    }
    if (attrs.length > 0) {
      lines.push(`    #[serde(${attrs.join(', ')})]`);
    }

    // Box self-referential fields to break infinite size cycles.
    let rustType = p.rustType;
    if (rustType.includes(rustName)) {
      rustType = rustType.replace(new RegExp(`\\b${rustName}\\b`, 'g'), `Box<${rustName}>`);
    }
    lines.push(`    pub ${p.rustName}: ${rustType},`);
  }

  if (opts.preserveUnknownMembers) {
    lines.push('    /// Unrecognized wire members retained for full-object edits.');
    const omitted = props.filter(p => opts.omitDiscriminants && p.isLiteralDiscriminant);
    const attrs = ['flatten', ...omitted.map(p => `deserialize_with = "deserialize_extra_without_${p.wireName}"`)];
    lines.push(`    #[serde(${attrs.join(', ')})]`);
    lines.push('    pub extra: serde_json::Map<String, serde_json::Value>,');
  }
  lines.push('}');
  return lines.join('\n');
}

function generateRunningToolCallSerdeHelpers(): string {
  return `fn serialize_running_tool_call<S>(
    value: &ToolCallRunningState,
    serializer: S,
) -> Result<S::Ok, S::Error>
where
    S: serde::Serializer,
{
    let mut raw = serde_json::to_value(value).map_err(serde::ser::Error::custom)?;
    let serde_json::Value::Object(object) = &mut raw else {
        return Err(serde::ser::Error::custom("running tool call must serialize to an object"));
    };
    object.insert("status".to_owned(), serde_json::Value::String("running".to_owned()));
    serde::Serialize::serialize(&raw, serializer)
}

fn deserialize_running_tool_call<'de, D>(deserializer: D) -> Result<ToolCallRunningState, D::Error>
where
    D: serde::Deserializer<'de>,
{
    let raw = serde_json::Value::deserialize(deserializer)?;
    if raw.get("status").and_then(serde_json::Value::as_str) != Some("running") {
        return Err(serde::de::Error::custom("expected running tool-call status"));
    }
    serde_json::from_value(raw).map_err(serde::de::Error::custom)
}`;
}

/**
 * Union variants omit their discriminant because the union enum supplies it
 * (for example, customization variants omit `type`, and model input parts omit
 * `kind`). Standalone lists of one variant outside those enums must restore it
 * on the wire.
 */
interface ITaggedVariantList {
  /** Rust struct that owns the field. */
  readonly owner: string;
  /** Rust field name. */
  readonly field: string;
  /** Rust element type. */
  readonly rustType: string;
  /** Wire name of the discriminant field. */
  readonly tagField: string;
  /** Wire value of the discriminant. */
  readonly tag: string;
  /** Human-readable name of one element, used in error messages. */
  readonly label: string;
  /** Whether the field is optional (`Option<Vec<T>>`) rather than required (`Vec<T>`). */
  readonly optional: boolean;
  /** Suffix of the generated `serialize_`/`deserialize_` helper names. */
  readonly fnSuffix: string;
}

const TAGGED_VARIANT_LISTS: readonly ITaggedVariantList[] = [
  { owner: 'AutomationEntry', field: 'customizations', rustType: 'PluginCustomization', tagField: 'type', tag: 'plugin', label: 'plugin customization', optional: true, fnSuffix: 'plugin_customizations' },
  { owner: 'McpServerCustomization', field: 'children', rustType: 'SkillCustomization', tagField: 'type', tag: 'skill', label: 'skill customization', optional: true, fnSuffix: 'mcp_server_skills' },
  { owner: 'ModelSystemMessage', field: 'parts', rustType: 'ModelTextPart', tagField: 'kind', tag: 'text', label: 'text part', optional: false, fnSuffix: 'model_system_message_parts' },
];

function generateTaggedVariantListSerdeHelpers(list: ITaggedVariantList): string {
  return list.optional ? generateOptionalTaggedVariantListSerdeHelpers(list) : generateRequiredTaggedVariantListSerdeHelpers(list);
}

function generateRequiredTaggedVariantListSerdeHelpers({ rustType, tagField, tag, label, fnSuffix }: ITaggedVariantList): string {
  return `fn serialize_${fnSuffix}<S>(
    value: &[${rustType}],
    serializer: S,
) -> Result<S::Ok, S::Error>
where
    S: serde::Serializer,
{
    let mut out = Vec::with_capacity(value.len());
    for item in value {
        let mut raw = serde_json::to_value(item).map_err(serde::ser::Error::custom)?;
        let serde_json::Value::Object(object) = &mut raw else {
            return Err(serde::ser::Error::custom("${label} must serialize to an object"));
        };
        object.insert("${tagField}".to_owned(), serde_json::Value::String("${tag}".to_owned()));
        out.push(raw);
    }
    serde::Serialize::serialize(&out, serializer)
}

fn deserialize_${fnSuffix}<'de, D>(deserializer: D) -> Result<Vec<${rustType}>, D::Error>
where
    D: serde::Deserializer<'de>,
{
    Vec::<serde_json::Value>::deserialize(deserializer)?
        .into_iter()
        .map(|raw| {
            if raw.get("${tagField}").and_then(serde_json::Value::as_str) != Some("${tag}") {
                return Err(serde::de::Error::custom("expected ${label} ${tagField}"));
            }
            serde_json::from_value(raw).map_err(serde::de::Error::custom)
        })
        .collect()
}`;
}

function generateOptionalTaggedVariantListSerdeHelpers({ rustType, tagField, tag, label, fnSuffix }: ITaggedVariantList): string {
  return `fn serialize_${fnSuffix}<S>(
    value: &Option<Vec<${rustType}>>,
    serializer: S,
) -> Result<S::Ok, S::Error>
where
    S: serde::Serializer,
{
    let Some(items) = value else {
        return serializer.serialize_none();
    };
    let mut out = Vec::with_capacity(items.len());
    for item in items {
        let mut raw = serde_json::to_value(item).map_err(serde::ser::Error::custom)?;
        let serde_json::Value::Object(object) = &mut raw else {
            return Err(serde::ser::Error::custom("${label} must serialize to an object"));
        };
        object.insert("${tagField}".to_owned(), serde_json::Value::String("${tag}".to_owned()));
        out.push(raw);
    }
    serde::Serialize::serialize(&out, serializer)
}

fn deserialize_${fnSuffix}<'de, D>(
    deserializer: D,
) -> Result<Option<Vec<${rustType}>>, D::Error>
where
    D: serde::Deserializer<'de>,
{
    let Some(items) = Option::<Vec<serde_json::Value>>::deserialize(deserializer)? else {
        return Ok(None);
    };
    items
        .into_iter()
        .map(|raw| {
            if raw.get("${tagField}").and_then(serde_json::Value::as_str) != Some("${tag}") {
                return Err(serde::de::Error::custom("expected ${label} ${tagField}"));
            }
            serde_json::from_value(raw).map_err(serde::de::Error::custom)
        })
        .collect::<Result<Vec<_>, _>>()
        .map(Some)
}`;
}

// ─── Partial Struct Generation ───────────────────────────────────────────────

function generatePartialStruct(project: Project, tsInterfaceName: string): string {
  const iface = findInterface(project, tsInterfaceName);
  if (!iface) throw new Error(`Interface ${tsInterfaceName} not found`);
  const props = extractProps(iface, project).map(p => {
    if (p.optional) return p;
    return {
      ...p,
      optional: true,
      rustType: p.rustType.startsWith('Option<') ? p.rustType : `Option<${p.rustType}>`,
    };
  });
  return generateRustStruct(partialRustName(tsInterfaceName), props, {
    deriveDefault: true,
    doc: `Partial equivalent of ${stripIPrefix(tsInterfaceName)} — every field is optional for delta updates.`,
  });
}

// ─── Discriminated Union Generation ──────────────────────────────────────────

interface UnionVariant {
  variantName: string;
  innerType: string;
  wireValue: string;
  doc?: string;
  /** If set, deserialize to this variant but omit the inner struct (unit variant). */
  isUnit?: boolean;
  /** Wrap the inner type in `Box<>` to reduce enum size. */
  boxed?: boolean;
}

interface UnionConfig {
  name: string;
  discriminantField: string;
  doc?: string;
  variants: UnionVariant[];
  /** Extra variant for unknown/future values. */
  unknown?: boolean;
  /** Discriminator enum when a generated wrapper lacks the field itself. */
  discriminatorEnum?: string;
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
  if (cfg.doc) {
    for (const d of cfg.doc.split('\n')) lines.push(`/// ${d.trimEnd()}`);
  }
  lines.push('#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]');
  lines.push(`#[serde(tag = ${JSON.stringify(cfg.discriminantField)})]`);
  lines.push(`pub enum ${cfg.name} {`);

  for (const v of cfg.variants) {
    if (v.doc) {
      for (const d of v.doc.split('\n')) lines.push(`    /// ${d.trimEnd()}`);
    }
    lines.push(`    #[serde(rename = ${JSON.stringify(v.wireValue)})]`);
    if (v.isUnit) {
      lines.push(`    ${v.variantName},`);
    } else {
      const inner = v.boxed ? `Box<${v.innerType}>` : v.innerType;
      lines.push(`    ${v.variantName}(${inner}),`);
    }
  }

  if (unknown) {
    lines.push('    /// Unknown or future variant — preserved as raw JSON for round-trip fidelity.');
    lines.push('    /// Reducers treat this as a no-op.');
    lines.push('    #[serde(untagged)]');
    lines.push('    Unknown(serde_json::Value),');
  }

  lines.push('}');
  return lines.join('\n');
}

function generateStructFromInterface(
  project: Project,
  tsInterfaceName: string,
  rustNameOverride?: string,
  opts: StructOpts = {},
): string {
  const iface = findInterface(project, tsInterfaceName);
  if (!iface) throw new Error(`Interface ${tsInterfaceName} not found`);
  const name = rustNameOverride ?? stripIPrefix(tsInterfaceName);
  const props = extractProps(iface, project);
  const ifaceDoc = getDocumentation(iface);
  return generateRustStruct(name, props, { doc: ifaceDoc, preserveUnknownMembers: preservesUnknownMembers(iface), ...opts });
}

// ─── State File Generator ────────────────────────────────────────────────────

const STATE_ENUMS = [
  'ChannelRecoveryKind',
  'PolicyState', 'PendingMessageKind', 'SessionLifecycle', 'SessionStatus',
  'ChatOriginKind', 'ChatInteractivity', 'ChatInputAnswerState', 'ChatInputAnswerValueKind', 'ChatInputQuestionKind',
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

/**
 * State structs to emit. The order matters only for human-readability — Rust
 * doesn't require forward declaration. Structs that serve as variants of a
 * discriminated union have `omitDiscriminants: true` set.
 */
const STATE_STRUCTS: { name: string; omitDiscriminants?: boolean; rustName?: string; omitFields?: readonly string[] }[] = [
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
  { name: 'ModelSourceStartingState', omitDiscriminants: true },
  { name: 'ModelSourceReadyState', omitDiscriminants: true },
  { name: 'ModelSourceAuthRequirement' },
  { name: 'ModelSourceAuthRequiredState', omitDiscriminants: true },
  { name: 'ModelSourceErrorState', omitDiscriminants: true },
  { name: 'SessionModelInfo' },
  { name: 'ModelResponsesCapability' },
  { name: 'ModelSelection' },
  { name: 'AgentSelection' },
  { name: 'ConfigPropertySchema' },
  { name: 'ConfigSchema' },
  { name: 'PendingMessage' },
  { name: 'ChatState' },
  { name: 'CanvasReference' },
  { name: 'CanvasState' },
  { name: 'ChatSummary' },
  { name: 'BackgroundShellWork', omitDiscriminants: true },
  { name: 'BackgroundSubagentWork', omitDiscriminants: true },
  { name: 'SideChatSelection' },
  { name: 'SessionState' },
  { name: 'SessionActiveClient' },
  { name: 'SessionChatInputRequest', omitDiscriminants: true },
  { name: 'SessionToolConfirmationRequest', omitDiscriminants: true },
  { name: 'SessionToolClientExecutionRequest', omitDiscriminants: true },
  { name: 'SessionToolAuthenticationRequest', omitDiscriminants: true },
  { name: 'SessionSummary' },
  { name: 'SessionChatSummary' },
  { name: 'ChangesSummary' },
  { name: 'ProjectInfo' },
  { name: 'SessionConfigPropertySchema' },
  { name: 'SessionConfigSchema' },
  { name: 'SessionConfigState' },
  { name: 'ChatConfigState' },
  // `isDeferred` is the Turn union discriminator; see generateTurnUnion.
  { name: 'MaterializedTurn', omitFields: ['isDeferred'] },
  { name: 'DeferredTurn', omitFields: ['isDeferred'] },
  { name: 'ActiveTurn' },
  { name: 'Message' },
  { name: 'MessageOrigin' },
  { name: 'ChatInputOption' },
  { name: 'ChatInputTextAnswerValue', omitDiscriminants: true },
  { name: 'ChatInputNumberAnswerValue', omitDiscriminants: true },
  { name: 'ChatInputBooleanAnswerValue', omitDiscriminants: true },
  { name: 'ChatInputSelectedAnswerValue', omitDiscriminants: true },
  { name: 'ChatInputSelectedManyAnswerValue', omitDiscriminants: true },
  { name: 'ChatInputAnswered', omitDiscriminants: true },
  { name: 'ChatInputSkipped', omitDiscriminants: true },
  { name: 'ChatInputTextQuestion', omitDiscriminants: true },
  { name: 'ChatInputNumberQuestion', omitDiscriminants: true },
  { name: 'ChatInputBooleanQuestion', omitDiscriminants: true },
  { name: 'ChatInputSingleSelectQuestion', omitDiscriminants: true },
  { name: 'ChatInputMultiSelectQuestion', omitDiscriminants: true },
  { name: 'ChatInputRequest' },
  { name: 'TextPosition' },
  { name: 'TextRange' },
  { name: 'TextSelection' },
  { name: 'SimpleMessageAttachment', omitDiscriminants: true },
  { name: 'MessageEmbeddedResourceAttachment', omitDiscriminants: true },
  { name: 'MessageResourceAttachment', omitDiscriminants: true },
  { name: 'MessageAnnotationsAttachment', omitDiscriminants: true },
  { name: 'MessageChatAttachment', omitDiscriminants: true },
  { name: 'MarkdownResponsePart', omitDiscriminants: true },
  { name: 'ContentRef' },
  { name: 'ResourceResponsePart', omitDiscriminants: true },
  { name: 'ToolCallResponsePart', omitDiscriminants: true },
  { name: 'ReasoningResponsePart', omitDiscriminants: true },
  { name: 'SystemNotificationResponsePart', omitDiscriminants: true },
  { name: 'InputRequestResponsePart', omitDiscriminants: true },
  { name: 'ErrorResponsePart', omitDiscriminants: true },
  { name: 'ToolCallResult' },
  { name: 'ToolCallRiskAssessmentLoadingState', omitDiscriminants: true },
  { name: 'ToolCallRiskAssessmentCompleteState', omitDiscriminants: true },
  { name: 'ConfirmationOption' },
  { name: 'ToolCallStreamingState', omitDiscriminants: true },
  { name: 'ToolCallPendingConfirmationState', omitDiscriminants: true },
  { name: 'ToolCallRunningState', omitDiscriminants: true },
  { name: 'ToolCallAuthRequiredState' },
  { name: 'ToolCallPendingResultConfirmationState', omitDiscriminants: true },
  { name: 'ToolCallCompletedState', omitDiscriminants: true },
  { name: 'ToolCallCancelledState', omitDiscriminants: true },
  { name: 'ToolDefinition' },
  { name: 'ToolAnnotations' },
  { name: 'ToolResultTextContent', omitDiscriminants: true },
  { name: 'ToolResultEmbeddedResourceContent', omitDiscriminants: true },
  { name: 'ToolResultResourceContent', omitDiscriminants: true },
  { name: 'ToolResultFileEditContent', omitDiscriminants: true },
  { name: 'ToolResultTerminalContent', omitDiscriminants: true },
  { name: 'ToolResultSubagentContent', omitDiscriminants: true },
  { name: 'CustomizationLoadingState', omitDiscriminants: true },
  { name: 'CustomizationLoadedState', omitDiscriminants: true },
  { name: 'CustomizationDegradedState', omitDiscriminants: true },
  { name: 'CustomizationErrorState', omitDiscriminants: true },
  { name: 'PluginCustomization', omitDiscriminants: true },
  { name: 'ClientPluginCustomization' },
  { name: 'DirectoryCustomization', omitDiscriminants: true },
  { name: 'AgentCustomization', omitDiscriminants: true },
  { name: 'SkillCustomization', omitDiscriminants: true },
  { name: 'PromptCustomization', omitDiscriminants: true },
  { name: 'RuleCustomization', omitDiscriminants: true },
  { name: 'HookCustomization', omitDiscriminants: true },
  { name: 'McpServerCustomization', omitDiscriminants: true },
  { name: 'McpServerCustomizationApps' },
  { name: 'AhpMcpUiHostCapabilities' },
  { name: 'McpServerStartingState', omitDiscriminants: true },
  { name: 'McpServerReadyState', omitDiscriminants: true },
  { name: 'McpServerAuthRequiredState', omitDiscriminants: true },
  { name: 'McpServerErrorState', omitDiscriminants: true },
  { name: 'McpServerStoppedState', omitDiscriminants: true },
  { name: 'McpOAuthClient' },
  { name: 'McpAuthRequirement' },
  { name: 'ToolCallClientContributor', omitDiscriminants: true },
  { name: 'ToolCallMcpContributor', omitDiscriminants: true },
  { name: 'FileEditSide' },
  { name: 'FileEditDiffStats' },
  { name: 'FileEdit' },
  { name: 'FileEditCollection' },
  { name: 'TerminalCommandResult' },
  { name: 'TerminalInfo' },
  { name: 'TerminalClientClaim', omitDiscriminants: true },
  { name: 'TerminalSessionClaim', omitDiscriminants: true },
  { name: 'TerminalRunningLifecycleState', omitDiscriminants: true },
  { name: 'TerminalExitedLifecycleState', omitDiscriminants: true },
  { name: 'TerminalState' },
  { name: 'TerminalUnclassifiedPart', omitDiscriminants: true },
  { name: 'TerminalCommandPart', omitDiscriminants: true },
  { name: 'UsageInfo' },
  { name: 'ErrorInfo' },
  { name: 'Snapshot' },
  { name: 'EmptyState' },
  { name: 'Repository' },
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
  { name: 'AutomationSessionOrigin', omitDiscriminants: true },
  { name: 'AutomationSchedule' },
  { name: 'AutomationScheduleTrigger', omitDiscriminants: true },
  { name: 'AutomationEventTrigger', omitDiscriminants: true },
  { name: 'AutomationOneTimeTrigger', omitDiscriminants: true },
  { name: 'AutomationTriggerEventDefinition' },
  { name: 'AutomationTriggerDefinition' },
  { name: 'AutomationSessionTemplate' },
  { name: 'AutomationDefinition' },
  { name: 'AutomationDefinitionPatch' },
  { name: 'AutomationAfterRunsCondition', omitDiscriminants: true },
  { name: 'AutomationAfterDateCondition', omitDiscriminants: true },
  { name: 'AutomationNewSessionTarget', omitDiscriminants: true },
  { name: 'AutomationPreviousSessionTarget', omitDiscriminants: true },
  { name: 'AutomationChatTarget', omitDiscriminants: true },
  { name: 'AutomationEntry' },
  { name: 'AutomationState' },
  { name: 'AutomationManualRunOrigin', omitDiscriminants: true },
  { name: 'AutomationTriggeredRunOrigin', omitDiscriminants: true },
  { name: 'AutomationPendingRunLifecycle', omitDiscriminants: true },
  { name: 'AutomationRunningRunLifecycle', omitDiscriminants: true },
  { name: 'AutomationCompletedRunLifecycle', omitDiscriminants: true },
  { name: 'AutomationFailedRunLifecycle', omitDiscriminants: true },
  { name: 'AutomationCancelledRunLifecycle', omitDiscriminants: true },
  { name: 'AutomationRunSummary' },
  { name: 'AutomationRunState' },
  { name: 'SearchCapability' },
  { name: 'SearchQuery' },
  { name: 'FileNamesSearchTarget', omitDiscriminants: true },
  { name: 'FileTextSearchTarget', omitDiscriminants: true },
  { name: 'SessionsSearchTarget', omitDiscriminants: true },
  { name: 'ChatMessagesSearchTarget', omitDiscriminants: true },
  { name: 'SearchHighlight' },
  { name: 'SearchMatch' },
  { name: 'FileNameSearchResult', omitDiscriminants: true },
  { name: 'FileTextSearchResult', omitDiscriminants: true },
  { name: 'SessionSearchResult', omitDiscriminants: true },
  { name: 'ChatMessageSearchResult', omitDiscriminants: true },
  { name: 'SearchPendingLifecycleState', omitDiscriminants: true },
  { name: 'SearchRunningLifecycleState', omitDiscriminants: true },
  { name: 'SearchCompletedLifecycleState', omitDiscriminants: true },
  { name: 'SearchFailedLifecycleState', omitDiscriminants: true },
  { name: 'SearchState' },
  { name: 'ModelSystemMessage', omitDiscriminants: true },
  { name: 'ModelUserMessage', omitDiscriminants: true },
  { name: 'ModelAssistantMessage', omitDiscriminants: true },
  { name: 'ModelToolCall' },
  { name: 'ModelToolCallResponsePart', omitDiscriminants: true },
  // Also the element of `ModelSystemMessage.parts`, which restores `kind`
  // through TAGGED_VARIANT_LISTS.
  { name: 'ModelTextPart', omitDiscriminants: true },
  { name: 'ModelDataPart', omitDiscriminants: true },
  { name: 'ModelToolResultPart', omitDiscriminants: true },
  { name: 'ModelResponseRunningLifecycleState', omitDiscriminants: true },
  { name: 'ModelResponseCompletedLifecycleState', omitDiscriminants: true },
  { name: 'ModelResponseFailedLifecycleState', omitDiscriminants: true },
  { name: 'ModelResponseState' },
];

const RESPONSE_PART_UNION: UnionConfig = {
  name: 'ResponsePart',
  discriminantField: 'kind',
  doc: 'A single part of a response stream (text, tool call, reasoning, content reference).',
  variants: [
    { variantName: 'Markdown', innerType: 'MarkdownResponsePart', wireValue: 'markdown' },
    { variantName: 'ContentRef', innerType: 'ResourceResponsePart', wireValue: 'contentRef' },
    { variantName: 'ToolCall', innerType: 'ToolCallResponsePart', wireValue: 'toolCall', boxed: true },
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
  doc: 'Full tool call lifecycle state.',
  variants: [
    { variantName: 'Streaming', innerType: 'ToolCallStreamingState', wireValue: 'streaming' },
    { variantName: 'PendingConfirmation', innerType: 'ToolCallPendingConfirmationState', wireValue: 'pending-confirmation' },
    { variantName: 'Running', innerType: 'ToolCallRunningState', wireValue: 'running' },
    { variantName: 'AuthRequired', innerType: 'ToolCallAuthRequiredState', wireValue: 'auth-required', boxed: true },
    { variantName: 'PendingResultConfirmation', innerType: 'ToolCallPendingResultConfirmationState', wireValue: 'pending-result-confirmation' },
    { variantName: 'Completed', innerType: 'ToolCallCompletedState', wireValue: 'completed' },
    { variantName: 'Cancelled', innerType: 'ToolCallCancelledState', wireValue: 'cancelled' },
  ],
  unknown: true,
};

const TOOL_CALL_CONFIRMATION_STATE_UNION: UnionConfig = {
  name: 'ToolCallConfirmationState',
  discriminantField: 'status',
  doc: 'A tool call blocked on parameter- or result-confirmation.',
  variants: [
    { variantName: 'PendingConfirmation', innerType: 'ToolCallPendingConfirmationState', wireValue: 'pending-confirmation' },
    { variantName: 'PendingResultConfirmation', innerType: 'ToolCallPendingResultConfirmationState', wireValue: 'pending-result-confirmation' },
  ],
  unknown: true,
};

const TERMINAL_CLAIM_UNION: UnionConfig = {
  name: 'TerminalClaim',
  discriminantField: 'kind',
  doc: 'Who currently holds a terminal.',
  variants: [
    { variantName: 'Client', innerType: 'TerminalClientClaim', wireValue: 'client' },
    { variantName: 'Session', innerType: 'TerminalSessionClaim', wireValue: 'session' },
  ],
  unknown: true,
};

const TERMINAL_CONTENT_PART_UNION: UnionConfig = {
  name: 'TerminalContentPart',
  discriminantField: 'type',
  doc: 'A content part within terminal output.',
  variants: [
    { variantName: 'Unclassified', innerType: 'TerminalUnclassifiedPart', wireValue: 'unclassified' },
    { variantName: 'Command', innerType: 'TerminalCommandPart', wireValue: 'command' },
  ],
  unknown: true,
};

const CHAT_INPUT_QUESTION_UNION: UnionConfig = {
  name: 'ChatInputQuestion',
  discriminantField: 'kind',
  doc: 'One question within a chat input request.',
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
  doc: 'Value captured for one answer.',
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
  doc: 'Draft, submitted, or skipped answer for one question.',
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
  doc: 'Content block in a tool result.',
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
  doc: 'An attachment associated with a `Message`.',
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
  doc: 'A top-level customization (plugin, directory, or bare MCP server).',
  variants: [
    { variantName: 'Plugin', innerType: 'PluginCustomization', wireValue: 'plugin' },
    { variantName: 'Directory', innerType: 'DirectoryCustomization', wireValue: 'directory' },
    // Boxed: `McpServerCustomization` is significantly larger than the
    // other variants thanks to its transitive `ProtectedResourceMetadata`.
    { variantName: 'McpServer', innerType: 'McpServerCustomization', wireValue: 'mcpServer', boxed: true },
  ],
  unknown: true,
};

const CHILD_CUSTOMIZATION_UNION: UnionConfig = {
  name: 'ChildCustomization',
  discriminantField: 'type',
  doc: 'A child customization living inside a plugin or directory.',
  variants: [
    { variantName: 'Agent', innerType: 'AgentCustomization', wireValue: 'agent' },
    { variantName: 'Skill', innerType: 'SkillCustomization', wireValue: 'skill' },
    { variantName: 'Prompt', innerType: 'PromptCustomization', wireValue: 'prompt' },
    { variantName: 'Rule', innerType: 'RuleCustomization', wireValue: 'rule' },
    { variantName: 'Hook', innerType: 'HookCustomization', wireValue: 'hook' },
    // Boxed: see comment on `Customization::McpServer`.
    { variantName: 'McpServer', innerType: 'McpServerCustomization', wireValue: 'mcpServer', boxed: true },
  ],
  unknown: true,
};

const CUSTOMIZATION_LOAD_STATE_UNION: UnionConfig = {
  name: 'CustomizationLoadState',
  discriminantField: 'kind',
  doc: 'Host-reported load state for a container customization.',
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
  doc: 'Discriminated lifecycle status of an MCP server customization.',
  variants: [
    { variantName: 'Starting', innerType: 'McpServerStartingState', wireValue: 'starting' },
    { variantName: 'Ready', innerType: 'McpServerReadyState', wireValue: 'ready' },
    // Boxed: `McpServerAuthRequiredState` carries the large RFC 9728
    // `ProtectedResourceMetadata` payload.
    { variantName: 'AuthRequired', innerType: 'McpServerAuthRequiredState', wireValue: 'authRequired', boxed: true },
    { variantName: 'Error', innerType: 'McpServerErrorState', wireValue: 'error' },
    { variantName: 'Stopped', innerType: 'McpServerStoppedState', wireValue: 'stopped' },
  ],
  unknown: true,
};

const MODEL_SOURCE_STATUS_UNION: UnionConfig = {
  name: 'ModelSourceState',
  discriminantField: 'kind',
  doc: 'Discriminated lifecycle status of a registered model source.',
  variants: [
    { variantName: 'Starting', innerType: 'ModelSourceStartingState', wireValue: 'starting' },
    { variantName: 'Ready', innerType: 'ModelSourceReadyState', wireValue: 'ready' },
    { variantName: 'AuthRequired', innerType: 'ModelSourceAuthRequiredState', wireValue: 'authRequired', boxed: true },
    { variantName: 'Error', innerType: 'ModelSourceErrorState', wireValue: 'error' },
  ],
  unknown: true,
};

const TOOL_CALL_CONTRIBUTOR_UNION: UnionConfig = {
  name: 'ToolCallContributor',
  discriminantField: 'kind',
  doc: 'Reference to the contributor of the tool being called.',
  variants: [
    { variantName: 'Client', innerType: 'ToolCallClientContributor', wireValue: 'client' },
    { variantName: 'Mcp', innerType: 'ToolCallMcpContributor', wireValue: 'mcp' },
  ],
  unknown: true,
};

const TOOL_CALL_RISK_ASSESSMENT_UNION: UnionConfig = {
  name: 'ToolCallRiskAssessment',
  discriminantField: 'status',
  doc: 'Asynchronous model-judge confirmation rationale.',
  variants: [
    { variantName: 'Loading', innerType: 'ToolCallRiskAssessmentLoadingState', wireValue: 'loading' },
    { variantName: 'Complete', innerType: 'ToolCallRiskAssessmentCompleteState', wireValue: 'complete' },
  ],
  unknown: true,
};

const TERMINAL_LIFECYCLE_STATE_UNION: UnionConfig = {
  name: 'TerminalLifecycleState',
  discriminantField: 'status',
  doc: 'Current lifecycle of a terminal process.',
  variants: [
    { variantName: 'Running', innerType: 'TerminalRunningLifecycleState', wireValue: 'running' },
    { variantName: 'Exited', innerType: 'TerminalExitedLifecycleState', wireValue: 'exited' },
  ],
};

const SESSION_INPUT_REQUEST_UNION: UnionConfig = {
  name: 'SessionInputRequest',
  discriminantField: 'kind',
  doc: 'One outstanding piece of input a session is blocked on, aggregated across all chats.',
  variants: [
    { variantName: 'ChatInput', innerType: 'SessionChatInputRequest', wireValue: 'chatInput' },
    { variantName: 'ToolConfirmation', innerType: 'SessionToolConfirmationRequest', wireValue: 'toolConfirmation' },
    { variantName: 'ToolClientExecution', innerType: 'SessionToolClientExecutionRequest', wireValue: 'toolClientExecution' },
    { variantName: 'ToolAuthentication', innerType: 'SessionToolAuthenticationRequest', wireValue: 'toolAuthentication', boxed: true },
  ],
  unknown: true,
};

const BACKGROUND_WORK_UNION: UnionConfig = {
  name: 'BackgroundWork',
  discriminantField: 'kind',
  doc: 'Work that keeps running after the tool call that started it returns and will resume the owning chat when it finishes.',
  variants: [
    { variantName: 'Shell', innerType: 'BackgroundShellWork', wireValue: 'shell' },
    { variantName: 'Subagent', innerType: 'BackgroundSubagentWork', wireValue: 'subagent' },
  ],
  unknown: true,
};

const SESSION_ORIGIN_UNION: UnionConfig = {
  name: 'SessionOrigin',
  discriminantField: 'kind',
  doc: 'Durable origin of a session.',
  variants: [
    { variantName: 'Automation', innerType: 'AutomationSessionOrigin', wireValue: 'automation' },
  ],
};

const AUTOMATION_TRIGGER_UNION: UnionConfig = {
  name: 'AutomationTrigger',
  discriminantField: 'kind',
  doc: 'Automatic trigger for an automation.',
  variants: [
    { variantName: 'Schedule', innerType: 'AutomationScheduleTrigger', wireValue: 'schedule' },
    { variantName: 'Event', innerType: 'AutomationEventTrigger', wireValue: 'event' },
    { variantName: 'OneTime', innerType: 'AutomationOneTimeTrigger', wireValue: 'oneTime' },
  ],
};

const AUTOMATION_DISABLE_CONDITION_UNION: UnionConfig = {
  name: 'AutomationDisableCondition',
  discriminantField: 'kind',
  doc: 'Self-disable rule for an automation.',
  variants: [
    { variantName: 'AfterRuns', innerType: 'AutomationAfterRunsCondition', wireValue: 'afterRuns' },
    { variantName: 'AfterDate', innerType: 'AutomationAfterDateCondition', wireValue: 'afterDate' },
  ],
};

const AUTOMATION_TARGET_UNION: UnionConfig = {
  name: 'AutomationTarget',
  discriminantField: 'kind',
  doc: 'Where an automation\'s runs send their message.',
  variants: [
    { variantName: 'NewSession', innerType: 'AutomationNewSessionTarget', wireValue: 'newSession' },
    { variantName: 'PreviousSession', innerType: 'AutomationPreviousSessionTarget', wireValue: 'previousSession' },
    { variantName: 'Chat', innerType: 'AutomationChatTarget', wireValue: 'chat' },
  ],
};

const AUTOMATION_RUN_ORIGIN_UNION: UnionConfig = {
  name: 'AutomationRunOrigin',
  discriminantField: 'kind',
  doc: 'Provenance describing how an automation run was created.',
  variants: [
    { variantName: 'Manual', innerType: 'AutomationManualRunOrigin', wireValue: 'manual' },
    { variantName: 'Trigger', innerType: 'AutomationTriggeredRunOrigin', wireValue: 'trigger' },
  ],
};

const AUTOMATION_RUN_LIFECYCLE_UNION: UnionConfig = {
  name: 'AutomationRunLifecycle',
  discriminantField: 'status',
  doc: 'Lifecycle of an automation run.',
  variants: [
    { variantName: 'Pending', innerType: 'AutomationPendingRunLifecycle', wireValue: 'pending' },
    { variantName: 'Running', innerType: 'AutomationRunningRunLifecycle', wireValue: 'running' },
    { variantName: 'Completed', innerType: 'AutomationCompletedRunLifecycle', wireValue: 'completed' },
    { variantName: 'Failed', innerType: 'AutomationFailedRunLifecycle', wireValue: 'failed' },
    { variantName: 'Cancelled', innerType: 'AutomationCancelledRunLifecycle', wireValue: 'cancelled' },
  ],
};

const SEARCH_TARGET_UNION: UnionConfig = {
  name: 'SearchTarget',
  discriminantField: 'kind',
  doc: 'One place to search.',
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
  doc: 'One search match.',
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
  doc: 'Lifecycle of a search.',
  variants: [
    { variantName: 'Pending', innerType: 'SearchPendingLifecycleState', wireValue: 'pending' },
    { variantName: 'Running', innerType: 'SearchRunningLifecycleState', wireValue: 'running' },
    { variantName: 'Completed', innerType: 'SearchCompletedLifecycleState', wireValue: 'completed' },
    { variantName: 'Failed', innerType: 'SearchFailedLifecycleState', wireValue: 'failed' },
  ],
  unknown: true,
};

const MODEL_MESSAGE_UNION: UnionConfig = {
  name: 'ModelMessage',
  discriminantField: 'role',
  doc: 'One message in the conversation a client sends in `createModelResponse`.',
  variants: [
    { variantName: 'System', innerType: 'ModelSystemMessage', wireValue: 'system' },
    { variantName: 'User', innerType: 'ModelUserMessage', wireValue: 'user' },
    { variantName: 'Assistant', innerType: 'ModelAssistantMessage', wireValue: 'assistant' },
  ],
  unknown: true,
};

// A second union over chat's `ResponsePartKind`: it reuses chat's markdown and
// reasoning parts, with its own tool call variant.
const MODEL_ASSISTANT_PART_UNION: UnionConfig = {
  name: 'ModelAssistantPart',
  discriminantField: 'kind',
  doc: "One part of a model's output: markdown, reasoning, or a tool call for the caller to run.",
  variants: [
    { variantName: 'Markdown', innerType: 'MarkdownResponsePart', wireValue: 'markdown' },
    { variantName: 'Reasoning', innerType: 'ReasoningResponsePart', wireValue: 'reasoning' },
    { variantName: 'ToolCall', innerType: 'ModelToolCallResponsePart', wireValue: 'toolCall' },
  ],
  unknown: true,
};

const MODEL_USER_PART_UNION: UnionConfig = {
  name: 'ModelUserPart',
  discriminantField: 'kind',
  doc: 'One part of a user message: text, inline data, or a tool result.',
  variants: [
    { variantName: 'Text', innerType: 'ModelTextPart', wireValue: 'text' },
    { variantName: 'Data', innerType: 'ModelDataPart', wireValue: 'data' },
    { variantName: 'ToolResult', innerType: 'ModelToolResultPart', wireValue: 'toolResult' },
  ],
  unknown: true,
};

// A subset of `ToolResultContent` over the same `type` discriminant.
const MODEL_TOOL_RESULT_CONTENT_UNION: UnionConfig = {
  name: 'ModelToolResultContent',
  discriminantField: 'type',
  doc: 'The tool result content a model takes: text or an embedded resource.',
  variants: [
    { variantName: 'Text', innerType: 'ToolResultTextContent', wireValue: 'text' },
    { variantName: 'EmbeddedResource', innerType: 'ToolResultEmbeddedResourceContent', wireValue: 'embeddedResource' },
  ],
  unknown: true,
};

const MODEL_RESPONSE_LIFECYCLE_UNION: UnionConfig = {
  name: 'ModelResponseLifecycleState',
  discriminantField: 'status',
  doc: 'Discriminated lifecycle of a model response.',
  variants: [
    { variantName: 'Running', innerType: 'ModelResponseRunningLifecycleState', wireValue: 'running' },
    { variantName: 'Completed', innerType: 'ModelResponseCompletedLifecycleState', wireValue: 'completed' },
    { variantName: 'Failed', innerType: 'ModelResponseFailedLifecycleState', wireValue: 'failed' },
  ],
  unknown: true,
};

function generateChatOrigin(project: Project): string {
  const originKind = findEnum(project, 'ChatOriginKind');
  if (!originKind) throw new Error('ChatOriginKind enum not found');
  const unknownVariant = getEnumCompatibility(originKind) === 'nonexhaustive'
    ? `    /// Unknown or future variant — preserved as raw JSON for round-trip fidelity.
    /// Reducers treat this as a no-op.
    #[serde(untagged)]
    Unknown(serde_json::Value),
`
    : '';
  return `/// How a chat came into existence.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(tag = "kind")]
pub enum ChatOrigin {
    /// Created directly by a user.
    #[serde(rename = "user")]
    User,
    /// Forked from a specific turn of another chat.
    #[serde(rename = "fork")]
    Fork {
        /// URI of the chat this one was forked from.
        chat: Uri,
        /// Completed source-turn identifier the fork was taken from.
        #[serde(rename = "turnId")]
        turn_id: String,
    },
    /// Independent side conversation created from a specific turn.
    #[serde(rename = "sideChat")]
    SideChat {
        /// URI of the chat that supplied the side-chat context.
        chat: Uri,
        /// Stable source-turn identifier through which context was supplied.
        #[serde(rename = "turnId")]
        turn_id: String,
        /// Optional immutable selected-text snapshot captured when the side chat was created.
        #[serde(default, skip_serializing_if = "Option::is_none")]
        selection: Option<SideChatSelection>,
    },
    /// Spawned by a tool call in another chat.
    #[serde(rename = "tool")]
    Tool {
        /// URI of the chat whose tool call spawned this one.
        chat: Uri,
        /// Tool call that spawned this chat.
        #[serde(rename = "toolCallId")]
        tool_call_id: String,
    },
${unknownVariant}}`;
}

function generateSnapshotState(): string {
  const branches = SNAPSHOT_CHANNELS.map(({ scheme, variant, type }) =>
    `            "${scheme}" => serde_json::from_value::<${type}>(value)${variant === 'Empty' ? '' : '.map(Box::new)'}.map(Self::${variant}),`
  ).join('\n');
  return `/// The state payload of a snapshot, selected by its resource's URI scheme.
///
/// Standalone deserialization preserves any JSON value as Unknown. Use Snapshot
/// or from_resource for typed decoding, which propagates known-channel errors.
#[derive(Debug, Clone, PartialEq, Serialize)]
#[serde(untagged)]
pub enum SnapshotState {
    Empty(EmptyState),
    Session(Box<SessionState>),
    Chat(Box<ChatState>),
    Canvas(Box<CanvasState>),
    Terminal(Box<TerminalState>),
    Changeset(Box<ChangesetState>),
    ResourceWatch(Box<ResourceWatchState>),
    Annotations(Box<AnnotationsState>),
    Automations(Box<AutomationState>),
    AutomationRun(Box<AutomationRunState>),
    Search(Box<SearchState>),
    ModelResponse(Box<ModelResponseState>),
    Root(Box<RootState>),
    /// A state that this version does not recognize, kept as raw JSON so it
    /// re-encodes unchanged.
    Unknown(serde_json::Value),
}

impl SnapshotState {
    /// Decodes a known channel strictly, or preserves any JSON value for an unknown scheme.
    pub fn from_resource(resource: &str, value: serde_json::Value) -> Result<Self, serde_json::Error> {
        let scheme = resource.split_once(':').map(|(scheme, _)| scheme).unwrap_or("");
        match scheme {
${branches}
            _ => Ok(Self::Unknown(value)),
        }
    }
}

impl<'de> Deserialize<'de> for SnapshotState {
    fn deserialize<D>(deserializer: D) -> Result<Self, D::Error>
    where
        D: serde::Deserializer<'de>,
    {
        serde_json::Value::deserialize(deserializer).map(Self::Unknown)
    }
}

impl<'de> Deserialize<'de> for Snapshot {
    fn deserialize<D>(deserializer: D) -> Result<Self, D::Error>
    where
        D: serde::Deserializer<'de>,
    {
        #[derive(Deserialize)]
        #[serde(rename_all = "camelCase")]
        struct WireSnapshot {
            resource: Uri,
            state: serde_json::Value,
            from_seq: i64,
        }

        let wire = WireSnapshot::deserialize(deserializer)?;
        let state = SnapshotState::from_resource(&wire.resource, wire.state)
            .map_err(serde::de::Error::custom)?;
        Ok(Self {
            resource: wire.resource,
            state,
            from_seq: wire.from_seq,
        })
    }
}`;
}

/**
 * `Turn` is discriminated by the boolean `isDeferred`: `true` selects
 * `DeferredTurn`; absent or any other value selects `MaterializedTurn`.
 * Serde's internally tagged enums only support string tags, so the impls are
 * hand-written.
 */
function generateTurnUnion(): string {
  return `/// A completed turn in \`ChatState.turns\`: either a [\`MaterializedTurn\`] or a
/// [\`DeferredTurn\`], discriminated on the wire by \`isDeferred\`.
#[derive(Debug, Clone, PartialEq)]
pub enum Turn {
    /// A turn carrying its full response (\`isDeferred\` absent or \`false\`).
    Materialized(MaterializedTurn),
    /// A turn whose response has not been sent yet (\`isDeferred: true\`).
    Deferred(DeferredTurn),
}

impl Turn {
    /// Turn identifier.
    pub fn id(&self) -> &str {
        match self {
            Self::Materialized(turn) => &turn.id,
            Self::Deferred(turn) => &turn.id,
        }
    }

    /// Returns \`true\` for a [\`DeferredTurn\`].
    pub fn is_deferred(&self) -> bool {
        matches!(self, Self::Deferred(_))
    }
}

impl From<MaterializedTurn> for Turn {
    fn from(turn: MaterializedTurn) -> Self {
        Self::Materialized(turn)
    }
}

impl From<DeferredTurn> for Turn {
    fn from(turn: DeferredTurn) -> Self {
        Self::Deferred(turn)
    }
}

impl Serialize for Turn {
    fn serialize<S>(&self, serializer: S) -> Result<S::Ok, S::Error>
    where
        S: serde::Serializer,
    {
        #[derive(Serialize)]
        #[serde(rename_all = "camelCase")]
        struct WireDeferredTurn<'a> {
            is_deferred: bool,
            #[serde(flatten)]
            turn: &'a DeferredTurn,
        }

        match self {
            Self::Materialized(turn) => turn.serialize(serializer),
            Self::Deferred(turn) => WireDeferredTurn {
                is_deferred: true,
                turn,
            }
            .serialize(serializer),
        }
    }
}

impl<'de> Deserialize<'de> for Turn {
    fn deserialize<D>(deserializer: D) -> Result<Self, D::Error>
    where
        D: serde::Deserializer<'de>,
    {
        let raw = serde_json::Value::deserialize(deserializer)?;
        let turn = if raw.get("isDeferred") == Some(&serde_json::Value::Bool(true)) {
            serde_json::from_value(raw).map(Self::Deferred)
        } else {
            serde_json::from_value(raw).map(Self::Materialized)
        };
        turn.map_err(serde::de::Error::custom)
    }
}`;
}

function generateToolInput(): string {
  return `/// Raw tool input represented inline or by content reference.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(untagged)]
pub enum ToolInput {
    Inline(String),
    ContentRef(ContentRef),
}`;
}

function generateStateFile(project: Project): string {
  const lines: string[] = [GENERATED_HEADER];

  lines.push('// ─── Enums ────────────────────────────────────────────────────────────\n');
  for (const enumName of STATE_ENUMS) {
    const decl = findEnum(project, enumName);
    if (decl) {
      // Numeric *flag* enums (bitsets) must be a `u32` newtype, not a closed
      // `#[repr(u32)]` enum, so flag combinations and forward-compat bits
      // survive the wire round-trip. See generateRustBitset.
      lines.push(isBitsetEnum(decl) ? generateRustBitset(decl) : generateRustEnum(decl));
      lines.push('');
    }
  }

  const omittedDiscriminants = new Set(STATE_STRUCTS.flatMap(entry => {
    const iface = findInterface(project, entry.name);
    return iface && entry.omitDiscriminants && preservesUnknownMembers(iface)
      ? extractProps(iface, project).filter(p => p.isLiteralDiscriminant).map(p => p.wireName)
      : [];
  }));
  for (const key of omittedDiscriminants) {
    lines.push(`fn deserialize_extra_without_${key}<'de, D>(deserializer: D) -> Result<serde_json::Map<String, serde_json::Value>, D::Error>
where D: serde::Deserializer<'de>,
{
    let mut extra = serde_json::Map::<String, serde_json::Value>::deserialize(deserializer)?;
    extra.remove(${JSON.stringify(key)});
    Ok(extra)
}`);
    lines.push('');
  }

  lines.push('// ─── Structs ──────────────────────────────────────────────────────────\n');
  for (const entry of STATE_STRUCTS) {
    try {
      const struct = generateStructFromInterface(project, entry.name, entry.rustName, {
        omitDiscriminants: entry.omitDiscriminants,
        omitDeserialize: entry.name === 'Snapshot',
        omitFields: entry.omitFields,
      });
      // EmptyState must match only `{}`, including when decoded directly.
      lines.push(entry.name === 'EmptyState'
        ? struct.replace('pub struct EmptyState', '#[serde(deny_unknown_fields)]\npub struct EmptyState')
        : struct);
      if (entry.name === 'SessionToolClientExecutionRequest') {
        lines.push('');
        lines.push(generateRunningToolCallSerdeHelpers());
      }
      for (const list of TAGGED_VARIANT_LISTS.filter(list => list.owner === entry.name)) {
        lines.push('');
        lines.push(generateTaggedVariantListSerdeHelpers(list));
      }
      if (entry.name === 'SubscribeParams') {
        lines.push('');
        lines.push(generateSubscribeParamsImplRust());
      }
      lines.push('');
    } catch (e) {
      lines.push(`// TODO: could not generate ${entry.name}: ${e}`);
      lines.push('');
    }
  }

  lines.push('// ─── Customization Enablement Union ───────────────────────────────────────\n');
  lines.push(generateCustomizationEnablementRust(project));
  lines.push('');

  lines.push(generateToolInput());
  lines.push('');

  lines.push('// ─── Discriminated Unions ─────────────────────────────────────────────\n');
  lines.push(generateChatOrigin(project));
  lines.push('');
  lines.push(generateTurnUnion());
  lines.push('');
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
  lines.push(generateSnapshotState());
  lines.push('');

  return lines.join('\n');
}

// ─── Actions File Generator ──────────────────────────────────────────────────

const ACTION_VARIANTS: {
  type: string;
  variantName: string;
  tsInterface: string;
  rustName?: string;
  /** Box the variant payload in the `StateAction` enum (reduces enum size). */
  boxed?: boolean;
}[] = [
  { type: 'root/agentsChanged', variantName: 'RootAgentsChanged', tsInterface: 'RootAgentsChangedAction' },
  { type: 'root/activeSessionsChanged', variantName: 'RootActiveSessionsChanged', tsInterface: 'RootActiveSessionsChangedAction' },
  { type: 'root/configChanged', variantName: 'RootConfigChanged', tsInterface: 'RootConfigChangedAction' },
  { type: 'root/modelSourceSet', variantName: 'RootModelSourceSet', tsInterface: 'RootModelSourceSetAction', boxed: true },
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
  { type: 'chat/toolCallConfirmed', variantName: 'ChatToolCallConfirmed', tsInterface: '_merged_chat_' },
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
  { type: 'chat/repositoriesChanged', variantName: 'ChatRepositoriesChanged', tsInterface: 'ChatRepositoriesChangedAction' },
  { type: 'chat/canvasesChanged', variantName: 'ChatCanvasesChanged', tsInterface: 'ChatCanvasesChangedAction' },
  { type: 'canvas/stateChanged', variantName: 'CanvasStateChanged', tsInterface: 'CanvasStateChangedAction' },
  { type: 'session/titleChanged', variantName: 'SessionTitleChanged', tsInterface: 'SessionTitleChangedAction' },
  { type: 'chat/usage', variantName: 'ChatUsage', tsInterface: 'ChatUsageAction' },
  { type: 'chat/reasoning', variantName: 'ChatReasoning', tsInterface: 'ChatReasoningAction' },
  { type: 'session/isReadChanged', variantName: 'SessionIsReadChanged', tsInterface: 'SessionIsReadChangedAction' },
  { type: 'session/isArchivedChanged', variantName: 'SessionIsArchivedChanged', tsInterface: 'SessionIsArchivedChangedAction' },
  { type: 'session/activityChanged', variantName: 'SessionActivityChanged', tsInterface: 'SessionActivityChangedAction' },
  { type: 'session/changesetsChanged', variantName: 'SessionChangesetsChanged', tsInterface: 'SessionChangesetsChangedAction' },
  { type: 'session/repositoriesChanged', variantName: 'SessionRepositoriesChanged', tsInterface: 'SessionRepositoriesChangedAction' },
  { type: 'session/serverToolsChanged', variantName: 'SessionServerToolsChanged', tsInterface: 'SessionServerToolsChangedAction' },
  { type: 'session/activeClientSet', variantName: 'SessionActiveClientSet', tsInterface: 'SessionActiveClientSetAction' },
  { type: 'session/activeClientRemoved', variantName: 'SessionActiveClientRemoved', tsInterface: 'SessionActiveClientRemovedAction' },
  { type: 'session/workingDirectorySet', variantName: 'SessionWorkingDirectorySet', tsInterface: 'SessionWorkingDirectorySetAction' },
  { type: 'session/workingDirectoryRemoved', variantName: 'SessionWorkingDirectoryRemoved', tsInterface: 'SessionWorkingDirectoryRemovedAction' },
  { type: 'session/workingDirectoryReplaced', variantName: 'SessionWorkingDirectoryReplaced', tsInterface: 'SessionWorkingDirectoryReplacedAction' },
  { type: 'chat/workingDirectorySet', variantName: 'ChatWorkingDirectorySet', tsInterface: 'ChatWorkingDirectorySetAction' },
  { type: 'chat/workingDirectoryRemoved', variantName: 'ChatWorkingDirectoryRemoved', tsInterface: 'ChatWorkingDirectoryRemovedAction' },
  { type: 'session/inputNeededSet', variantName: 'SessionInputNeededSet', tsInterface: 'SessionInputNeededSetAction', boxed: true },
  { type: 'session/inputNeededRemoved', variantName: 'SessionInputNeededRemoved', tsInterface: 'SessionInputNeededRemovedAction' },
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
  { type: 'session/customizationsChanged', variantName: 'SessionCustomizationsChanged', tsInterface: 'SessionCustomizationsChangedAction' },
  { type: 'session/customizationToggled', variantName: 'SessionCustomizationToggled', tsInterface: 'SessionCustomizationToggledAction' },
  { type: 'session/customizationUpdated', variantName: 'SessionCustomizationUpdated', tsInterface: 'SessionCustomizationUpdatedAction', boxed: true },
  { type: 'session/customizationRemoved', variantName: 'SessionCustomizationRemoved', tsInterface: 'SessionCustomizationRemovedAction' },
  { type: 'session/mcpServerStateChanged', variantName: 'SessionMcpServerStateChanged', tsInterface: 'SessionMcpServerStateChangedAction', boxed: true },
  { type: 'session/mcpServerStartRequested', variantName: 'SessionMcpServerStartRequested', tsInterface: 'SessionMcpServerStartRequestedAction' },
  { type: 'session/mcpServerStopRequested', variantName: 'SessionMcpServerStopRequested', tsInterface: 'SessionMcpServerStopRequestedAction' },
  { type: 'session/mcpServerBackgroundRequested', variantName: 'SessionMcpServerBackgroundRequested', tsInterface: 'SessionMcpServerBackgroundRequestedAction' },
  { type: 'chat/truncated', variantName: 'ChatTruncated', tsInterface: 'ChatTruncatedAction' },
  { type: 'chat/turnsLoaded', variantName: 'ChatTurnsLoaded', tsInterface: 'ChatTurnsLoadedAction' },
  { type: 'chat/turnsMaterialized', variantName: 'ChatTurnsMaterialized', tsInterface: 'ChatTurnsMaterializedAction' },
  { type: 'session/configChanged', variantName: 'SessionConfigChanged', tsInterface: 'SessionConfigChangedAction' },
  { type: 'session/metaChanged', variantName: 'SessionMetaChanged', tsInterface: 'SessionMetaChangedAction' },
  { type: 'changeset/statusChanged', variantName: 'ChangesetStatusChanged', tsInterface: 'ChangesetStatusChangedAction' },
  { type: 'changeset/fileSet', variantName: 'ChangesetFileSet', tsInterface: 'ChangesetFileSetAction' },
  { type: 'changeset/fileRemoved', variantName: 'ChangesetFileRemoved', tsInterface: 'ChangesetFileRemovedAction' },
  { type: 'changeset/filesReviewChanged', variantName: 'ChangesetFilesReviewChanged', tsInterface: 'ChangesetFilesReviewChangedAction' },
  { type: 'changeset/contentChanged', variantName: 'ChangesetContentChanged', tsInterface: 'ChangesetContentChangedAction', boxed: true },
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
  { type: 'automation/createRequested', variantName: 'AutomationCreateRequested', tsInterface: 'AutomationCreateRequestedAction', boxed: true },
  { type: 'automation/updateRequested', variantName: 'AutomationUpdateRequested', tsInterface: 'AutomationUpdateRequestedAction', boxed: true },
  { type: 'automation/set', variantName: 'AutomationSet', tsInterface: 'AutomationSetAction', boxed: true },
  { type: 'automation/removed', variantName: 'AutomationRemoved', tsInterface: 'AutomationRemovedAction' },
  { type: 'automationRun/lifecycleChanged', variantName: 'AutomationRunLifecycleChanged', tsInterface: 'AutomationRunLifecycleChangedAction', boxed: true },
  { type: 'automationRun/sessionSet', variantName: 'AutomationRunSessionSet', tsInterface: 'AutomationRunSessionSetAction' },
  { type: 'automationRun/sessionRemoved', variantName: 'AutomationRunSessionRemoved', tsInterface: 'AutomationRunSessionRemovedAction' },
  { type: 'automationRun/primarySessionChanged', variantName: 'AutomationRunPrimarySessionChanged', tsInterface: 'AutomationRunPrimarySessionChangedAction' },
  { type: 'automationRun/cancelRequested', variantName: 'AutomationRunCancelRequested', tsInterface: 'AutomationRunCancelRequestedAction' },
];

function generateMergedToolCallConfirmedStruct(scope: 'Session' | 'Chat' = 'Session'): string {
  return `/// Client approves or denies a pending tool call (merged approved + denied variants).
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ${scope}ToolCallConfirmedAction {
    pub turn_id: String,
    pub tool_call_id: String,
    /// Additional provider-specific metadata for this tool call.
    #[serde(rename = "_meta", default, skip_serializing_if = "Option::is_none")]
    pub meta: Option<JsonObject>,
    /// Whether the tool call was approved.
    pub approved: bool,
    /// How the tool was confirmed (present when approved).
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub confirmed: Option<ToolCallConfirmationReason>,
    /// Why the tool was cancelled (present when denied).
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub reason: Option<ToolCallCancellationReason>,
    /// Edited tool input parameters, if the client modified them before confirming.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub edited_tool_input: Option<String>,
    /// What the user suggested doing instead (present when denied).
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub user_suggestion: Option<Message>,
    /// Explanation for the denial.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub reason_message: Option<StringOrMarkdown>,
    /// ID of the selected confirmation option, if the server provided options.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub selected_option_id: Option<String>,
}`;
}

function generateChatErrorActionSerializeImpl(): string {
  return `#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct ChatErrorActionPart<'a> {
    kind: &'static str,
    error: &'a ErrorInfo,
    #[serde(skip_serializing_if = "Option::is_none")]
    resumable: Option<bool>,
}

impl Serialize for ChatErrorAction {
    fn serialize<S>(&self, serializer: S) -> Result<S::Ok, S::Error>
    where
        S: serde::Serializer,
    {
        use serde::ser::SerializeStruct;

        let mut state = serializer.serialize_struct(
            "ChatErrorAction",
            if self.meta.is_some() { 4 } else { 3 },
        )?;
        state.serialize_field("turnId", &self.turn_id)?;
        state.serialize_field("duration", &self.duration)?;
        state.serialize_field(
            "part",
            &ChatErrorActionPart {
                kind: "error",
                error: &self.part.error,
                resumable: self.part.resumable,
            },
        )?;
        if let Some(meta) = &self.meta {
            state.serialize_field("_meta", meta)?;
        }
        state.end()
    }
}`;
}

function generateActionsFile(project: Project): string {
  const lines: string[] = [GENERATED_HEADER];
  lines.push('#[allow(unused_imports)]');
  lines.push('use crate::state::{AgentInfo, AgentSelection, Annotation, AnnotationEntry, AnnotationOrigin, AutomationDefinition, AutomationDefinitionPatch, AutomationEntry, AutomationRunLifecycle, AutomationRunSummary, BackgroundWork, CanvasReference, CanvasState, ChangesSummary, ChatInputAnswer, ChatInputRequest, ChatInputResponseKind, ChatInteractivity, ChatOrigin, ConfirmationOption, ContentRef, Customization, CustomizationEnablement, ErrorInfo, ErrorResponsePart, FileEditCollection, McpAuthRequirement, McpServerState, ModelSelection, ResponsePart, SessionActiveClient, SessionConfigSchema, SessionInputRequest, SideChatSelection, TerminalClaim, TerminalInfo, TextRange, ToolCallContributor, ToolCallResult, ToolCallRiskAssessment, ToolCallConfirmationReason, ToolCallCancellationReason, ToolDefinition, ToolInput, ToolResultContent, UsageInfo, Message, PendingMessageKind, MaterializedTurn, Turn, ChangesetStatus, ChangesetFile, ChangesetOperation, ChangesetOperationStatus, Changeset, Repository, ChatSummary, SearchQuery, SearchLifecycleState, SearchResult, ModelAssistantPart, ModelResponseLifecycleState, ModelSource, ModelSourceRegistration, ModelSourceRetentionPolicy, Icon};');
  lines.push('');
  // ActionType enum
  lines.push('// ─── ActionType ──────────────────────────────────────────────────────\n');
  const actionTypeEnum = findEnum(project, 'ActionType');
  if (actionTypeEnum) {
    lines.push(generateRustEnum(actionTypeEnum));
    lines.push('');
  }

  // ActionEnvelope / ActionOrigin
  lines.push('// ─── Action Envelope ─────────────────────────────────────────────────\n');
  lines.push(generateStructFromInterface(project, 'ActionOrigin'));
  lines.push('');
  // ActionEnvelope has a field `action: IStateAction` — we need to replace IStateAction with StateAction
  lines.push(`/// Every action is wrapped in an \`ActionEnvelope\`.
///
/// The envelope identifies the channel the action belongs to (e.g.
/// \`ahp-root://\` for root actions, the session URI for session actions, the
/// terminal URI for terminal actions). Individual action payloads carry only
/// fields that are intrinsic to the action; the channel comes from the
/// envelope so that any subscribable resource can route its actions uniformly.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ActionEnvelope {
    /// Channel URI this action belongs to.
    pub channel: Uri,
    pub action: StateAction,
    pub server_seq: u64,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub origin: Option<ActionOrigin>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub rejection_reason: Option<String>,
}`);
  lines.push('');

  // Individual action structs (as variant inner types — omit the `type` field)
  lines.push('// ─── Action Payloads ─────────────────────────────────────────────────\n');
  const priorPartials = new Set(requiredPartialStructs);
  for (const v of ACTION_VARIANTS) {
    if (v.tsInterface === '_merged_' || v.tsInterface === '_merged_chat_') {
      lines.push(generateMergedToolCallConfirmedStruct(v.tsInterface === '_merged_chat_' ? 'Chat' : 'Session'));
      lines.push('');
      continue;
    }
    try {
      lines.push(generateStructFromInterface(project, v.tsInterface, undefined, {
        omitDiscriminants: true,
        omitSerialize: v.tsInterface === 'ChatErrorAction',
      }));
      if (v.tsInterface === 'ChatErrorAction') {
        lines.push('');
        lines.push(generateChatErrorActionSerializeImpl());
      }
      lines.push('');
    } catch (e) {
      lines.push(`// TODO: could not generate ${v.tsInterface}: ${e}`);
      lines.push('');
    }
  }

  // Emit any Partial<T> structs referenced by action payloads (e.g. Partial<ChatSummary>
  // on SessionChatUpdatedAction). Mirrors the notification-side emission.
  const newPartials = [...requiredPartialStructs].filter(n => !priorPartials.has(n));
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

  // StateAction union
  lines.push('// ─── StateAction Union ───────────────────────────────────────────────\n');
  const variants: UnionVariant[] = ACTION_VARIANTS.map(v => ({
    variantName: v.variantName,
    innerType: v.tsInterface === '_merged_'
      ? 'SessionToolCallConfirmedAction'
      : v.tsInterface === '_merged_chat_'
        ? 'ChatToolCallConfirmedAction'
        : stripIPrefix(v.tsInterface),
    wireValue: v.type,
    boxed: v.boxed,
  }));
  lines.push(generateDiscriminatedUnion(project, {
    name: 'StateAction',
    discriminantField: 'type',
    doc: 'Discriminated union of every state action.',
    variants,
    discriminatorEnum: 'ActionType',
  }));
  lines.push('');

  return lines.join('\n');
}

// ─── Commands File Generator ─────────────────────────────────────────────────

const COMMAND_ENUMS = ['ReconnectResultType', 'ChatSourceKind', 'ChatMoveDestinationKind', 'PathStyle', 'ContentEncoding', 'CompletionItemKind', 'ResourceType', 'ResourceWriteMode', 'AuthenticateTargetKind', 'AutomationProblemSeverity', 'ModelToolMode', 'ModelRequesterKind'];

const COMMAND_STRUCTS: { name: string; omitDiscriminants?: boolean; rustName?: string }[] = [
  { name: 'CreateTcpConnectionParams' }, { name: 'CreateTcpConnectionResult' },
  { name: 'InitializeParams' }, { name: 'HostEnvironment' }, { name: 'InitializeResult' },
  { name: 'ClientCapabilities' }, { name: 'DeferredTurnsCapability' }, { name: 'RepositoryChangesetsCapability' }, { name: 'AutomationCapabilities' },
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
  { name: 'ForkChatSource', omitDiscriminants: true }, { name: 'SideChatSource', omitDiscriminants: true }, { name: 'CreateChatParams' },
  { name: 'DisposeChatParams' },
  { name: 'FetchDeferredTurnsParams' }, { name: 'FetchDeferredTurnsResult' },
  { name: 'ChatMoveToSessionDestination', omitDiscriminants: true }, { name: 'ChatMoveToNewSessionDestination', omitDiscriminants: true },
  { name: 'MoveChatParams' }, { name: 'MoveChatResult' },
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
  { name: 'McpServerAuthenticateTarget', omitDiscriminants: true },
  { name: 'ModelSourceAuthenticateTarget', omitDiscriminants: true },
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
};

const RECONNECT_RESULT_UNION: UnionConfig = {
  name: 'ReconnectResult',
  discriminantField: 'type',
  doc: 'Result of the `reconnect` command.',
  variants: [
    { variantName: 'Replay', innerType: 'ReconnectReplayResult', wireValue: 'replay' },
    { variantName: 'Snapshot', innerType: 'ReconnectSnapshotResult', wireValue: 'snapshot' },
  ],
};

const CHAT_SOURCE_UNION: UnionConfig = {
  name: 'ChatSource',
  discriminantField: 'kind',
  doc: 'How a new chat uses a source chat.',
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

function generateCommandsFile(project: Project): string {
  const lines: string[] = [GENERATED_HEADER];
  lines.push('#[allow(unused_imports)]');
  lines.push('use crate::actions::{ActionEnvelope, StateAction};');
  lines.push('#[allow(unused_imports)]');
  lines.push('use crate::state::{AgentSelection, AutomationDefinition, AutomationSchedule, AutomationSessionTemplate, AutomationTrigger, AutomationTriggerDefinition, ChannelFlowControl, ChannelReceiveLimits, ContentRef, Message, MessageAttachment, ModelMessage, ModelSelection, ResumedChannelSubscription, SessionActiveClient, SessionConfigSchema, SessionSummary, SideChatSelection, Snapshot, SnapshotState, SearchCapability, SearchQuery, TcpConnectionsCapability, TelemetryCapabilities, TerminalClaim, TextRange, ToolDefinition, Turn};');
  lines.push('');

  lines.push('// ─── Enums ────────────────────────────────────────────────────────────\n');
  for (const enumName of COMMAND_ENUMS) {
    const decl = findEnum(project, enumName);
    if (decl) {
      lines.push(generateRustEnum(decl));
      lines.push('');
    }
  }

  lines.push('// ─── Command Payloads ─────────────────────────────────────────────────\n');
  const generated = new Set<string>();
  for (const entry of COMMAND_STRUCTS) {
    if (generated.has(entry.name)) continue;
    generated.add(entry.name);
    try {
      lines.push(generateStructFromInterface(project, entry.name, entry.rustName, {
        omitDiscriminants: entry.omitDiscriminants,
      }));
      if (entry.name === 'SubscribeParams') {
        lines.push('');
        lines.push(generateSubscribeParamsImplRust());
      }
      lines.push('');
    } catch (e) {
      lines.push(`// TODO: could not generate ${entry.name}: ${e}`);
      lines.push('');
    }
  }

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
  lines.push(generateChangesetOperationTargetRust(project));
  lines.push('');

  return lines.join('\n');
}

function generateCustomizationEnablementRust(project: Project): string {
  const extra = aliasPreservesUnknownMembers(project, 'CustomizationEnablement')
    ? '        #[serde(flatten)]\n        extra: serde_json::Map<String, serde_json::Value>,\n'
    : '';
  const kind = findEnum(project, 'CustomizationEnablementKind');
  if (!kind) throw new Error('CustomizationEnablementKind enum not found');
  const unknownVariant = getEnumCompatibility(kind) === 'nonexhaustive'
    ? `    #[serde(untagged)]
    Unknown(serde_json::Value),
`
    : '';
  return `/// A single explicit customization enablement decision.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(tag = "kind")]
pub enum CustomizationEnablement {
    #[serde(rename = "global")]
    Global {
        enabled: bool,
${extra}    },
    #[serde(rename = "workspace")]
    Workspace {
        uri: Uri,
        enabled: bool,
${extra}    },
    #[serde(rename = "session")]
    Session {
        enabled: bool,
${extra}    },
${unknownVariant}}`;
}

function generateSubscribeParamsImplRust(): string {
  return `impl SubscribeParams {
    /// Create subscribe params with default delivery behavior.
    pub fn new(channel: impl Into<Uri>) -> Self {
        Self {
            channel: channel.into(),
            meta: None,
            delivery: None,
            view: None,
            flow_control: None,
        }
    }

    /// Create subscribe params with advisory delivery preferences.
    pub fn with_delivery(channel: impl Into<Uri>, delivery: SubscriptionDeliveryOptions) -> Self {
        Self {
            channel: channel.into(),
            meta: None,
            delivery: Some(delivery),
            view: None,
            flow_control: None,
        }
    }

    /// Create subscribe params with snapshot-shaping preferences.
    pub fn with_view(channel: impl Into<Uri>, view: SubscribeView) -> Self {
        Self {
            channel: channel.into(),
            meta: None,
            delivery: None,
            view: Some(view),
            flow_control: None,
        }
    }
}`;
}

function generateChangesetOperationTargetRust(project: Project): string {
  const kind = findEnum(project, 'ChangesetOperationTargetKind');
  if (!kind) throw new Error('ChangesetOperationTargetKind enum not found');
  const unknownVariant = getEnumCompatibility(kind) === 'nonexhaustive'
    ? `    #[serde(untagged)]
    Unknown(serde_json::Value),
`
    : '';
  return `/// Identifies the file or range a \`ChangesetOperation\` should act on.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(tag = "kind")]
pub enum ChangesetOperationTarget {
    #[serde(rename = "resource")]
    Resource {
        resource: Uri,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        side: Option<String>,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        nonce: Option<String>,
    },
    #[serde(rename = "range")]
    Range {
        resource: Uri,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        side: Option<String>,
        range: TextRange,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        nonce: Option<String>,
    },
${unknownVariant}}`;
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
  const lines: string[] = [GENERATED_HEADER];
  lines.push('#[allow(unused_imports)]');
  lines.push('use crate::state::{AgentSelection, AnnotationsSummary, ChangesSummary, Changeset, FileEdit, ModelSelection, ProjectInfo, ProtectedResourceMetadata, SessionChatSummary, SessionOrigin, SessionStatus, SessionSummary, Snapshot};');
  lines.push('');

  lines.push('// ─── Enums ────────────────────────────────────────────────────────────\n');
  for (const enumName of NOTIFICATION_ENUMS) {
    const decl = findEnum(project, enumName);
    if (decl) {
      lines.push(generateRustEnum(decl));
      lines.push('');
    }
  }

  const priorPartials = new Set(requiredPartialStructs);

  lines.push('// ─── Notification Payloads ────────────────────────────────────────────\n');
  for (const tsName of NOTIFICATION_STRUCTS) {
    try {
      lines.push(generateStructFromInterface(project, tsName, undefined, {
        omitDiscriminants: true,
      }));
      lines.push('');
    } catch (e) {
      lines.push(`// TODO: could not generate ${tsName}: ${e}`);
      lines.push('');
    }
  }

  const newPartials = [...requiredPartialStructs].filter(n => !priorPartials.has(n));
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

  lines.push(generateWindowExemptRust(project));

  return lines.join('\n');
}

function generateWindowExemptRust(project: Project): string {
  const methods = readWindowExemptMethods(project).map((m) => `    ${JSON.stringify(m)},`).join('\n');
  return `// ─── Windowed Delivery ────────────────────────────────────────────────

/// Notification methods that do not count against the window on a windowed
/// subscription. Every other notification for a subscription counts.
pub const WINDOW_EXEMPT_METHODS: &[&str] = &[
${methods}
];

/// Whether a notification with this method counts against the window on a
/// windowed subscription. Methods that are not recognized count.
pub fn counts_against_window(method: &str) -> bool {
    !WINDOW_EXEMPT_METHODS.contains(&method)
}
`;
}

// ─── Errors File Generator ───────────────────────────────────────────────────

function generateErrorsFile(): string {
  return `${GENERATED_HEADER}
use crate::commands::ResourceRequestParams;
use crate::state::ProtectedResourceMetadata;

// ─── Standard JSON-RPC Error Codes ─────────────────────────────────────────

/// Standard JSON-RPC 2.0 error codes.
pub mod json_rpc_error_codes {
    /// Invalid JSON.
    pub const PARSE_ERROR: i32 = -32700;
    /// Not a valid JSON-RPC request.
    pub const INVALID_REQUEST: i32 = -32600;
    /// Unknown method name.
    pub const METHOD_NOT_FOUND: i32 = -32601;
    /// Invalid method parameters.
    pub const INVALID_PARAMS: i32 = -32602;
    /// Unspecified server error.
    pub const INTERNAL_ERROR: i32 = -32603;
}

/// AHP application-specific error codes.
pub mod ahp_error_codes {
    /// The referenced session URI does not exist.
    pub const SESSION_NOT_FOUND: i32 = -32001;
    /// The requested agent provider is not registered.
    pub const PROVIDER_NOT_FOUND: i32 = -32002;
    /// A session with the given URI already exists.
    pub const SESSION_ALREADY_EXISTS: i32 = -32003;
    /// The operation requires no active turn, but one is in progress.
    pub const TURN_IN_PROGRESS: i32 = -32004;
    /// The server cannot speak any of the protocol versions offered by the
    /// client in \`InitializeParams.protocolVersions\`; its required data
    /// payload advertises supported versions.
    pub const UNSUPPORTED_PROTOCOL_VERSION: i32 = -32005;
    // -32006 is intentionally reserved and unassigned.
    /// Authentication required for a protected resource.
    pub const AUTH_REQUIRED: i32 = -32007;
    /// The requested file, folder, or URI does not exist.
    pub const NOT_FOUND: i32 = -32008;
    /// The client is not permitted to access the requested resource.
    pub const PERMISSION_DENIED: i32 = -32009;
    /// The target resource already exists and the operation does not allow overwriting.
    pub const ALREADY_EXISTS: i32 = -32010;
    /// An optimistic-concurrency precondition failed: a request's precondition token (e.g. \`ResourceWriteParams.if_match\`) no longer matches the resource's current state.
    pub const CONFLICT: i32 = -32011;
    /// The host could not open the requested TCP connection.
    pub const TCP_CONNECTION_OPEN_FAILED: i32 = -32012;
    /// A request or turn needs a registered model source that can't serve it.
    pub const MODEL_SOURCE_UNAVAILABLE: i32 = -32013;
    /// A changeset URI names a repository that the owning session or chat doesn't list.
    pub const REPOSITORY_NOT_FOUND: i32 = -32014;
}

/// Type alias: AHP application error code.
pub type AhpErrorCode = i32;
/// Type alias: JSON-RPC 2.0 error code.
pub type JsonRpcErrorCode = i32;

// ─── Error Detail Payloads ────────────────────────────────────────────────

/// Details carried in the \`data\` field of an \`AuthRequired\` (-32007) error.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AuthRequiredErrorData {
    /// Protected resources that require authentication.
    pub resources: Vec<ProtectedResourceMetadata>,
}

/// Details carried in the \`data\` field of a \`PermissionDenied\` (-32009) error.
#[derive(Debug, Clone, PartialEq, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct PermissionDeniedErrorData {
    /// The resource access that, if granted via \`resourceRequest\`, would
    /// unlock the operation. Omitted when no specific access grant would
    /// resolve the denial.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub request: Option<ResourceRequestParams>,
}

/// Details carried in the \`data\` field of an \`UnsupportedProtocolVersion\`
/// (-32005) error.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct UnsupportedProtocolVersionErrorData {
    /// Protocol versions the server is willing to speak. Each entry is
    /// either a SemVer \`MAJOR.MINOR.PATCH\` string (e.g. \`"0.1.0"\`) or a
    /// SemVer range constraint (e.g. \`">=0.1.0 <0.3.0"\` or \`"^0.2.0"\`).
    pub supported_versions: Vec<String>,
}
`;
}

// ─── Messages File Generator ─────────────────────────────────────────────────

function generateMessagesFile(): string {
  return `${GENERATED_HEADER}
use crate::actions::ActionEnvelope;

// ─── JSON-RPC Envelope ────────────────────────────────────────────────────

/// A JSON-RPC 2.0 request (method + id).
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct JsonRpcRequest {
    pub jsonrpc: JsonRpcVersion,
    pub id: u64,
    pub method: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub params: Option<AnyValue>,
}

/// A JSON-RPC 2.0 success response.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct JsonRpcSuccessResponse {
    pub jsonrpc: JsonRpcVersion,
    pub id: u64,
    pub result: AnyValue,
}

/// A JSON-RPC 2.0 error response.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct JsonRpcErrorResponse {
    pub jsonrpc: JsonRpcVersion,
    pub id: u64,
    pub error: JsonRpcError,
}

/// JSON-RPC 2.0 error object (\`code\`, \`message\`, optional \`data\`).
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct JsonRpcError {
    pub code: i32,
    pub message: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub data: Option<AnyValue>,
}

/// A JSON-RPC 2.0 notification (method, no id).
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct JsonRpcNotification {
    pub jsonrpc: JsonRpcVersion,
    pub method: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub params: Option<AnyValue>,
}

/// The sole allowed value of the \`jsonrpc\` field.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize, Default)]
pub enum JsonRpcVersion {
    #[default]
    #[serde(rename = "2.0")]
    V2,
}

/// A discriminated union over the four JSON-RPC message shapes.
///
/// Useful for a transport that demuxes an inbound byte stream into typed
/// messages before routing them to the correlation and subscription
/// machinery.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(untagged)]
pub enum JsonRpcMessage {
    Request(JsonRpcRequest),
    SuccessResponse(JsonRpcSuccessResponse),
    ErrorResponse(JsonRpcErrorResponse),
    Notification(JsonRpcNotification),
}

/// Params for the server → client \`action\` method.
pub type ActionNotificationParams = ActionEnvelope;
`;
}

// ─── Version File Generator ──────────────────────────────────────────────────

function generateVersionFile(project: Project): string {
  const { current, supported } = readProtocolVersions(project);

  const supportedLiteral = supported
    .map((v) => `    ${JSON.stringify(v)},`)
    .join('\n');

  return `${GENERATED_BANNER}
/// Current protocol version (SemVer \`MAJOR.MINOR.PATCH\`).
pub const PROTOCOL_VERSION: &str = ${JSON.stringify(current)};

/// Every protocol version this crate is willing to negotiate, ordered
/// most-preferred-first, with [\`PROTOCOL_VERSION\`] first.
///
/// Consumers building \`InitializeParams\` should pass this slice (or a
/// derived \`Vec<String>\`) so the same client binary can fall back to
/// older protocol versions if the host doesn't accept the newest one.
pub const SUPPORTED_PROTOCOL_VERSIONS: &[&str] = &[
${supportedLiteral}
];

/// Select the highest offered version in a supported caret range.
/// None means the host must send UnsupportedProtocolVersion and close.
pub fn negotiate_protocol_version(offered: &[String]) -> Result<Option<&str>, String> {
    fn parse(version: &str) -> Result<(u64, u64, u64), String> {
        let invalid = || format!("Invalid protocol version: {version}");
        let parts: Vec<&str> = version.split('.').collect();
        if parts.len() != 3 {
            return Err(invalid());
        }
        let mut values = [0; 3];
        for (index, part) in parts.iter().enumerate() {
            if part.is_empty() || (part.len() > 1 && part.starts_with('0'))
                || !part.bytes().all(|byte| byte.is_ascii_digit()) {
                return Err(invalid());
            }
            values[index] = part.parse::<u64>().map_err(|_| invalid())?;
        }
        Ok((values[0], values[1], values[2]))
    }
    let baselines = SUPPORTED_PROTOCOL_VERSIONS.iter()
        .map(|version| parse(version)).collect::<Result<Vec<_>, _>>()?;
    let mut selected: Option<(&str, (u64, u64, u64))> = None;
    for version in offered {
        let parts = parse(version)?;
        if baselines.iter().any(|base| parts.0 == base.0
            && (parts.0 > 0 || parts.1 == base.1)
            && (parts.0 > 0 || parts.1 > 0 || parts.2 == base.2)
            && parts >= *base)
            && selected.as_ref().map_or(true, |(_, previous)| parts > *previous) {
            selected = Some((version.as_str(), parts));
        }
    }
    Ok(selected.map(|(version, _)| version))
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
    ...STATE_STRUCTS.map(s => s.name),
    ...STATE_ENUMS,
    ...COMMAND_STRUCTS.map(s => s.name),
    ...COMMAND_ENUMS,
    ...NOTIFICATION_STRUCTS,
    ...NOTIFICATION_ENUMS,
    ...ACTION_VARIANTS
      .filter(v => v.tsInterface !== '_merged_')
      .map(v => v.tsInterface),
  ]);

  const knownSpecial = new Set<string>([
    'AuthenticateTarget',
    'URI',
    'JsonPrimitive',
    'BaseParams',
    'PaginatedParams',              // base interface; flattened into each paginated command params struct
    'PaginatedResult',              // base interface; flattened into each paginated command result struct
    'StringOrMarkdown',
    'ToolInput',
    'ToolCallState',
    'StateAction',
    'ActionEnvelope',
    'ActionOrigin',
    'ResponsePart',
    'ToolResultContent',
    'SessionToolCallApprovedAction',
    'SessionToolCallDeniedAction',
    'SessionToolCallConfirmedAction',
    'ChatToolCallApprovedAction',   // merged into ChatToolCallConfirmedAction
    'ChatToolCallDeniedAction',     // merged into ChatToolCallConfirmedAction
    'ChatToolCallConfirmedAction',  // emitted as merged variant
    'ChatAction',                   // source-only union covered by StateAction
    'ChatOrigin',                   // hand-generated union for inline variants
    'Turn',                         // hand-generated union discriminated by boolean `isDeferred`
    'TurnBase',                     // base interface, flattened into MaterializedTurn / DeferredTurn via `extends`
    'ChatSource',
    'ChatMoveDestination',
    'PingParams',
    'TerminalClaim',
    'TerminalContentPart',
    'ChatInputQuestion',
    'ChatInputAnswerValue',
    'ChatInputAnswer',
    'MessageAttachment',
    'MessageAttachmentBase',
    'SessionMetadata',              // base interface, flattened into SessionState / SessionSummary via `extends`
    'Customization',                // CUSTOMIZATION_UNION discriminated union
    'ChildCustomization',           // CHILD_CUSTOMIZATION_UNION discriminated union
    'ChildCustomizationType',       // TS subset alias of CustomizationType; Rust consumers reuse CustomizationType
    'CustomizationLoadState',       // CUSTOMIZATION_LOAD_STATE_UNION discriminated union
    'McpServerState',              // MCP_SERVER_STATUS_UNION discriminated union
    'ModelSourceState',            // MODEL_SOURCE_STATUS_UNION discriminated union
    'ToolCallContributor',          // TOOL_CALL_CONTRIBUTOR_UNION discriminated union
    'ToolCallRiskAssessment',       // TOOL_CALL_RISK_ASSESSMENT_UNION discriminated union
    'TerminalLifecycleState',       // TERMINAL_LIFECYCLE_STATE_UNION discriminated union
    'SessionInputRequest',          // SESSION_INPUT_REQUEST_UNION discriminated union
    'BackgroundWork',               // BACKGROUND_WORK_UNION discriminated union
    'SearchTarget',                 // SEARCH_TARGET_UNION discriminated union
    'SearchResult',                 // SEARCH_RESULT_UNION discriminated union
    'SearchLifecycleState',              // SEARCH_LIFECYCLE_UNION discriminated union
    'ModelMessage',                 // MODEL_MESSAGE_UNION discriminated union
    'ModelAssistantPart',           // MODEL_ASSISTANT_PART_UNION discriminated union
    'ModelUserPart',                // MODEL_USER_PART_UNION discriminated union
    'ModelToolResultContent',       // MODEL_TOOL_RESULT_CONTENT_UNION discriminated union
    'ModelResponseLifecycleState',  // MODEL_RESPONSE_LIFECYCLE_UNION discriminated union
    'FileSearchTargetBase',         // base interface, flattened into the file search target structs via `extends`
    'SearchResultBase',             // base interface, flattened into the search result structs via `extends`
    'ToolCallConfirmationState',    // TOOL_CALL_CONFIRMATION_STATE_UNION discriminated union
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

  const missing = [...imported].filter(n => !coveredByLists.has(n) && !knownSpecial.has(n));
  if (missing.length > 0) {
    console.warn(
      `generate-rust.ts exhaustiveness: the following types are exported from ` +
      `the protocol source modules but not covered by the Rust generator:\n` +
      missing.map(n => `  - ${n}`).join('\n'),
    );
  }
}

// ─── Main Entry Point ────────────────────────────────────────────────────────

export function generateRustCrate(project: Project, outputDir: string, options: GenerateRustCrateOptions = {}): void {
  // Check that cargo is available; skip generation if not so developers
  // without a Rust toolchain aren't forced to install one.
  try {
    execFileSync('cargo', ['--version'], { stdio: 'ignore' });
  } catch {
    console.warn('  ⚠ cargo not found — skipping Rust crate generation.');
    return;
  }

  checkExhaustiveness(project);

  const srcDir = path.join(outputDir, 'crates', 'ahp-types', 'src');
  fs.mkdirSync(srcDir, { recursive: true });

  fs.writeFileSync(path.join(srcDir, 'state.rs'), generateStateFile(project));
  fs.writeFileSync(path.join(srcDir, 'actions.rs'), generateActionsFile(project));
  fs.writeFileSync(path.join(srcDir, 'commands.rs'), generateCommandsFile(project));
  fs.writeFileSync(path.join(srcDir, 'notifications.rs'), generateNotificationsFile(project));
  fs.writeFileSync(path.join(srcDir, 'errors.rs'), generateErrorsFile());
  fs.writeFileSync(path.join(srcDir, 'messages.rs'), generateMessagesFile());
  fs.writeFileSync(path.join(srcDir, 'version.rs'), generateVersionFile(project));

  try {
    execFileSync('cargo', ['fmt', '-p', 'ahp-types'], { cwd: outputDir, stdio: 'inherit' });
  } catch (e) {
    if (options.allowMissingFormatter) {
      console.warn(
        `  ⚠ cargo fmt failed — generated Rust crate was not formatted: ${String(e)}\n` +
        `  Generated Rust files must be formatted before they can be merged.\n` +
        `  Install the Rust toolchain to restore formatting, or run the\n` +
        `  "Format Generated Sources" GitHub Actions workflow (Actions tab →\n` +
        `  "Format Generated Sources" → "Run workflow" on your branch) to\n` +
        `  format and commit the generated sources for you.`,
      );
      return;
    }

    throw new Error(
      `cargo fmt -p ahp-types failed for the generated Rust crate: ${String(e)}\n` +
      `Generated Rust files must be formatted before they can be merged.\n` +
      `To generate anyway without formatting, rerun with --allow-missing-formatter,\n` +
      `then run the "Format Generated Sources" GitHub Actions workflow (Actions tab\n` +
      `→ "Format Generated Sources" → "Run workflow" on your branch) to format and\n` +
      `commit the generated sources for you.`,
    );
  }
}
