/**
 * Kotlin Package Generator — Generates the Kotlin sources of the
 * `agent-host-protocol` library from TypeScript type definitions parsed via
 * ts-morph.
 *
 * Outputs (under clients/kotlin/):
 *   - src/main/kotlin/com/microsoft/agenthostprotocol/generated/*.generated.kt   (always overwritten)
 *
 * Hand-maintained files (only created if missing — see `gradle-scaffold` files):
 *   - src/main/kotlin/com/microsoft/agenthostprotocol/Ahp.kt   (configured Json instance)
 *
 * Notes on type mapping:
 *   - `number` → `Long`. TS numbers are 64-bit ints in this protocol.
 *     Properties annotated with `@format float` are emitted as `Double` instead.
 *   - `unknown` / `object` → `kotlinx.serialization.json.JsonElement` (boxes any JSON).
 *   - Discriminated unions → sealed interfaces with custom `KSerializer`s that
 *     mirror the Swift generator. We intentionally do NOT use kotlinx's
 *     `@JsonClassDiscriminator`, because that mode forbids the discriminator
 *     field from existing on the variant data class — but our TS variant
 *     interfaces include it (e.g. `MarkdownResponsePart.kind = 'markdown'`).
 *   - Bitset enums (`@bitset`) → `@JvmInline value class`
 *     wrapping `UInt`, with companion-object flag constants and bitwise ops,
 *     so unknown future bits decode/encode losslessly.
 *   - Recursive structs → plain data classes (Kotlin classes are heap-
 *     allocated by default, so self-reference Just Works).
 */

import {
  Project,
  InterfaceDeclaration,
  EnumDeclaration,
  PropertySignature,
} from 'ts-morph';
import fs from 'fs';
import path from 'path';
import { findProtocolSourceFiles } from './find-protocol-sources.js';
import { getDocumentation, readStability } from './read-stability.js';
import { readProtocolVersions } from './read-protocol-versions.js';
import {
  discriminatedUnionAllowsUnknown,
  getEnumCompatibility,
  isBitsetEnum,
} from './enum-compatibility.js';
import { readWindowExemptMethods } from './read-window-exempt.js';
import { aliasPreservesUnknownMembers, preservesUnknownMembers } from './read-preserve-unknown-members.js';

const GENERATED_HEADER =
  '// Generated from types/*.ts — do not edit\n\n' +
  'package com.microsoft.agenthostprotocol.generated\n\n' +
  'import kotlinx.serialization.KSerializer\n' +
  'import kotlinx.serialization.SerialName\n' +
  'import kotlinx.serialization.Serializable\n' +
  'import kotlinx.serialization.descriptors.PrimitiveKind\n' +
  'import kotlinx.serialization.descriptors.PrimitiveSerialDescriptor\n' +
  'import kotlinx.serialization.descriptors.SerialDescriptor\n' +
  'import kotlinx.serialization.descriptors.buildClassSerialDescriptor\n' +
  'import kotlinx.serialization.encoding.Decoder\n' +
  'import kotlinx.serialization.encoding.Encoder\n' +
  'import kotlinx.serialization.json.JsonDecoder\n' +
  'import kotlinx.serialization.json.JsonElement\n' +
  'import kotlinx.serialization.json.JsonEncoder\n' +
  'import kotlinx.serialization.json.JsonObject\n' +
  'import kotlinx.serialization.json.JsonPrimitive\n' +
  'import kotlinx.serialization.json.buildJsonObject\n' +
  'import kotlinx.serialization.json.jsonObject\n' +
  'import kotlinx.serialization.json.contentOrNull\n';

const PACKAGE = 'com.microsoft.agenthostprotocol.generated';

// ─── Identifier helpers ──────────────────────────────────────────────────────

/** PascalCase → camelCase */
function toCamelCase(name: string): string {
  return name[0].toLowerCase() + name.slice(1);
}

/** PascalCase → SCREAMING_SNAKE_CASE for enum constants. */
function toScreamingSnake(name: string): string {
  return name
    .replace(/([a-z0-9])([A-Z])/g, '$1_$2')
    .replace(/([A-Z]+)([A-Z][a-z])/g, '$1_$2')
    .replace(/[-\s]+/g, '_')
    .toUpperCase();
}

/** Snake_case → camelCase (for RFC 9728 properties). */
function snakeToCamel(s: string): string {
  return s.replace(/_([a-z])/g, (_, c) => c.toUpperCase());
}

/**
 * Kotlin reserved/soft-keywords. `type`, `value`, etc. that clash with
 * common JSON field names get backticked with `name`.
 */
const KOTLIN_RESERVED_KEYWORDS = new Set([
  // Hard keywords
  'as', 'break', 'class', 'continue', 'do', 'else', 'false', 'for', 'fun',
  'if', 'import', 'in', 'interface', 'is', 'null', 'object', 'package', 'return',
  'super', 'this', 'throw', 'true', 'try', 'typealias', 'typeof', 'val',
  'var', 'when', 'while',
]);

function kotlinIdentifier(name: string): string {
  return KOTLIN_RESERVED_KEYWORDS.has(name) ? `\`${name}\`` : name;
}

// ─── Type Mapping ────────────────────────────────────────────────────────────

/**
 * Synthetic Kotlin data classes required for `Partial<T>` references encountered
 * during type mapping. Kotlin has no structural `Partial`, so we emit a sibling
 * data class with every property forced nullable. Populated by `mapType`,
 * consumed by the file generators that reference them.
 */
const requiredPartialStructs = new Set<string>();

/** Kotlin name for `Partial<SessionSummary>` → `PartialSessionSummary`. */
function partialKotlinName(tsInterfaceName: string): string {
  return `Partial${tsInterfaceName}`;
}

/** Map a TypeScript type string to a Kotlin type string. */
function mapType(tsType: string): string {
  tsType = tsType.replace(/import\([^)]+\)\./g, '').trim();

  // Remove outer parens
  while (tsType.startsWith('(') && tsType.endsWith(')')) {
    tsType = tsType.slice(1, -1).trim();
  }

  // Primitives
  if (tsType === 'string') return 'String';
  // TS numbers are 64-bit ints in this protocol unless marked `@format float`.
  // `@format float` is applied later by `extractProps`, which overrides the
  // `Long` to `Double` based on the JSDoc annotation on the property.
  if (tsType === 'number') return 'Long';
  if (tsType === 'boolean') return 'Boolean';
  if (tsType === 'unknown') return 'JsonElement';
  if (tsType === 'object') return 'JsonElement';
  // A primitive JSON value (`string | number | boolean | null`) maps to a
  // generic JSON element.
  if (tsType === 'JsonPrimitive') return 'JsonElement';
  if (tsType === 'true' || tsType === 'false') return 'Boolean';

  // Type aliases
  if (tsType === 'URI') return 'String';
  if (tsType === 'AhpErrorCode') return 'Int';
  if (tsType === 'StringOrMarkdown') return 'StringOrMarkdown';
  if (tsType === 'ToolInput') return 'ToolInput';
  // ChildCustomizationType is a TS-only subset alias of CustomizationType.
  if (tsType === 'ChildCustomizationType') return 'CustomizationType';

  // Known unions
  if (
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
    tsType === 'RootState | SessionState | ChatState' ||
    tsType === 'RootState | SessionState | ChatState | TerminalState' ||
    tsType === 'RootState | SessionState | ChatState | TerminalState | ChangesetState' ||
    tsType === 'RootState | SessionState | ChatState | TerminalState | ChangesetState | AnnotationsState'
  ) {
    return 'SnapshotState';
  }

  // T | null → T?
  const nullMatch = tsType.match(/^(.+?)\s*\|\s*null$/);
  if (nullMatch) {
    const inner = mapType(nullMatch[1]);
    return inner.endsWith('?') ? inner : inner + '?';
  }

  // T | undefined → T (optionality from ?)
  const undefMatch = tsType.match(/^(.+?)\s*\|\s*undefined$/);
  if (undefMatch) return mapType(undefMatch[1]);

  // Array: T[]
  const arrayMatch = tsType.match(/^(.+)\[\]$/);
  if (arrayMatch) return `List<${mapType(arrayMatch[1])}>`;

  // Array<T>
  const arrayGenericMatch = tsType.match(/^Array<(.+)>$/);
  if (arrayGenericMatch) return `List<${mapType(arrayGenericMatch[1])}>`;

  // Record<string, T>
  const recordMatch = tsType.match(/^Record<string,\s*(.+)>$/);
  if (recordMatch) {
    const inner = recordMatch[1].trim();
    // `Record<string, never>` is the MCP-style marker for "empty object";
    // treat it like `Record<string, unknown>` so the wire `{}` round-trips.
    if (inner === 'never') return 'Map<String, JsonElement>';
    return `Map<String, ${mapType(inner)}>`;
  }

  // Partial<T>
  const partialMatch = tsType.match(/^Partial<(\w+)>$/);
  if (partialMatch) {
    requiredPartialStructs.add(partialMatch[1]);
    return partialKotlinName(partialMatch[1]);
  }

  // Enum member union: EnumName.A | EnumName.B | ...
  const enumUnionMatch = tsType.match(/^(\w+)\.\w+(\s*\|\s*\1\.\w+)*$/);
  if (enumUnionMatch) return enumUnionMatch[1];

  // Single enum member: EnumName.Value
  const enumMemberMatch = tsType.match(/^(\w+)\.(\w+)$/);
  if (enumMemberMatch) return enumMemberMatch[1];

  // String literal: 'value'
  if (tsType.startsWith("'") && tsType.endsWith("'")) return 'String';

  // String literal union: 'a' | 'b' | ...
  if (/^'[^']*'(\s*\|\s*'[^']*')+$/.test(tsType)) return 'String';

  // Inline object type → JsonElement fallback
  if (tsType.startsWith('{')) return 'JsonElement';

  // Named type
  return tsType;
}

// ─── Property Extraction ─────────────────────────────────────────────────────

interface KotlinProp {
  name: string;       // Kotlin property name
  wireName: string;   // JSON key
  type: string;       // Kotlin type
  optional: boolean;  // emit `= null` default
  doc: string;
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

/** Recursively collect all properties from an interface, flattening extends. */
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

/** Convert _meta → meta, otherwise keep as-is */
function kotlinPropName(tsPropName: string): string {
  if (tsPropName.startsWith('_')) return tsPropName.substring(1);
  return tsPropName;
}

/** Extract Kotlin properties from a TypeScript interface */
function extractProps(iface: InterfaceDeclaration, project: Project): KotlinProp[] {
  const allProps = getAllProperties(iface, project);
  const seen = new Set<string>();

  return allProps
    .filter(p => {
      const name = p.getName();
      if (seen.has(name)) return false;
      seen.add(name);
      return true;
    })
    .map(p => {
      const tsName = p.getName();
      const tsType = getPropertyType(p);
      let kt = mapType(tsType);
      // `@format float` overrides the default Long → Double for number properties.
      if (kt === 'Long' && hasFormatFloat(p)) {
        kt = 'Double';
      }
      const hasUnionUndefined = /\|\s*undefined/.test(tsType);
      const isOptional = p.hasQuestionToken() || hasUnionUndefined || kt.endsWith('?');
      const finalType = isOptional && !kt.endsWith('?') ? kt + '?' : kt;
      const kName = tsName.startsWith('_')
        ? kotlinPropName(tsName)
        : tsName.includes('_')
          ? snakeToCamel(tsName)
          : tsName;

      return {
        name: kotlinIdentifier(kName),
        wireName: tsName,
        type: finalType,
        optional: isOptional,
        doc: getPropertyDoc(p),
      };
    });
}

// ─── Doc emission ────────────────────────────────────────────────────────────

function emitKDoc(doc: string, indent = ''): string[] {
  if (!doc) return [];
  const lines = doc.split('\n');
  const out: string[] = [`${indent}/**`];
  for (const line of lines) {
    // Kotlin's tokenizer treats `/*` and `*/` as block-comment delimiters even
    // inside KDoc backtick spans, so `\`tools/*\`` would open a nested
    // comment that never closes. Insert a zero-width space (U+200B) to break
    // the token without changing the rendered output.
    const safe = line.trim().replace(/\/\*/g, '/\u200B*').replace(/\*\//g, '*\u200B/');
    out.push(safe ? `${indent} * ${safe}` : `${indent} *`);
  }
  out.push(`${indent} */`);
  return out;
}

// ─── Kotlin Enum Generation ──────────────────────────────────────────────────

function generateKotlinEnum(enumDecl: EnumDeclaration): string {
  const name = enumDecl.getName();
  const lines: string[] = [];
  const desc = getDocumentation(enumDecl);
  const values = enumDecl.getMembers().map(m => m.getValue());
  const isNumeric = values.every(v => typeof v === 'number');
  const isNonexhaustive = getEnumCompatibility(enumDecl) === 'nonexhaustive';

  // Bitset enums (`@bitset`) → `value class` so OR'd
  // combinations with unknown bits decode/encode losslessly.
  const isBitset = isBitsetEnum(enumDecl);

  if (desc) {
    lines.push(...emitKDoc(desc));
  }

  if (isBitset) {
    // Backed by `UInt`: the spec models these bitsets as unsigned 32-bit on the
    // wire (the .NET reference uses `uint`, e.g. `SessionStatus : uint`).
    // UInt holds the full uint32 range (0..4294967295) including the former
    // sign bit 2^31 (2147483648) as a positive value, so unknown forward-compat
    // bits round-trip faithfully. The companion serializer uses PrimitiveKind.INT
    // + toInt()/toUInt() to convert between the JSON number and UInt.
    // Verified by the shared round-trip corpus fixture
    // `005-session-status-unknown-bits-preserved` (numeric 2147483720).
    lines.push(`@Serializable(with = ${name}Serializer::class)`);
    lines.push('@JvmInline');
    lines.push(`value class ${name}(val rawValue: UInt) {`);
    lines.push(`    operator fun contains(other: ${name}): Boolean =`);
    lines.push('        (rawValue and other.rawValue) == other.rawValue');
    lines.push('');
    lines.push(`    infix fun or(other: ${name}): ${name} = ${name}(rawValue or other.rawValue)`);
    lines.push(`    infix fun and(other: ${name}): ${name} = ${name}(rawValue and other.rawValue)`);
    lines.push('');
    lines.push('    companion object {');
    for (const member of enumDecl.getMembers()) {
      const memberName = toScreamingSnake(member.getName());
      const value = member.getValue();
      const memberDoc = member.getJsDocs()[0]?.getDescription().trim();
      if (memberDoc) {
        lines.push(...emitKDoc(memberDoc, '        '));
      }
      lines.push(`        val ${memberName}: ${name} = ${name}(${value}u)`);
    }
    lines.push('    }');
    lines.push('}');
    lines.push('');
    // Companion serializer. Bitset wire format is the raw unsigned 32-bit
    // integer. Encode via toLong() so the JSON number is always positive (a
    // UInt value ≥ 2^31 would serialize as a negative Int which is wrong).
    // Decode via decodeLong().toUInt() — decodeLong() accepts any 64-bit
    // integer from JSON, so values > Int.MAX_VALUE (e.g. 2147483720) parse
    // correctly; toUInt() then truncates to the expected 32-bit range.
    lines.push(`internal object ${name}Serializer : KSerializer<${name}> {`);
    lines.push(`    override val descriptor: SerialDescriptor =`);
    lines.push(`        PrimitiveSerialDescriptor("${name}", PrimitiveKind.LONG)`);
    lines.push(`    override fun serialize(encoder: Encoder, value: ${name}) {`);
    lines.push('        encoder.encodeLong(value.rawValue.toLong())');
    lines.push('    }');
    lines.push(`    override fun deserialize(decoder: Decoder): ${name} =`);
    lines.push(`        ${name}(decoder.decodeLong().toUInt())`);
    lines.push('}');
    return lines.join('\n');
  }

  if (isNonexhaustive) {
    const rawType = isNumeric ? 'Long' : 'String';
    const primitiveKind = isNumeric ? 'PrimitiveKind.LONG' : 'PrimitiveKind.STRING';
    const encode = isNumeric ? 'encoder.encodeLong(value.rawValue)' : 'encoder.encodeString(value.rawValue)';
    const decode = isNumeric ? 'decoder.decodeLong()' : 'decoder.decodeString()';
    lines.push(`@Serializable(with = ${name}Serializer::class)`);
    lines.push('@JvmInline');
    lines.push(`value class ${name}(val rawValue: ${rawType}) {`);
    lines.push('    companion object {');
    for (const member of enumDecl.getMembers()) {
      const memberName = toScreamingSnake(member.getName());
      const memberDoc = member.getJsDocs()[0]?.getDescription().trim();
      if (memberDoc) {
        lines.push(...emitKDoc(memberDoc, '        '));
      }
      lines.push(`        val ${memberName}: ${name} = ${name}(${JSON.stringify(member.getValue())})`);
    }
    lines.push('    }');
    lines.push('}');
    lines.push('');
    lines.push(`internal object ${name}Serializer : KSerializer<${name}> {`);
    lines.push(`    override val descriptor: SerialDescriptor =`);
    lines.push(`        PrimitiveSerialDescriptor("${name}", ${primitiveKind})`);
    lines.push(`    override fun serialize(encoder: Encoder, value: ${name}) {`);
    lines.push(`        ${encode}`);
    lines.push('    }');
    lines.push(`    override fun deserialize(decoder: Decoder): ${name} =`);
    lines.push(`        ${name}(${decode})`);
    lines.push('}');
    return lines.join('\n');
  }

  lines.push('@Serializable');
  lines.push(`enum class ${name} {`);

  const members = enumDecl.getMembers();
  members.forEach((member, idx) => {
    const memberName = toScreamingSnake(member.getName());
    const value = member.getValue();
    const memberDoc = member.getJsDocs()[0]?.getDescription().trim();
    if (memberDoc) {
      lines.push(...emitKDoc(memberDoc, '    '));
    }
    lines.push(`    @SerialName(${JSON.stringify(String(value))})`);
    const trailing = idx === members.length - 1 ? '' : ',';
    lines.push(`    ${memberName}${trailing}`);
  });

  lines.push('}');
  return lines.join('\n');
}

// ─── Kotlin Data Class Generation ────────────────────────────────────────────

function generateKotlinDataClass(
  ktName: string,
  props: KotlinProp[],
): string {
  const lines: string[] = [];

  lines.push('@Serializable');

  if (props.length === 0) {
    lines.push(`class ${ktName}`);
    return lines.join('\n');
  }

  lines.push(`data class ${ktName}(`);

  props.forEach((p, idx) => {
    if (p.doc) {
      lines.push(...emitKDoc(p.doc, '    '));
    }
    if (p.name !== p.wireName) {
      lines.push(`    @SerialName(${JSON.stringify(p.wireName)})`);
    }
    const defaultVal = p.optional ? ' = null' : '';
    const trailing = idx === props.length - 1 ? '' : ',';
    lines.push(`    val ${p.name}: ${p.type}${defaultVal}${trailing}`);
  });

  lines.push(')');
  return lines.join('\n');
}

function generatePreservingKotlinDataClass(name: string, props: KotlinProp[]): string {
  const declaration = generateKotlinDataClass(name, props)
    .replace('@Serializable', `@KeepGeneratedSerializer\n@Serializable(with = ${name}Serializer::class)`)
    .replace(/\n\)$/, ',\n    @Transient\n    val extra: Map<String, JsonElement> = emptyMap()\n)');
  return `${declaration}

internal object ${name}Serializer : UnknownMembersSerializer<${name}>(
    ${name}.generatedSerializer(),
    { it.extra },
    { value, extra -> value.copy(extra = extra) },
)`;
}

// ─── Discriminated Union Generation ──────────────────────────────────────────

interface UnionVariant {
  caseName: string;     // sealed-interface implementor name (PascalCase)
  structName: string;   // data class to wrap
  discriminantValue: string;
}

interface UnionConfig {
  name: string;
  discriminantField: string;
  variants: UnionVariant[];
  /**
   * Forward-compat catch-all. When `true`, the generator emits an extra
   * `${name}Unknown(val raw: JsonObject)` value class and routes any unknown
   * discriminator into it (rather than throwing). The raw `JsonObject` is
   * captured at decode time and re-emitted unchanged on serialize so unknown
   * future variants round-trip through this client without losing fields.
   *
   * Mirrors the `unknown: true` flag on `scripts/generate-rust.ts`'s
   * `UnionConfig`, which emits a parallel `Unknown(serde_json::Value)` variant
   * on the same set of state-channel unions.
   */
  unknown?: boolean;
  /** Discriminator enum when a generated wrapper lacks the field itself. */
  discriminatorEnum?: string;
  /** Force the sealed case's discriminator when serializing its payload. */
  injectDiscriminantOnSerialize?: boolean;
}

/**
 * Emit a discriminated union with a custom serializer that matches the Swift
 * generator: each variant data class wraps the corresponding TS interface
 * and is responsible for its own discriminator field on the wire.
 *
 * Multiple discriminant wire values may map to the same `structName` (e.g.
 * `ChatInputQuestion` accepts both "number" and "integer" → the same
 * `ChatInputNumberQuestion` data class). We deduplicate variants by
 * `structName` for the sealed-interface declaration but preserve every entry
 * in the deserializer switch.
 */
function generateDiscriminatedUnion(project: Project, config: UnionConfig): string {
  const unknown = discriminatedUnionAllowsUnknown(
    project,
    config.discriminantField,
    config.variants.map(variant => variant.structName),
    config.unknown,
    config.discriminatorEnum,
  );
  const lines: string[] = [];

  lines.push(`@Serializable(with = ${config.name}Serializer::class)`);
  lines.push(`sealed interface ${config.name}`);
  lines.push('');

  // Deduplicate by structName for the wrapper variants — multiple discriminant
  // values may share a single underlying data class.
  const byStruct = new Map<string, UnionVariant>();
  for (const v of config.variants) {
    if (!byStruct.has(v.structName)) byStruct.set(v.structName, v);
  }

  for (const v of byStruct.values()) {
    lines.push(`@JvmInline`);
    lines.push(`value class ${config.name}${v.caseName}(val value: ${v.structName}) : ${config.name}`);
  }
  if (unknown) {
    lines.push(`/**`);
    lines.push(` * Forward-compat catch-all for unknown ${config.name} discriminators.`);
    lines.push(' *');
    lines.push(' * Older clients may receive newer wire variants they don\'t recognise; capturing');
    lines.push(' * the raw `JsonObject` lets such payloads round-trip through the client unchanged.');
    lines.push(' * Reducers handle this variant conservatively on a per-union basis (typically');
    lines.push(' * as a no-op, but see `Reducers.kt` for the exact treatment).');
    lines.push(' */');
    lines.push(`@JvmInline`);
    lines.push(`value class ${config.name}Unknown(val raw: JsonObject) : ${config.name}`);
  }
  lines.push('');

  // Custom KSerializer
  lines.push(`internal object ${config.name}Serializer : KSerializer<${config.name}> {`);
  lines.push(`    override val descriptor: SerialDescriptor =`);
  lines.push(`        buildClassSerialDescriptor("${config.name}")`);
  lines.push('');
  lines.push(`    override fun deserialize(decoder: Decoder): ${config.name} {`);
  lines.push('        val input = decoder as? JsonDecoder');
  lines.push(`            ?: error("${config.name} can only be deserialized from JSON")`);
  lines.push('        val element = input.decodeJsonElement()');
  lines.push('        val obj = element as? JsonObject');
  lines.push(`            ?: error("Expected JsonObject for ${config.name}")`);
  lines.push(`        val discriminant = (obj[${JSON.stringify(config.discriminantField)}] as? JsonPrimitive)?.content`);
  if (unknown) {
    lines.push(`            ?: return ${config.name}Unknown(obj)`);
  } else {
    lines.push(`            ?: error("Missing ${config.discriminantField} discriminator on ${config.name}")`);
  }
  lines.push('        return when (discriminant) {');
  for (const v of config.variants) {
    const variantClass = `${config.name}${(byStruct.get(v.structName) ?? v).caseName}`;
    lines.push(`            ${JSON.stringify(v.discriminantValue)} -> ${variantClass}(input.json.decodeFromJsonElement(${v.structName}.serializer(), element))`);
  }
  if (unknown) {
    lines.push(`            else -> ${config.name}Unknown(obj)`);
  } else {
    lines.push(`            else -> error("Unknown ${config.name} discriminator: $discriminant")`);
  }
  lines.push('        }');
  lines.push('    }');
  lines.push('');
  lines.push(`    override fun serialize(encoder: Encoder, value: ${config.name}) {`);
  lines.push('        val output = encoder as? JsonEncoder');
  lines.push(`            ?: error("${config.name} can only be serialized to JSON")`);
  lines.push('        val element: JsonElement = when (value) {');
  for (const v of byStruct.values()) {
    const variantClass = `${config.name}${v.caseName}`;
    lines.push(`            is ${variantClass} -> output.json.encodeToJsonElement(${v.structName}.serializer(), value.value)`);
  }
  if (unknown) {
    lines.push(`            is ${config.name}Unknown -> value.raw`);
  }
  lines.push('        }');
  if (config.injectDiscriminantOnSerialize) {
    lines.push('        val encodedObject = element.jsonObject.toMutableMap()');
    lines.push('        val discriminant = when (value) {');
    for (const v of byStruct.values()) {
      lines.push(`            is ${config.name}${v.caseName} -> ${JSON.stringify(v.discriminantValue)}`);
    }
    if (unknown) {
      lines.push(`            is ${config.name}Unknown -> null`);
    }
    lines.push('        }');
    lines.push(`        if (discriminant != null) encodedObject[${JSON.stringify(config.discriminantField)}] = JsonPrimitive(discriminant)`);
    lines.push('        output.encodeJsonElement(JsonObject(encodedObject))');
  } else {
    lines.push('        output.encodeJsonElement(element)');
  }
  lines.push('    }');
  lines.push('}');

  return lines.join('\n');
}

// ─── Interface → Kotlin data class (auto from project) ───────────────────────

/**
 * Discriminator fields dropped from generated data classes because a
 * hand-rolled union serializer decodes and injects them instead.
 */
const OMITTED_PROPS: Record<string, readonly string[]> = {
  MaterializedTurn: ['isDeferred'],
  DeferredTurn: ['isDeferred'],
};

/**
 * Pinned constructor parameter order (by wire name) for data classes whose
 * fields moved into a `*Base` interface, keeping positional constructors
 * source-compatible.
 */
const PROP_ORDER: Record<string, readonly string[]> = {
  MaterializedTurn: ['id', 'startedAt', 'duration', 'message', 'responseParts', 'usage', 'state'],
};

function orderProps(tsInterfaceName: string, props: KotlinProp[]): KotlinProp[] {
  const order = PROP_ORDER[tsInterfaceName];
  if (!order) return props;
  const rank = (p: KotlinProp) => {
    const idx = order.indexOf(p.wireName);
    if (idx < 0) throw new Error(`PROP_ORDER.${tsInterfaceName} is missing ${p.wireName}`);
    return idx;
  };
  return [...props].sort((a, b) => rank(a) - rank(b));
}

function generateDataClassFromInterface(
  project: Project,
  tsInterfaceName: string,
  ktNameOverride?: string,
): string {
  const iface = findInterface(project, tsInterfaceName);
  if (!iface) throw new Error(`Interface ${tsInterfaceName} not found`);
  const name = ktNameOverride ?? tsInterfaceName;
  const omitted = OMITTED_PROPS[tsInterfaceName] ?? [];
  const props = orderProps(
    tsInterfaceName,
    extractProps(iface, project).filter(p => !omitted.includes(p.wireName)),
  );
  const declaration = preservesUnknownMembers(iface)
    ? generatePreservingKotlinDataClass(name, props)
    : generateKotlinDataClass(name, props);
  if (!readStability(iface)) return declaration;
  return `${emitKDoc(getDocumentation(iface)).join('\n')}\n${declaration}`;
}

function generateFixedChatSourceBranchKotlin(
  name: 'ForkChatSource' | 'SideChatSource',
  kindMember: 'FORK' | 'SIDE_CHAT',
  kindWire: 'fork' | 'sideChat',
  doc: string,
  turnIdDoc: string,
): string {
  const sideChatSelectionProps = name === 'SideChatSource'
    ? `${emitKDoc('Optional immutable selected-text snapshot to carry into the created side\nchat\'s origin.', '    ').join('\n')}
    val selection: SideChatSelection? = null,
`
    : '';
  const sideChatSelectionWireProps = name === 'SideChatSource'
    ? '    val selection: SideChatSelection? = null,\n'
    : '';
  const sideChatSelectionDecodeArg = name === 'SideChatSource'
    ? ', selection = wire.selection'
    : '';
  const sideChatSelectionEncodeArg = name === 'SideChatSource'
    ? ', selection = value.selection'
    : '';
  return `${emitKDoc(doc).join('\n')}
@Serializable(with = ${name}Serializer::class)
data class ${name}(
${emitKDoc('URI of the existing source chat.', '    ').join('\n')}
    val chat: URI,
${emitKDoc(turnIdDoc, '    ').join('\n')}
    val turnId: String,
${sideChatSelectionProps}
) {
    val kind: ChatSourceKind
        get() = ChatSourceKind.${kindMember}
}

@Serializable
private data class ${name}Wire(
    val kind: ChatSourceKind,
    val chat: URI,
    val turnId: String,
${sideChatSelectionWireProps})

internal object ${name}Serializer : KSerializer<${name}> {
    override val descriptor: SerialDescriptor = ${name}Wire.serializer().descriptor

    override fun deserialize(decoder: Decoder): ${name} {
        val input = decoder as? JsonDecoder
            ?: error("${name} can only be deserialized from JSON")
        val wire = input.json.decodeFromJsonElement(${name}Wire.serializer(), input.decodeJsonElement())
        if (wire.kind != ChatSourceKind.${kindMember}) {
            error("Expected ${name} kind ${kindWire}")
        }
        return ${name}(chat = wire.chat, turnId = wire.turnId${sideChatSelectionDecodeArg})
    }

    override fun serialize(encoder: Encoder, value: ${name}) {
        val output = encoder as? JsonEncoder
            ?: error("${name} can only be serialized to JSON")
        val element = output.json.encodeToJsonElement(
            ${name}Wire.serializer(),
            ${name}Wire(kind = ChatSourceKind.${kindMember}, chat = value.chat, turnId = value.turnId${sideChatSelectionEncodeArg}),
        )
        output.encodeJsonElement(element)
    }
}`;
}

/**
 * Emit a Kotlin counterpart for `Partial<T>`: same properties as `T` but with
 * every field forced nullable. The synthetic data class is referenced by
 * `mapType` via `partialKotlinName`.
 */
function generatePartialDataClassFromInterface(
  project: Project,
  tsInterfaceName: string,
): string {
  const iface = findInterface(project, tsInterfaceName);
  if (!iface) throw new Error(`Interface ${tsInterfaceName} not found`);
  const props = extractProps(iface, project).map(p => ({
    ...p,
    optional: true,
    type: p.type.endsWith('?') ? p.type : `${p.type}?`,
  }));
  return generateKotlinDataClass(partialKotlinName(tsInterfaceName), props);
}

// ─── Hand-written types ──────────────────────────────────────────────────────

function generateStringOrMarkdown(): string {
  return `/**
 * A value that is either a plain string or a markdown-formatted string.
 */
@Serializable(with = StringOrMarkdownSerializer::class)
sealed interface StringOrMarkdown {
    @JvmInline value class Plain(val value: String) : StringOrMarkdown
    @JvmInline value class Markdown(val value: String) : StringOrMarkdown
}

internal object StringOrMarkdownSerializer : KSerializer<StringOrMarkdown> {
    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("StringOrMarkdown")

    override fun deserialize(decoder: Decoder): StringOrMarkdown {
        val input = decoder as? JsonDecoder
            ?: error("StringOrMarkdown can only be deserialized from JSON")
        return when (val element = input.decodeJsonElement()) {
            is JsonPrimitive -> {
                val str = element.contentOrNull
                    ?: error("Expected string primitive for StringOrMarkdown")
                StringOrMarkdown.Plain(str)
            }
            is JsonObject -> {
                val markdown = (element["markdown"] as? JsonPrimitive)?.contentOrNull
                    ?: error("StringOrMarkdown object form requires \\\"markdown\\\" string")
                StringOrMarkdown.Markdown(markdown)
            }
            else -> error("StringOrMarkdown must be a string or { markdown: string } object")
        }
    }

    override fun serialize(encoder: Encoder, value: StringOrMarkdown) {
        val output = encoder as? JsonEncoder
            ?: error("StringOrMarkdown can only be serialized to JSON")
        val element: JsonElement = when (value) {
            is StringOrMarkdown.Plain -> JsonPrimitive(value.value)
            is StringOrMarkdown.Markdown -> buildJsonObject {
                put("markdown", JsonPrimitive(value.value))
            }
        }
        output.encodeJsonElement(element)
    }
}`;
}

function generateToolInput(): string {
  return `/**
 * Raw tool input represented inline or by content reference.
 */
@Serializable(with = ToolInputSerializer::class)
sealed interface ToolInput {
    @JvmInline value class Inline(val value: String) : ToolInput
    @JvmInline value class ContentReference(val value: ContentRef) : ToolInput
}

internal object ToolInputSerializer : KSerializer<ToolInput> {
    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("ToolInput")

    override fun deserialize(decoder: Decoder): ToolInput {
        val input = decoder as? JsonDecoder
            ?: error("ToolInput can only be deserialized from JSON")
        return when (val element = input.decodeJsonElement()) {
            is JsonPrimitive -> ToolInput.Inline(
                element.contentOrNull ?: error("ToolInput string must not be null"),
            )
            is JsonObject -> ToolInput.ContentReference(
                input.json.decodeFromJsonElement(ContentRef.serializer(), element),
            )
            else -> error("ToolInput must be a string or ContentRef object")
        }
    }

    override fun serialize(encoder: Encoder, value: ToolInput) {
        val output = encoder as? JsonEncoder
            ?: error("ToolInput can only be serialized to JSON")
        val element = when (value) {
            is ToolInput.Inline -> JsonPrimitive(value.value)
            is ToolInput.ContentReference ->
                output.json.encodeToJsonElement(ContentRef.serializer(), value.value)
        }
        output.encodeJsonElement(element)
    }
}`;
}

function generateSnapshotState(): string {
  return `/**
 * The state payload of a snapshot.
 */
@Serializable(with = SnapshotStateSerializer::class)
sealed interface SnapshotState {
    @JvmInline value class Empty(val value: EmptyState) : SnapshotState
    @JvmInline value class Root(val value: RootState) : SnapshotState
    @JvmInline value class Session(val value: SessionState) : SnapshotState
    @JvmInline value class Chat(val value: ChatState) : SnapshotState
    @JvmInline value class Canvas(val value: CanvasState) : SnapshotState
    @JvmInline value class Terminal(val value: TerminalState) : SnapshotState
    @JvmInline value class Changeset(val value: ChangesetState) : SnapshotState
    @JvmInline value class ResourceWatch(val value: ResourceWatchState) : SnapshotState
    @JvmInline value class Annotations(val value: AnnotationsState) : SnapshotState
    @JvmInline value class Automations(val value: AutomationState) : SnapshotState
    @JvmInline value class AutomationRun(val value: AutomationRunState) : SnapshotState
    @JvmInline value class Search(val value: SearchState) : SnapshotState
    @JvmInline value class ModelResponse(val value: ModelResponseState) : SnapshotState
    /** A state that this version does not recognize, kept as raw JSON so it re-encodes unchanged. */
    @JvmInline value class Unknown(val raw: JsonObject) : SnapshotState
}

internal object SnapshotStateSerializer : KSerializer<SnapshotState> {
    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("SnapshotState")

    override fun deserialize(decoder: Decoder): SnapshotState {
        val input = decoder as? JsonDecoder
            ?: error("SnapshotState can only be deserialized from JSON")
        val element = input.decodeJsonElement()
        val obj = element as? JsonObject
            ?: error("Expected JsonObject for SnapshotState")
        // Try the most distinctive shape first. AutomationRunState has required
        // \`automation\`, \`origin\`, and \`sessions\`; AutomationState has
        // required \`entries\`; SearchState has required \`query\` +
        // \`results\` and ModelResponseState has required \`parts\` +
        // \`lifecycle\` (both checked before session, because they also have a
        // required \`lifecycle\`); SessionState has required
        // \`lifecycle\`; ChatState has required \`turns\`; ChangesetState has
        // required \`status\` + \`files\`; ResourceWatchState has required
        // \`root\` + \`recursive\`; AnnotationsState has required \`annotations\`
        // (checked after session, whose optional annotations summary reuses the
        // key); TerminalState has required \`content\`; RootState is the
        // catch-all.
        // An object with no members is an empty state, used by channels whose state has no fields.
        return when {
            obj.isEmpty() -> SnapshotState.Empty(input.json.decodeFromJsonElement(EmptyState.serializer(), element))
            obj.containsKey("automation") && obj.containsKey("origin") && obj.containsKey("sessions") ->
                SnapshotState.AutomationRun(input.json.decodeFromJsonElement(AutomationRunState.serializer(), element))
            obj.containsKey("entries") ->
                SnapshotState.Automations(input.json.decodeFromJsonElement(AutomationState.serializer(), element))
            obj.containsKey("query") && obj.containsKey("results") ->
                SnapshotState.Search(input.json.decodeFromJsonElement(SearchState.serializer(), element))
            obj.containsKey("parts") && obj.containsKey("lifecycle") ->
                SnapshotState.ModelResponse(input.json.decodeFromJsonElement(ModelResponseState.serializer(), element))
            obj.containsKey("lifecycle") -> SnapshotState.Session(input.json.decodeFromJsonElement(SessionState.serializer(), element))
            obj.containsKey("turns") -> SnapshotState.Chat(input.json.decodeFromJsonElement(ChatState.serializer(), element))
            obj.containsKey("instanceId") && obj.containsKey("extensionId") && obj.containsKey("canvasId") ->
                SnapshotState.Canvas(input.json.decodeFromJsonElement(CanvasState.serializer(), element))
            obj.containsKey("status") && obj.containsKey("files") ->
                SnapshotState.Changeset(input.json.decodeFromJsonElement(ChangesetState.serializer(), element))
            obj.containsKey("root") && obj.containsKey("recursive") ->
                SnapshotState.ResourceWatch(input.json.decodeFromJsonElement(ResourceWatchState.serializer(), element))
            obj.containsKey("annotations") ->
                SnapshotState.Annotations(input.json.decodeFromJsonElement(AnnotationsState.serializer(), element))
            obj.containsKey("content") ->
                SnapshotState.Terminal(input.json.decodeFromJsonElement(TerminalState.serializer(), element))
            obj.containsKey("agents") -> SnapshotState.Root(input.json.decodeFromJsonElement(RootState.serializer(), element))
            // A state from a later protocol version: keep it rather than fail.
            else -> SnapshotState.Unknown(obj)
        }
    }

    override fun serialize(encoder: Encoder, value: SnapshotState) {
        val output = encoder as? JsonEncoder
            ?: error("SnapshotState can only be serialized to JSON")
        val element: JsonElement = when (value) {
            is SnapshotState.Empty -> output.json.encodeToJsonElement(EmptyState.serializer(), value.value)
            is SnapshotState.Root -> output.json.encodeToJsonElement(RootState.serializer(), value.value)
            is SnapshotState.Session -> output.json.encodeToJsonElement(SessionState.serializer(), value.value)
            is SnapshotState.Chat -> output.json.encodeToJsonElement(ChatState.serializer(), value.value)
            is SnapshotState.Canvas -> output.json.encodeToJsonElement(CanvasState.serializer(), value.value)
            is SnapshotState.Terminal -> output.json.encodeToJsonElement(TerminalState.serializer(), value.value)
            is SnapshotState.Changeset -> output.json.encodeToJsonElement(ChangesetState.serializer(), value.value)
            is SnapshotState.ResourceWatch -> output.json.encodeToJsonElement(ResourceWatchState.serializer(), value.value)
            is SnapshotState.Annotations -> output.json.encodeToJsonElement(AnnotationsState.serializer(), value.value)
            is SnapshotState.Automations -> output.json.encodeToJsonElement(AutomationState.serializer(), value.value)
            is SnapshotState.AutomationRun -> output.json.encodeToJsonElement(AutomationRunState.serializer(), value.value)
            is SnapshotState.Search -> output.json.encodeToJsonElement(SearchState.serializer(), value.value)
            is SnapshotState.ModelResponse -> output.json.encodeToJsonElement(ModelResponseState.serializer(), value.value)
            is SnapshotState.Unknown -> value.raw
        }
        output.encodeJsonElement(element)
    }
}`;
}

/**
 * `Turn = MaterializedTurn | DeferredTurn`, discriminated by the boolean
 * `isDeferred`. `true` decodes as [Turn.Deferred]; absent, `false`, or any
 * other value decodes as [Turn.Materialized]. Neither variant data class
 * carries `isDeferred`; the serializer injects `"isDeferred": true` when
 * encoding a deferred turn. The shared `TurnBase` fields are exposed on the
 * sealed interface so callers can read them without matching.
 */
function generateTurnKotlin(project: Project): string {
  const base = findInterface(project, 'TurnBase');
  if (!base) throw new Error('Interface TurnBase not found');
  const baseProps = extractProps(base, project);
  const alias = project.getSourceFiles().map(sf => sf.getTypeAlias('Turn')).find(a => a);
  if (!alias) throw new Error('Type alias Turn not found');
  const doc = getDocumentation(alias);
  const overrides = baseProps
    .map(p => `        override val ${p.name}: ${p.type} get() = value.${p.name}`)
    .join('\n');
  return `${emitKDoc(doc).join('\n')}
@Serializable(with = TurnSerializer::class)
sealed interface Turn {
${baseProps.map(p => [...emitKDoc(p.doc, '    '), `    val ${p.name}: ${p.type}`].join('\n')).join('\n')}

    /** A [MaterializedTurn] carrying its full response. */
    @JvmInline value class Materialized(val value: MaterializedTurn) : Turn {
${overrides}
    }

    /** A [DeferredTurn] whose response has not been sent yet. */
    @JvmInline value class Deferred(val value: DeferredTurn) : Turn {
${overrides}
    }
}

internal object TurnSerializer : KSerializer<Turn> {
    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("Turn")

    override fun deserialize(decoder: Decoder): Turn {
        val input = decoder as? JsonDecoder
            ?: error("Turn can only be deserialized from JSON")
        val element = input.decodeJsonElement()
        val obj = element as? JsonObject
            ?: error("Expected JsonObject for Turn")
        val isDeferred = (obj["isDeferred"] as? JsonPrimitive)?.let { !it.isString && it.content == "true" } == true
        return if (isDeferred) {
            Turn.Deferred(input.json.decodeFromJsonElement(DeferredTurn.serializer(), element))
        } else {
            Turn.Materialized(input.json.decodeFromJsonElement(MaterializedTurn.serializer(), element))
        }
    }

    override fun serialize(encoder: Encoder, value: Turn) {
        val output = encoder as? JsonEncoder
            ?: error("Turn can only be serialized to JSON")
        val element: JsonElement = when (value) {
            is Turn.Materialized -> output.json.encodeToJsonElement(MaterializedTurn.serializer(), value.value)
            is Turn.Deferred -> JsonObject(
                output.json.encodeToJsonElement(DeferredTurn.serializer(), value.value).jsonObject +
                    ("isDeferred" to JsonPrimitive(true)),
            )
        }
        output.encodeJsonElement(element)
    }
}`;
}

function generateToolResultContentUnion(): string {
  return `@Serializable(with = ToolResultContentSerializer::class)
sealed interface ToolResultContent {
    @JvmInline value class Text(val value: ToolResultTextContent) : ToolResultContent
    @JvmInline value class EmbeddedResource(val value: ToolResultEmbeddedResourceContent) : ToolResultContent
    @JvmInline value class Resource(val value: ToolResultResourceContent) : ToolResultContent
    @JvmInline value class FileEdit(val value: ToolResultFileEditContent) : ToolResultContent
    @JvmInline value class Terminal(val value: ToolResultTerminalContent) : ToolResultContent
    @JvmInline value class Subagent(val value: ToolResultSubagentContent) : ToolResultContent

    /**
     * Forward-compat catch-all for unknown ToolResultContent types.
     *
     * Older clients may receive newer wire variants they don't recognise; capturing
     * the raw \`JsonObject\` lets such payloads round-trip through the client unchanged.
     */
    @JvmInline value class Unknown(val raw: JsonObject) : ToolResultContent
}

internal object ToolResultContentSerializer : KSerializer<ToolResultContent> {
    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("ToolResultContent")

    override fun deserialize(decoder: Decoder): ToolResultContent {
        val input = decoder as? JsonDecoder
            ?: error("ToolResultContent can only be deserialized from JSON")
        val element = input.decodeJsonElement()
        val obj = element as? JsonObject
            ?: error("Expected JsonObject for ToolResultContent")
        val type = (obj["type"] as? JsonPrimitive)?.contentOrNull
            ?: return ToolResultContent.Unknown(obj)
        return when (type) {
            "text" -> ToolResultContent.Text(input.json.decodeFromJsonElement(ToolResultTextContent.serializer(), element))
            "embeddedResource" -> ToolResultContent.EmbeddedResource(input.json.decodeFromJsonElement(ToolResultEmbeddedResourceContent.serializer(), element))
            "resource" -> ToolResultContent.Resource(input.json.decodeFromJsonElement(ToolResultResourceContent.serializer(), element))
            "fileEdit" -> ToolResultContent.FileEdit(input.json.decodeFromJsonElement(ToolResultFileEditContent.serializer(), element))
            "terminal" -> ToolResultContent.Terminal(input.json.decodeFromJsonElement(ToolResultTerminalContent.serializer(), element))
            "subagent" -> ToolResultContent.Subagent(input.json.decodeFromJsonElement(ToolResultSubagentContent.serializer(), element))
            else -> ToolResultContent.Unknown(obj)
        }
    }

    override fun serialize(encoder: Encoder, value: ToolResultContent) {
        val output = encoder as? JsonEncoder
            ?: error("ToolResultContent can only be serialized to JSON")
        val element: JsonElement = when (value) {
            is ToolResultContent.Text -> output.json.encodeToJsonElement(ToolResultTextContent.serializer(), value.value)
            is ToolResultContent.EmbeddedResource -> output.json.encodeToJsonElement(ToolResultEmbeddedResourceContent.serializer(), value.value)
            is ToolResultContent.Resource -> output.json.encodeToJsonElement(ToolResultResourceContent.serializer(), value.value)
            is ToolResultContent.FileEdit -> output.json.encodeToJsonElement(ToolResultFileEditContent.serializer(), value.value)
            is ToolResultContent.Terminal -> output.json.encodeToJsonElement(ToolResultTerminalContent.serializer(), value.value)
            is ToolResultContent.Subagent -> output.json.encodeToJsonElement(ToolResultSubagentContent.serializer(), value.value)
            is ToolResultContent.Unknown -> value.raw
        }
        output.encodeJsonElement(element)
    }
}`;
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
  'ToolCallCancellationReason', 'ConfirmationOptionKind',
  'ToolCallContributorKind',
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

const STATE_STRUCTS = [
  'TcpConnectionsCapability',
  'ChannelReceiveLimits',
  'ChannelFlowControl', 'ResumedChannelSubscription',
  'Icon', 'ProtectedResourceMetadata', 'RootState', 'RootConfigState', 'AgentInfo',
  'AgentCapabilities',
  'MultipleChatsCapability',
  'MultipleWorkingDirectoriesCapability',
  'ModelSourceRegistrationCapability', 'ModelSourceFormatInfo', 'ModelSource', 'ModelSourceRegistration', 'ModelSourceStartingState',
  'ModelSourceReadyState', 'ModelSourceAuthRequirement', 'ModelSourceAuthRequiredState',
  'ModelSourceErrorState',
  'SessionModelInfo', 'ModelResponsesCapability', 'ModelSelection', 'AgentSelection', 'ConfigPropertySchema', 'ConfigSchema',
  'PendingMessage', 'ChatState', 'ChatSummary', 'SideChatSelection', 'SessionState', 'SessionActiveClient',
  'BackgroundShellWork', 'BackgroundSubagentWork',
  'CanvasReference', 'CanvasState',
  'SessionChatInputRequest', 'SessionToolConfirmationRequest', 'SessionToolClientExecutionRequest',
  'SessionToolAuthenticationRequest',
  'SessionSummary', 'SessionChatSummary', 'ChangesSummary', 'ProjectInfo', 'SessionConfigState', 'ChatConfigState', 'MaterializedTurn', 'DeferredTurn', 'ActiveTurn', 'Message',
  'MessageOrigin',
  'ChatInputOption',
  'ChatInputTextAnswerValue', 'ChatInputNumberAnswerValue',
  'ChatInputBooleanAnswerValue', 'ChatInputSelectedAnswerValue',
  'ChatInputSelectedManyAnswerValue', 'ChatInputAnswered',
  'ChatInputSkipped',
  'ChatInputTextQuestion',
  'ChatInputNumberQuestion', 'ChatInputBooleanQuestion',
  'ChatInputSingleSelectQuestion', 'ChatInputMultiSelectQuestion',
  'ChatInputRequest',
  'TextPosition', 'TextRange', 'TextSelection',
  'SimpleMessageAttachment', 'MessageEmbeddedResourceAttachment', 'MessageResourceAttachment',
  'MessageAnnotationsAttachment', 'MessageChatAttachment',
  'MarkdownResponsePart', 'ContentRef',
  'ResourceResponsePart', 'ToolCallResponsePart', 'ReasoningResponsePart',
  'SystemNotificationResponsePart', 'InputRequestResponsePart',
  'ErrorResponsePart',
  'ToolCallResult', 'ToolCallStreamingState',
  'ToolCallPendingConfirmationState', 'ToolCallRunningState', 'ToolCallAuthRequiredState',
  'ToolCallPendingResultConfirmationState', 'ToolCallCompletedState',
  'ToolCallCancelledState', 'ToolCallRiskAssessmentLoadingState',
  'ToolCallRiskAssessmentCompleteState', 'ConfirmationOption',
  'ToolDefinition', 'ToolAnnotations',
  'ToolResultTextContent', 'ToolResultEmbeddedResourceContent',
  'ToolResultResourceContent', 'ToolResultFileEditContent',
  'ToolResultTerminalContent',
  'ToolResultSubagentContent',
  'CustomizationLoadingState', 'CustomizationLoadedState',
  'CustomizationDegradedState', 'CustomizationErrorState',
  'PluginCustomization', 'ClientPluginCustomization', 'DirectoryCustomization',
  'AgentCustomization', 'SkillCustomization', 'PromptCustomization',
  'RuleCustomization', 'HookCustomization', 'McpServerCustomization',
  'McpServerCustomizationApps', 'AhpMcpUiHostCapabilities',
  'McpServerStartingState', 'McpServerReadyState', 'McpServerAuthRequiredState',
  'McpServerErrorState', 'McpServerStoppedState', 'McpOAuthClient', 'McpAuthRequirement',
  'ToolCallClientContributor', 'ToolCallMcpContributor',
  'FileEditSide', 'FileEditDiffStats', 'FileEdit', 'FileEditCollection',
  'TerminalCommandResult', 'TerminalInfo',
  'TerminalClientClaim', 'TerminalSessionClaim',
  'TerminalRunningLifecycleState', 'TerminalExitedLifecycleState', 'TerminalState',
  'TerminalUnclassifiedPart', 'TerminalCommandPart',
  'UsageInfo', 'ErrorInfo', 'Snapshot', 'EmptyState',
  'Changeset', 'ChangesetCapabilities', 'ChangesetState', 'ChangesetFile', 'ChangesetOperation',
  'AnnotationsSummary', 'AnnotationsState', 'AnnotationOrigin', 'Annotation', 'AnnotationEntry',
  'TelemetryCapabilities',
  'ResourceWatchState', 'ResourceChange',
  'AutomationSessionOrigin', 'AutomationSchedule',
  'AutomationScheduleTrigger', 'AutomationEventTrigger', 'AutomationOneTimeTrigger',
  'AutomationTriggerEventDefinition', 'AutomationTriggerDefinition',
  'AutomationSessionTemplate', 'AutomationDefinition',
  'AutomationDefinitionPatch',
  'AutomationAfterRunsCondition', 'AutomationAfterDateCondition',
  'AutomationNewSessionTarget', 'AutomationPreviousSessionTarget',
  'AutomationChatTarget',
  'AutomationEntry', 'AutomationState',
  'AutomationManualRunOrigin', 'AutomationTriggeredRunOrigin',
  'AutomationPendingRunLifecycle', 'AutomationRunningRunLifecycle',
  'AutomationCompletedRunLifecycle',
  'AutomationFailedRunLifecycle', 'AutomationCancelledRunLifecycle',
  'AutomationRunSummary', 'AutomationRunState',
  'SearchCapability', 'SearchQuery',
  'FileNamesSearchTarget', 'FileTextSearchTarget', 'SessionsSearchTarget', 'ChatMessagesSearchTarget',
  'SearchHighlight', 'SearchMatch',
  'FileNameSearchResult', 'FileTextSearchResult', 'SessionSearchResult', 'ChatMessageSearchResult',
  'SearchPendingLifecycleState', 'SearchRunningLifecycleState', 'SearchCompletedLifecycleState', 'SearchFailedLifecycleState',
  'SearchState',
  'ModelSystemMessage', 'ModelUserMessage', 'ModelAssistantMessage',
  'ModelToolCall', 'ModelToolCallResponsePart',
  'ModelTextPart', 'ModelDataPart', 'ModelToolResultPart',
  'ModelResponseRunningLifecycleState', 'ModelResponseCompletedLifecycleState', 'ModelResponseFailedLifecycleState',
  'ModelResponseState',
];

const RESPONSE_PART_UNION: UnionConfig = {
  name: 'ResponsePart',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Markdown', structName: 'MarkdownResponsePart', discriminantValue: 'markdown' },
    { caseName: 'ContentRef', structName: 'ResourceResponsePart', discriminantValue: 'contentRef' },
    { caseName: 'ToolCall', structName: 'ToolCallResponsePart', discriminantValue: 'toolCall' },
    { caseName: 'Reasoning', structName: 'ReasoningResponsePart', discriminantValue: 'reasoning' },
    { caseName: 'SystemNotification', structName: 'SystemNotificationResponsePart', discriminantValue: 'systemNotification' },
    { caseName: 'InputRequest', structName: 'InputRequestResponsePart', discriminantValue: 'inputRequest' },
    { caseName: 'Error', structName: 'ErrorResponsePart', discriminantValue: 'error' },
  ],
  unknown: true,
};

const TOOL_CALL_STATE_UNION: UnionConfig = {
  name: 'ToolCallState',
  discriminantField: 'status',
  variants: [
    { caseName: 'Streaming', structName: 'ToolCallStreamingState', discriminantValue: 'streaming' },
    { caseName: 'PendingConfirmation', structName: 'ToolCallPendingConfirmationState', discriminantValue: 'pending-confirmation' },
    { caseName: 'Running', structName: 'ToolCallRunningState', discriminantValue: 'running' },
    { caseName: 'AuthRequired', structName: 'ToolCallAuthRequiredState', discriminantValue: 'auth-required' },
    { caseName: 'PendingResultConfirmation', structName: 'ToolCallPendingResultConfirmationState', discriminantValue: 'pending-result-confirmation' },
    { caseName: 'Completed', structName: 'ToolCallCompletedState', discriminantValue: 'completed' },
    { caseName: 'Cancelled', structName: 'ToolCallCancelledState', discriminantValue: 'cancelled' },
  ],
  unknown: true,
};

const TOOL_CALL_CONFIRMATION_STATE_UNION: UnionConfig = {
  name: 'ToolCallConfirmationState',
  discriminantField: 'status',
  variants: [
    { caseName: 'PendingConfirmation', structName: 'ToolCallPendingConfirmationState', discriminantValue: 'pending-confirmation' },
    { caseName: 'PendingResultConfirmation', structName: 'ToolCallPendingResultConfirmationState', discriminantValue: 'pending-result-confirmation' },
  ],
  unknown: true,
};

const TERMINAL_CLAIM_UNION: UnionConfig = {
  name: 'TerminalClaim',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Client', structName: 'TerminalClientClaim', discriminantValue: 'client' },
    { caseName: 'Session', structName: 'TerminalSessionClaim', discriminantValue: 'session' },
  ],
  unknown: true,
};

const TERMINAL_CONTENT_PART_UNION: UnionConfig = {
  name: 'TerminalContentPart',
  discriminantField: 'type',
  variants: [
    { caseName: 'Unclassified', structName: 'TerminalUnclassifiedPart', discriminantValue: 'unclassified' },
    { caseName: 'Command', structName: 'TerminalCommandPart', discriminantValue: 'command' },
  ],
  unknown: true,
};

function generateChatOriginKotlin(): string {
  return `@Serializable(with = ChatOriginSerializer::class)
sealed interface ChatOrigin {
    @JvmInline value class User(val value: ChatOriginUser) : ChatOrigin
    @JvmInline value class Fork(val value: ChatOriginFork) : ChatOrigin
    @JvmInline value class SideChat(val value: ChatOriginSideChat) : ChatOrigin
    @JvmInline value class Tool(val value: ChatOriginTool) : ChatOrigin
    @JvmInline value class Unknown(val raw: JsonObject) : ChatOrigin
}

@Serializable
data class ChatOriginUser(
    val kind: ChatOriginKind = ChatOriginKind.USER,
)

@Serializable
data class ChatOriginFork(
    val kind: ChatOriginKind = ChatOriginKind.FORK,
    val chat: String,
    val turnId: String,
)

@Serializable
data class ChatOriginTool(
    val kind: ChatOriginKind = ChatOriginKind.TOOL,
    val chat: String,
    val toolCallId: String,
)

@Serializable
data class ChatOriginSideChat(
    val kind: ChatOriginKind = ChatOriginKind.SIDE_CHAT,
    val chat: String,
    val turnId: String,
    val selection: SideChatSelection? = null,
)

internal object ChatOriginSerializer : KSerializer<ChatOrigin> {
    override val descriptor: SerialDescriptor = buildClassSerialDescriptor("ChatOrigin")

    override fun deserialize(decoder: Decoder): ChatOrigin {
        val input = decoder as? JsonDecoder ?: error("ChatOrigin can only be deserialized from JSON")
        val element = input.decodeJsonElement()
        val obj = element as? JsonObject ?: error("Expected JsonObject for ChatOrigin")
        return when ((obj["kind"] as? JsonPrimitive)?.contentOrNull) {
            "user" -> ChatOrigin.User(input.json.decodeFromJsonElement(ChatOriginUser.serializer(), element))
            "fork" -> ChatOrigin.Fork(input.json.decodeFromJsonElement(ChatOriginFork.serializer(), element))
            "sideChat" -> ChatOrigin.SideChat(input.json.decodeFromJsonElement(ChatOriginSideChat.serializer(), element))
            "tool" -> ChatOrigin.Tool(input.json.decodeFromJsonElement(ChatOriginTool.serializer(), element))
            else -> ChatOrigin.Unknown(obj)
        }
    }

    override fun serialize(encoder: Encoder, value: ChatOrigin) {
        val output = encoder as? JsonEncoder ?: error("ChatOrigin can only be serialized to JSON")
        val element: JsonElement = when (value) {
            is ChatOrigin.User -> output.json.encodeToJsonElement(ChatOriginUser.serializer(), value.value)
            is ChatOrigin.Fork -> output.json.encodeToJsonElement(ChatOriginFork.serializer(), value.value)
            is ChatOrigin.SideChat -> output.json.encodeToJsonElement(ChatOriginSideChat.serializer(), value.value)
            is ChatOrigin.Tool -> output.json.encodeToJsonElement(ChatOriginTool.serializer(), value.value)
            is ChatOrigin.Unknown -> value.raw
        }
        output.encodeJsonElement(element)
    }
}`;
}

const SESSION_INPUT_QUESTION_UNION: UnionConfig = {
  name: 'ChatInputQuestion',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Text', structName: 'ChatInputTextQuestion', discriminantValue: 'text' },
    // Both "number" and "integer" wire values map to the same data class.
    // Generator deduplicates the sealed-interface variant by struct name.
    { caseName: 'Number', structName: 'ChatInputNumberQuestion', discriminantValue: 'number' },
    { caseName: 'Number', structName: 'ChatInputNumberQuestion', discriminantValue: 'integer' },
    { caseName: 'Boolean', structName: 'ChatInputBooleanQuestion', discriminantValue: 'boolean' },
    { caseName: 'SingleSelect', structName: 'ChatInputSingleSelectQuestion', discriminantValue: 'single-select' },
    { caseName: 'MultiSelect', structName: 'ChatInputMultiSelectQuestion', discriminantValue: 'multi-select' },
  ],
  unknown: true,
};

const SESSION_INPUT_ANSWER_VALUE_UNION: UnionConfig = {
  name: 'ChatInputAnswerValue',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Text', structName: 'ChatInputTextAnswerValue', discriminantValue: 'text' },
    { caseName: 'Number', structName: 'ChatInputNumberAnswerValue', discriminantValue: 'number' },
    { caseName: 'Boolean', structName: 'ChatInputBooleanAnswerValue', discriminantValue: 'boolean' },
    { caseName: 'Selected', structName: 'ChatInputSelectedAnswerValue', discriminantValue: 'selected' },
    { caseName: 'SelectedMany', structName: 'ChatInputSelectedManyAnswerValue', discriminantValue: 'selected-many' },
  ],
  unknown: true,
};

const SESSION_INPUT_ANSWER_UNION: UnionConfig = {
  name: 'ChatInputAnswer',
  discriminantField: 'state',
  variants: [
    { caseName: 'Draft', structName: 'ChatInputAnswered', discriminantValue: 'draft' },
    { caseName: 'Submitted', structName: 'ChatInputAnswered', discriminantValue: 'submitted' },
    { caseName: 'Skipped', structName: 'ChatInputSkipped', discriminantValue: 'skipped' },
  ],
  unknown: true,
};

const MESSAGE_ATTACHMENT_UNION: UnionConfig = {
  name: 'MessageAttachment',
  discriminantField: 'type',
  variants: [
    { caseName: 'Simple', structName: 'SimpleMessageAttachment', discriminantValue: 'simple' },
    { caseName: 'EmbeddedResource', structName: 'MessageEmbeddedResourceAttachment', discriminantValue: 'embeddedResource' },
    { caseName: 'Resource', structName: 'MessageResourceAttachment', discriminantValue: 'resource' },
    { caseName: 'Annotations', structName: 'MessageAnnotationsAttachment', discriminantValue: 'annotations' },
    { caseName: 'Chat', structName: 'MessageChatAttachment', discriminantValue: 'chat' },
  ],
  unknown: true,
};

const CUSTOMIZATION_UNION: UnionConfig = {
  name: 'Customization',
  discriminantField: 'type',
  variants: [
    { caseName: 'Plugin', structName: 'PluginCustomization', discriminantValue: 'plugin' },
    { caseName: 'Directory', structName: 'DirectoryCustomization', discriminantValue: 'directory' },
    { caseName: 'McpServer', structName: 'McpServerCustomization', discriminantValue: 'mcpServer' },
  ],
  unknown: true,
};

const CHILD_CUSTOMIZATION_UNION: UnionConfig = {
  name: 'ChildCustomization',
  discriminantField: 'type',
  variants: [
    { caseName: 'Agent', structName: 'AgentCustomization', discriminantValue: 'agent' },
    { caseName: 'Skill', structName: 'SkillCustomization', discriminantValue: 'skill' },
    { caseName: 'Prompt', structName: 'PromptCustomization', discriminantValue: 'prompt' },
    { caseName: 'Rule', structName: 'RuleCustomization', discriminantValue: 'rule' },
    { caseName: 'Hook', structName: 'HookCustomization', discriminantValue: 'hook' },
    { caseName: 'McpServer', structName: 'McpServerCustomization', discriminantValue: 'mcpServer' },
  ],
  unknown: true,
};

const CUSTOMIZATION_LOAD_STATE_UNION: UnionConfig = {
  name: 'CustomizationLoadState',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Loading', structName: 'CustomizationLoadingState', discriminantValue: 'loading' },
    { caseName: 'Loaded', structName: 'CustomizationLoadedState', discriminantValue: 'loaded' },
    { caseName: 'Degraded', structName: 'CustomizationDegradedState', discriminantValue: 'degraded' },
    { caseName: 'Error', structName: 'CustomizationErrorState', discriminantValue: 'error' },
  ],
  unknown: true,
};

const MCP_SERVER_STATUS_UNION: UnionConfig = {
  name: 'McpServerState',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Starting', structName: 'McpServerStartingState', discriminantValue: 'starting' },
    { caseName: 'Ready', structName: 'McpServerReadyState', discriminantValue: 'ready' },
    { caseName: 'AuthRequired', structName: 'McpServerAuthRequiredState', discriminantValue: 'authRequired' },
    { caseName: 'Error', structName: 'McpServerErrorState', discriminantValue: 'error' },
    { caseName: 'Stopped', structName: 'McpServerStoppedState', discriminantValue: 'stopped' },
  ],
  unknown: true,
};

const MODEL_SOURCE_STATUS_UNION: UnionConfig = {
  name: 'ModelSourceState',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Starting', structName: 'ModelSourceStartingState', discriminantValue: 'starting' },
    { caseName: 'Ready', structName: 'ModelSourceReadyState', discriminantValue: 'ready' },
    { caseName: 'AuthRequired', structName: 'ModelSourceAuthRequiredState', discriminantValue: 'authRequired' },
    { caseName: 'Error', structName: 'ModelSourceErrorState', discriminantValue: 'error' },
  ],
  unknown: true,
};

const TOOL_CALL_CONTRIBUTOR_UNION: UnionConfig = {
  name: 'ToolCallContributor',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Client', structName: 'ToolCallClientContributor', discriminantValue: 'client' },
    { caseName: 'Mcp', structName: 'ToolCallMcpContributor', discriminantValue: 'mcp' },
  ],
  unknown: true,
};

const TOOL_CALL_RISK_ASSESSMENT_UNION: UnionConfig = {
  name: 'ToolCallRiskAssessment',
  discriminantField: 'status',
  variants: [
    { caseName: 'Loading', structName: 'ToolCallRiskAssessmentLoadingState', discriminantValue: 'loading' },
    { caseName: 'Complete', structName: 'ToolCallRiskAssessmentCompleteState', discriminantValue: 'complete' },
  ],
  unknown: true,
};

const TERMINAL_LIFECYCLE_STATE_UNION: UnionConfig = {
  name: 'TerminalLifecycleState',
  discriminantField: 'status',
  variants: [
    { caseName: 'Running', structName: 'TerminalRunningLifecycleState', discriminantValue: 'running' },
    { caseName: 'Exited', structName: 'TerminalExitedLifecycleState', discriminantValue: 'exited' },
  ],
};

const SESSION_INPUT_REQUEST_UNION: UnionConfig = {
  name: 'SessionInputRequest',
  discriminantField: 'kind',
  variants: [
    { caseName: 'ChatInput', structName: 'SessionChatInputRequest', discriminantValue: 'chatInput' },
    { caseName: 'ToolConfirmation', structName: 'SessionToolConfirmationRequest', discriminantValue: 'toolConfirmation' },
    { caseName: 'ToolClientExecution', structName: 'SessionToolClientExecutionRequest', discriminantValue: 'toolClientExecution' },
    { caseName: 'ToolAuthentication', structName: 'SessionToolAuthenticationRequest', discriminantValue: 'toolAuthentication' },
  ],
  unknown: true,
};

const BACKGROUND_WORK_UNION: UnionConfig = {
  name: 'BackgroundWork',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Shell', structName: 'BackgroundShellWork', discriminantValue: 'shell' },
    { caseName: 'Subagent', structName: 'BackgroundSubagentWork', discriminantValue: 'subagent' },
  ],
  unknown: true,
};

const SESSION_ORIGIN_UNION: UnionConfig = {
  name: 'SessionOrigin',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Automation', structName: 'AutomationSessionOrigin', discriminantValue: 'automation' },
  ],
  injectDiscriminantOnSerialize: true,
};

const AUTOMATION_TRIGGER_UNION: UnionConfig = {
  name: 'AutomationTrigger',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Schedule', structName: 'AutomationScheduleTrigger', discriminantValue: 'schedule' },
    { caseName: 'Event', structName: 'AutomationEventTrigger', discriminantValue: 'event' },
    { caseName: 'OneTime', structName: 'AutomationOneTimeTrigger', discriminantValue: 'oneTime' },
  ],
  injectDiscriminantOnSerialize: true,
};

const AUTOMATION_DISABLE_CONDITION_UNION: UnionConfig = {
  name: 'AutomationDisableCondition',
  discriminantField: 'kind',
  variants: [
    { caseName: 'AfterRuns', structName: 'AutomationAfterRunsCondition', discriminantValue: 'afterRuns' },
    { caseName: 'AfterDate', structName: 'AutomationAfterDateCondition', discriminantValue: 'afterDate' },
  ],
  injectDiscriminantOnSerialize: true,
};

const AUTOMATION_TARGET_UNION: UnionConfig = {
  name: 'AutomationTarget',
  discriminantField: 'kind',
  variants: [
    { caseName: 'NewSession', structName: 'AutomationNewSessionTarget', discriminantValue: 'newSession' },
    { caseName: 'PreviousSession', structName: 'AutomationPreviousSessionTarget', discriminantValue: 'previousSession' },
    { caseName: 'Chat', structName: 'AutomationChatTarget', discriminantValue: 'chat' },
  ],
  injectDiscriminantOnSerialize: true,
};

const AUTOMATION_RUN_ORIGIN_UNION: UnionConfig = {
  name: 'AutomationRunOrigin',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Manual', structName: 'AutomationManualRunOrigin', discriminantValue: 'manual' },
    { caseName: 'Trigger', structName: 'AutomationTriggeredRunOrigin', discriminantValue: 'trigger' },
  ],
  injectDiscriminantOnSerialize: true,
};

const AUTOMATION_RUN_LIFECYCLE_UNION: UnionConfig = {
  name: 'AutomationRunLifecycle',
  discriminantField: 'status',
  variants: [
    { caseName: 'Pending', structName: 'AutomationPendingRunLifecycle', discriminantValue: 'pending' },
    { caseName: 'Running', structName: 'AutomationRunningRunLifecycle', discriminantValue: 'running' },
    { caseName: 'Completed', structName: 'AutomationCompletedRunLifecycle', discriminantValue: 'completed' },
    { caseName: 'Failed', structName: 'AutomationFailedRunLifecycle', discriminantValue: 'failed' },
    { caseName: 'Cancelled', structName: 'AutomationCancelledRunLifecycle', discriminantValue: 'cancelled' },
  ],
  injectDiscriminantOnSerialize: true,
};

const SEARCH_TARGET_UNION: UnionConfig = {
  name: 'SearchTarget',
  discriminantField: 'kind',
  variants: [
    { caseName: 'FileNames', structName: 'FileNamesSearchTarget', discriminantValue: 'fileNames' },
    { caseName: 'FileText', structName: 'FileTextSearchTarget', discriminantValue: 'fileText' },
    { caseName: 'Sessions', structName: 'SessionsSearchTarget', discriminantValue: 'sessions' },
    { caseName: 'ChatMessages', structName: 'ChatMessagesSearchTarget', discriminantValue: 'chatMessages' },
  ],
  unknown: true,
};

const SEARCH_RESULT_UNION: UnionConfig = {
  name: 'SearchResult',
  discriminantField: 'kind',
  variants: [
    { caseName: 'FileName', structName: 'FileNameSearchResult', discriminantValue: 'fileName' },
    { caseName: 'FileText', structName: 'FileTextSearchResult', discriminantValue: 'fileText' },
    { caseName: 'Session', structName: 'SessionSearchResult', discriminantValue: 'session' },
    { caseName: 'ChatMessage', structName: 'ChatMessageSearchResult', discriminantValue: 'chatMessage' },
  ],
  unknown: true,
};

const SEARCH_LIFECYCLE_UNION: UnionConfig = {
  name: 'SearchLifecycleState',
  discriminantField: 'status',
  variants: [
    { caseName: 'Pending', structName: 'SearchPendingLifecycleState', discriminantValue: 'pending' },
    { caseName: 'Running', structName: 'SearchRunningLifecycleState', discriminantValue: 'running' },
    { caseName: 'Completed', structName: 'SearchCompletedLifecycleState', discriminantValue: 'completed' },
    { caseName: 'Failed', structName: 'SearchFailedLifecycleState', discriminantValue: 'failed' },
  ],
  unknown: true,
  injectDiscriminantOnSerialize: true,
};

const MODEL_MESSAGE_UNION: UnionConfig = {
  name: 'ModelMessage',
  discriminantField: 'role',
  variants: [
    { caseName: 'System', structName: 'ModelSystemMessage', discriminantValue: 'system' },
    { caseName: 'User', structName: 'ModelUserMessage', discriminantValue: 'user' },
    { caseName: 'Assistant', structName: 'ModelAssistantMessage', discriminantValue: 'assistant' },
  ],
  unknown: true,
  injectDiscriminantOnSerialize: true,
};

// A second union over chat's `ResponsePartKind`: it reuses chat's markdown and
// reasoning parts, with its own tool call variant.
const MODEL_ASSISTANT_PART_UNION: UnionConfig = {
  name: 'ModelAssistantPart',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Markdown', structName: 'MarkdownResponsePart', discriminantValue: 'markdown' },
    { caseName: 'Reasoning', structName: 'ReasoningResponsePart', discriminantValue: 'reasoning' },
    { caseName: 'ToolCall', structName: 'ModelToolCallResponsePart', discriminantValue: 'toolCall' },
  ],
  unknown: true,
  injectDiscriminantOnSerialize: true,
};

const MODEL_USER_PART_UNION: UnionConfig = {
  name: 'ModelUserPart',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Text', structName: 'ModelTextPart', discriminantValue: 'text' },
    { caseName: 'Data', structName: 'ModelDataPart', discriminantValue: 'data' },
    { caseName: 'ToolResult', structName: 'ModelToolResultPart', discriminantValue: 'toolResult' },
  ],
  unknown: true,
  injectDiscriminantOnSerialize: true,
};

// A subset of `ToolResultContent` over the same `type` discriminant.
const MODEL_TOOL_RESULT_CONTENT_UNION: UnionConfig = {
  name: 'ModelToolResultContent',
  discriminantField: 'type',
  variants: [
    { caseName: 'Text', structName: 'ToolResultTextContent', discriminantValue: 'text' },
    { caseName: 'EmbeddedResource', structName: 'ToolResultEmbeddedResourceContent', discriminantValue: 'embeddedResource' },
  ],
  unknown: true,
  injectDiscriminantOnSerialize: true,
};

const MODEL_RESPONSE_LIFECYCLE_UNION: UnionConfig = {
  name: 'ModelResponseLifecycleState',
  discriminantField: 'status',
  variants: [
    { caseName: 'Running', structName: 'ModelResponseRunningLifecycleState', discriminantValue: 'running' },
    { caseName: 'Completed', structName: 'ModelResponseCompletedLifecycleState', discriminantValue: 'completed' },
    { caseName: 'Failed', structName: 'ModelResponseFailedLifecycleState', discriminantValue: 'failed' },
  ],
  unknown: true,
  injectDiscriminantOnSerialize: true,
};

function generateStateFile(project: Project): string {
  const lines: string[] = [
    GENERATED_HEADER.replace('package ', '@file:OptIn(kotlinx.serialization.ExperimentalSerializationApi::class)\n\npackage '),
    'import kotlinx.serialization.KeepGeneratedSerializer',
    'import kotlinx.serialization.Transient',
    'import com.microsoft.agenthostprotocol.UnknownMembersSerializer\n',
  ];

  lines.push('// ─── Type Aliases ───────────────────────────────────────────────────────────');
  lines.push('');
  lines.push('typealias URI = String');
  lines.push('');

  lines.push('// ─── StringOrMarkdown ───────────────────────────────────────────────────────');
  lines.push('');
  lines.push(generateStringOrMarkdown());
  lines.push('');

  lines.push('// ─── Enums ──────────────────────────────────────────────────────────────────');
  lines.push('');
  for (const enumName of STATE_ENUMS) {
    const decl = findEnum(project, enumName);
    if (decl) {
      lines.push(generateKotlinEnum(decl));
      lines.push('');
    }
  }

  lines.push('// ─── State Types ────────────────────────────────────────────────────────────');
  lines.push('');
  for (const ifaceName of STATE_STRUCTS) {
    try {
      lines.push(generateDataClassFromInterface(project, ifaceName));
      lines.push('');
    } catch (e) {
      lines.push(`// TODO: Could not generate ${ifaceName}: ${e}`);
      lines.push('');
    }
  }

  lines.push('// ─── Customization Enablement Union ─────────────────────────────────────');
  lines.push('');
  lines.push(generateCustomizationEnablementKotlin(project));
  lines.push('');

  lines.push('// ─── Tool Input ──────────────────────────────────────────────────────────────');
  lines.push('');
  lines.push(generateToolInput());
  lines.push('');

  lines.push('// ─── Discriminated Unions ───────────────────────────────────────────────────');
  lines.push('');
  lines.push(generateChatOriginKotlin());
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
  lines.push(generateDiscriminatedUnion(project, SESSION_INPUT_QUESTION_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, SESSION_INPUT_ANSWER_VALUE_UNION));
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, SESSION_INPUT_ANSWER_UNION));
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
  lines.push(generateTurnKotlin(project));
  lines.push('');
  lines.push(generateToolResultContentUnion());
  lines.push('');
  lines.push(generateSnapshotState());
  lines.push('');

  return lines.join('\n');
}

// ─── Actions File Generator ──────────────────────────────────────────────────

const ACTION_VARIANTS: { type: string; caseName: string; tsInterface: string }[] = [
  { type: 'root/agentsChanged', caseName: 'RootAgentsChanged', tsInterface: 'RootAgentsChangedAction' },
  { type: 'root/activeSessionsChanged', caseName: 'RootActiveSessionsChanged', tsInterface: 'RootActiveSessionsChangedAction' },
  { type: 'session/ready', caseName: 'SessionReady', tsInterface: 'SessionReadyAction' },
  { type: 'session/creationFailed', caseName: 'SessionCreationFailed', tsInterface: 'SessionCreationFailedAction' },
  { type: 'session/chatAdded', caseName: 'SessionChatAdded', tsInterface: 'SessionChatAddedAction' },
  { type: 'session/chatRemoved', caseName: 'SessionChatRemoved', tsInterface: 'SessionChatRemovedAction' },
  { type: 'session/chatUpdated', caseName: 'SessionChatUpdated', tsInterface: 'SessionChatUpdatedAction' },
  { type: 'session/chatsReordered', caseName: 'SessionChatsReordered', tsInterface: 'SessionChatsReorderedAction' },
  { type: 'session/defaultChatChanged', caseName: 'SessionDefaultChatChanged', tsInterface: 'SessionDefaultChatChangedAction' },
  { type: 'chat/turnStarted', caseName: 'ChatTurnStarted', tsInterface: 'ChatTurnStartedAction' },
  { type: 'chat/delta', caseName: 'ChatDelta', tsInterface: 'ChatDeltaAction' },
  { type: 'chat/responsePart', caseName: 'ChatResponsePart', tsInterface: 'ChatResponsePartAction' },
  { type: 'chat/toolCallStart', caseName: 'ChatToolCallStart', tsInterface: 'ChatToolCallStartAction' },
  { type: 'chat/toolCallDelta', caseName: 'ChatToolCallDelta', tsInterface: 'ChatToolCallDeltaAction' },
  { type: 'chat/toolCallReady', caseName: 'ChatToolCallReady', tsInterface: 'ChatToolCallReadyAction' },
  { type: 'chat/toolCallConfirmed', caseName: 'ChatToolCallConfirmed', tsInterface: '_merged_chat_' },
  { type: 'chat/toolCallComplete', caseName: 'ChatToolCallComplete', tsInterface: 'ChatToolCallCompleteAction' },
  { type: 'chat/toolCallResultConfirmed', caseName: 'ChatToolCallResultConfirmed', tsInterface: 'ChatToolCallResultConfirmedAction' },
  { type: 'chat/toolCallContentChanged', caseName: 'ChatToolCallContentChanged', tsInterface: 'ChatToolCallContentChangedAction' },
  { type: 'chat/toolCallAuthRequired', caseName: 'ChatToolCallAuthRequired', tsInterface: 'ChatToolCallAuthRequiredAction' },
  { type: 'chat/toolCallAuthResolved', caseName: 'ChatToolCallAuthResolved', tsInterface: 'ChatToolCallAuthResolvedAction' },
  { type: 'chat/turnComplete', caseName: 'ChatTurnComplete', tsInterface: 'ChatTurnCompleteAction' },
  { type: 'chat/turnCancelled', caseName: 'ChatTurnCancelled', tsInterface: 'ChatTurnCancelledAction' },
  { type: 'chat/error', caseName: 'ChatError', tsInterface: 'ChatErrorAction' },
  { type: 'chat/turnResume', caseName: 'ChatTurnResume', tsInterface: 'ChatTurnResumeAction' },
  { type: 'chat/activityChanged', caseName: 'ChatActivityChanged', tsInterface: 'ChatActivityChangedAction' },
  { type: 'chat/backgroundWorkSet', caseName: 'ChatBackgroundWorkSet', tsInterface: 'ChatBackgroundWorkSetAction' },
  { type: 'chat/backgroundWorkRemoved', caseName: 'ChatBackgroundWorkRemoved', tsInterface: 'ChatBackgroundWorkRemovedAction' },
  { type: 'chat/movableChanged', caseName: 'ChatMovableChanged', tsInterface: 'ChatMovableChangedAction' },
  { type: 'chat/changesetsChanged', caseName: 'ChatChangesetsChanged', tsInterface: 'ChatChangesetsChangedAction' },
  { type: 'chat/canvasesChanged', caseName: 'ChatCanvasesChanged', tsInterface: 'ChatCanvasesChangedAction' },
  { type: 'canvas/stateChanged', caseName: 'CanvasStateChanged', tsInterface: 'CanvasStateChangedAction' },
  { type: 'session/titleChanged', caseName: 'SessionTitleChanged', tsInterface: 'SessionTitleChangedAction' },
  { type: 'chat/usage', caseName: 'ChatUsage', tsInterface: 'ChatUsageAction' },
  { type: 'chat/reasoning', caseName: 'ChatReasoning', tsInterface: 'ChatReasoningAction' },
  { type: 'session/isReadChanged', caseName: 'SessionIsReadChanged', tsInterface: 'SessionIsReadChangedAction' },
  { type: 'session/isArchivedChanged', caseName: 'SessionIsArchivedChanged', tsInterface: 'SessionIsArchivedChangedAction' },
  { type: 'session/activityChanged', caseName: 'SessionActivityChanged', tsInterface: 'SessionActivityChangedAction' },
  { type: 'session/changesetsChanged', caseName: 'SessionChangesetsChanged', tsInterface: 'SessionChangesetsChangedAction' },
  { type: 'session/serverToolsChanged', caseName: 'SessionServerToolsChanged', tsInterface: 'SessionServerToolsChangedAction' },
  { type: 'session/activeClientSet', caseName: 'SessionActiveClientSet', tsInterface: 'SessionActiveClientSetAction' },
  { type: 'session/activeClientRemoved', caseName: 'SessionActiveClientRemoved', tsInterface: 'SessionActiveClientRemovedAction' },
  { type: 'session/workingDirectorySet', caseName: 'SessionWorkingDirectorySet', tsInterface: 'SessionWorkingDirectorySetAction' },
  { type: 'session/workingDirectoryRemoved', caseName: 'SessionWorkingDirectoryRemoved', tsInterface: 'SessionWorkingDirectoryRemovedAction' },
  { type: 'session/workingDirectoryReplaced', caseName: 'SessionWorkingDirectoryReplaced', tsInterface: 'SessionWorkingDirectoryReplacedAction' },
  { type: 'chat/workingDirectorySet', caseName: 'ChatWorkingDirectorySet', tsInterface: 'ChatWorkingDirectorySetAction' },
  { type: 'chat/workingDirectoryRemoved', caseName: 'ChatWorkingDirectoryRemoved', tsInterface: 'ChatWorkingDirectoryRemovedAction' },
  { type: 'session/inputNeededSet', caseName: 'SessionInputNeededSet', tsInterface: 'SessionInputNeededSetAction' },
  { type: 'session/inputNeededRemoved', caseName: 'SessionInputNeededRemoved', tsInterface: 'SessionInputNeededRemovedAction' },
  { type: 'chat/pendingMessageSet', caseName: 'ChatPendingMessageSet', tsInterface: 'ChatPendingMessageSetAction' },
  { type: 'chat/pendingMessageRemoved', caseName: 'ChatPendingMessageRemoved', tsInterface: 'ChatPendingMessageRemovedAction' },
  { type: 'chat/queuedMessagesReordered', caseName: 'ChatQueuedMessagesReordered', tsInterface: 'ChatQueuedMessagesReorderedAction' },
  { type: 'chat/draftChanged', caseName: 'ChatDraftChanged', tsInterface: 'ChatDraftChangedAction' },
  { type: 'chat/isReadChanged', caseName: 'ChatIsReadChanged', tsInterface: 'ChatIsReadChangedAction' },
  { type: 'chat/isArchivedChanged', caseName: 'ChatIsArchivedChanged', tsInterface: 'ChatIsArchivedChangedAction' },
  { type: 'chat/configChanged', caseName: 'ChatConfigChanged', tsInterface: 'ChatConfigChangedAction' },
  { type: 'chat/moved', caseName: 'ChatMoved', tsInterface: 'ChatMovedAction' },
  { type: 'chat/inputRequested', caseName: 'ChatInputRequested', tsInterface: 'ChatInputRequestedAction' },
  { type: 'chat/inputAnswerChanged', caseName: 'ChatInputAnswerChanged', tsInterface: 'ChatInputAnswerChangedAction' },
  { type: 'chat/inputCompleted', caseName: 'ChatInputCompleted', tsInterface: 'ChatInputCompletedAction' },
  { type: 'session/customizationsChanged', caseName: 'SessionCustomizationsChanged', tsInterface: 'SessionCustomizationsChangedAction' },
  { type: 'session/customizationToggled', caseName: 'SessionCustomizationToggled', tsInterface: 'SessionCustomizationToggledAction' },
  { type: 'session/customizationUpdated', caseName: 'SessionCustomizationUpdated', tsInterface: 'SessionCustomizationUpdatedAction' },
  { type: 'session/customizationRemoved', caseName: 'SessionCustomizationRemoved', tsInterface: 'SessionCustomizationRemovedAction' },
  { type: 'session/mcpServerStateChanged', caseName: 'SessionMcpServerStateChanged', tsInterface: 'SessionMcpServerStateChangedAction' },
  { type: 'session/mcpServerStartRequested', caseName: 'SessionMcpServerStartRequested', tsInterface: 'SessionMcpServerStartRequestedAction' },
  { type: 'session/mcpServerStopRequested', caseName: 'SessionMcpServerStopRequested', tsInterface: 'SessionMcpServerStopRequestedAction' },
  { type: 'session/mcpServerBackgroundRequested', caseName: 'SessionMcpServerBackgroundRequested', tsInterface: 'SessionMcpServerBackgroundRequestedAction' },
  { type: 'chat/truncated', caseName: 'ChatTruncated', tsInterface: 'ChatTruncatedAction' },
  { type: 'chat/turnsLoaded', caseName: 'ChatTurnsLoaded', tsInterface: 'ChatTurnsLoadedAction' },
  { type: 'chat/turnsMaterialized', caseName: 'ChatTurnsMaterialized', tsInterface: 'ChatTurnsMaterializedAction' },
  { type: 'session/configChanged', caseName: 'SessionConfigChanged', tsInterface: 'SessionConfigChangedAction' },
  { type: 'session/metaChanged', caseName: 'SessionMetaChanged', tsInterface: 'SessionMetaChangedAction' },
  { type: 'changeset/statusChanged', caseName: 'ChangesetStatusChanged', tsInterface: 'ChangesetStatusChangedAction' },
  { type: 'changeset/fileSet', caseName: 'ChangesetFileSet', tsInterface: 'ChangesetFileSetAction' },
  { type: 'changeset/fileRemoved', caseName: 'ChangesetFileRemoved', tsInterface: 'ChangesetFileRemovedAction' },
  { type: 'changeset/filesReviewChanged', caseName: 'ChangesetFilesReviewChanged', tsInterface: 'ChangesetFilesReviewChangedAction' },
  { type: 'changeset/contentChanged', caseName: 'ChangesetContentChanged', tsInterface: 'ChangesetContentChangedAction' },
  { type: 'changeset/operationsChanged', caseName: 'ChangesetOperationsChanged', tsInterface: 'ChangesetOperationsChangedAction' },
  { type: 'changeset/operationStatusChanged', caseName: 'ChangesetOperationStatusChanged', tsInterface: 'ChangesetOperationStatusChangedAction' },
  { type: 'changeset/cleared', caseName: 'ChangesetCleared', tsInterface: 'ChangesetClearedAction' },
  { type: 'annotations/set', caseName: 'AnnotationsSet', tsInterface: 'AnnotationsSetAction' },
  { type: 'annotations/updated', caseName: 'AnnotationsUpdated', tsInterface: 'AnnotationsUpdatedAction' },
  { type: 'annotations/removed', caseName: 'AnnotationsRemoved', tsInterface: 'AnnotationsRemovedAction' },
  { type: 'annotations/entrySet', caseName: 'AnnotationsEntrySet', tsInterface: 'AnnotationsEntrySetAction' },
  { type: 'annotations/entryRemoved', caseName: 'AnnotationsEntryRemoved', tsInterface: 'AnnotationsEntryRemovedAction' },
  { type: 'root/terminalsChanged', caseName: 'RootTerminalsChanged', tsInterface: 'RootTerminalsChangedAction' },
  { type: 'root/configChanged', caseName: 'RootConfigChanged', tsInterface: 'RootConfigChangedAction' },
  { type: 'root/modelSourceSet', caseName: 'RootModelSourceSet', tsInterface: 'RootModelSourceSetAction' },
  { type: 'root/modelSourceRemoved', caseName: 'RootModelSourceRemoved', tsInterface: 'RootModelSourceRemovedAction' },
  { type: 'root/modelSourceRegisterRequested', caseName: 'RootModelSourceRegisterRequested', tsInterface: 'RootModelSourceRegisterRequestedAction' },
  { type: 'terminal/data', caseName: 'TerminalData', tsInterface: 'TerminalDataAction' },
  { type: 'terminal/input', caseName: 'TerminalInput', tsInterface: 'TerminalInputAction' },
  { type: 'terminal/resized', caseName: 'TerminalResized', tsInterface: 'TerminalResizedAction' },
  { type: 'terminal/claimed', caseName: 'TerminalClaimed', tsInterface: 'TerminalClaimedAction' },
  { type: 'terminal/titleChanged', caseName: 'TerminalTitleChanged', tsInterface: 'TerminalTitleChangedAction' },
  { type: 'terminal/cwdChanged', caseName: 'TerminalCwdChanged', tsInterface: 'TerminalCwdChangedAction' },
  { type: 'terminal/exited', caseName: 'TerminalExited', tsInterface: 'TerminalExitedAction' },
  { type: 'terminal/cleared', caseName: 'TerminalCleared', tsInterface: 'TerminalClearedAction' },
  { type: 'terminal/commandDetectionAvailable', caseName: 'TerminalCommandDetectionAvailable', tsInterface: 'TerminalCommandDetectionAvailableAction' },
  { type: 'terminal/commandExecuted', caseName: 'TerminalCommandExecuted', tsInterface: 'TerminalCommandExecutedAction' },
  { type: 'terminal/commandFinished', caseName: 'TerminalCommandFinished', tsInterface: 'TerminalCommandFinishedAction' },
  { type: 'resourceWatch/changed', caseName: 'ResourceWatchChanged', tsInterface: 'ResourceWatchChangedAction' },
  { type: 'search/queryChanged', caseName: 'SearchQueryChanged', tsInterface: 'SearchQueryChangedAction' },
  { type: 'search/resultsChanged', caseName: 'SearchResultsChanged', tsInterface: 'SearchResultsChangedAction' },
  { type: 'search/lifecycleChanged', caseName: 'SearchLifecycleChanged', tsInterface: 'SearchLifecycleChangedAction' },
  { type: 'modelResponse/part', caseName: 'ModelResponsePart', tsInterface: 'ModelResponsePartAction' },
  { type: 'modelResponse/delta', caseName: 'ModelResponseDelta', tsInterface: 'ModelResponseDeltaAction' },
  { type: 'modelResponse/reasoning', caseName: 'ModelResponseReasoning', tsInterface: 'ModelResponseReasoningAction' },
  { type: 'modelResponse/lifecycleChanged', caseName: 'ModelResponseLifecycleChanged', tsInterface: 'ModelResponseLifecycleChangedAction' },
  { type: 'automation/createRequested', caseName: 'AutomationCreateRequested', tsInterface: 'AutomationCreateRequestedAction' },
  { type: 'automation/updateRequested', caseName: 'AutomationUpdateRequested', tsInterface: 'AutomationUpdateRequestedAction' },
  { type: 'automation/set', caseName: 'AutomationSet', tsInterface: 'AutomationSetAction' },
  { type: 'automation/removed', caseName: 'AutomationRemoved', tsInterface: 'AutomationRemovedAction' },
  { type: 'automationRun/lifecycleChanged', caseName: 'AutomationRunLifecycleChanged', tsInterface: 'AutomationRunLifecycleChangedAction' },
  { type: 'automationRun/sessionSet', caseName: 'AutomationRunSessionSet', tsInterface: 'AutomationRunSessionSetAction' },
  { type: 'automationRun/sessionRemoved', caseName: 'AutomationRunSessionRemoved', tsInterface: 'AutomationRunSessionRemovedAction' },
  { type: 'automationRun/primarySessionChanged', caseName: 'AutomationRunPrimarySessionChanged', tsInterface: 'AutomationRunPrimarySessionChangedAction' },
  { type: 'automationRun/cancelRequested', caseName: 'AutomationRunCancelRequested', tsInterface: 'AutomationRunCancelRequestedAction' },
];

/** Merged data class for the approved/denied tool call confirmed action. */
function generateMergedToolCallConfirmedDataClass(scope: 'Session' | 'Chat' = 'Session'): string {
  const className = `${scope}ToolCallConfirmedAction`;
  const actionType = scope === 'Chat' ? 'ActionType.CHAT_TOOL_CALL_CONFIRMED' : 'ActionType.SESSION_TOOL_CALL_CONFIRMED';
  return `/**
 * Client approves or denies a pending tool call (merged approved + denied variants).
 */
@Serializable
data class ${className}(
    /** Action type discriminant */
    val type: ActionType = ${actionType},
    /** Turn identifier */
    val turnId: String,
    /** Tool call identifier */
    val toolCallId: String,
    /** Whether the tool call was approved */
    val approved: Boolean,
    /** How the tool was confirmed (present when approved) */
    val confirmed: ToolCallConfirmationReason? = null,
    /** Edited tool input parameters, if the client modified them before confirming */
    val editedToolInput: String? = null,
    /** Why the tool was cancelled (present when denied) */
    val reason: ToolCallCancellationReason? = null,
    /** What the user suggested instead (present when denied) */
    val userSuggestion: Message? = null,
    /** Explanation for the denial */
    val reasonMessage: StringOrMarkdown? = null,
    /** ID of the selected confirmation option, if the server provided options */
    val selectedOptionId: String? = null,
    /** Additional provider-specific metadata */
    @SerialName("_meta") val meta: Map<String, JsonElement>? = null,
)`;
}

function generateActionsFile(project: Project): string {
  const lines: string[] = [GENERATED_HEADER];

  // ActionType enum
  lines.push('// ─── ActionType ─────────────────────────────────────────────────────────────');
  lines.push('');
  const actionTypeEnum = findEnum(project, 'ActionType');
  if (actionTypeEnum) {
    lines.push(generateKotlinEnum(actionTypeEnum));
    lines.push('');
  }

  // ActionEnvelope and ActionOrigin
  lines.push('// ─── Action Infrastructure ──────────────────────────────────────────────────');
  lines.push('');
  lines.push(generateDataClassFromInterface(project, 'ActionOrigin'));
  lines.push('');
  lines.push(generateDataClassFromInterface(project, 'ActionEnvelope'));
  lines.push('');

  // Individual action data classes
  lines.push('// ─── Action Types ───────────────────────────────────────────────────────────');
  lines.push('');
  const priorPartialsAction = new Set(requiredPartialStructs);
  for (const variant of ACTION_VARIANTS) {
    if (variant.tsInterface === '_merged_' || variant.tsInterface === '_merged_chat_') {
      lines.push(generateMergedToolCallConfirmedDataClass(variant.tsInterface === '_merged_chat_' ? 'Chat' : 'Session'));
      lines.push('');
      continue;
    }
    try {
      lines.push(generateDataClassFromInterface(project, variant.tsInterface));
      lines.push('');
    } catch (e) {
      lines.push(`// TODO: Could not generate ${variant.tsInterface}: ${e}`);
      lines.push('');
    }
  }

  // Emit any Partial<T> types referenced only by action payloads (e.g.
  // Partial<ChatSummary> on SessionChatUpdatedAction). Mirrors the
  // notification-side emission so action-only partials don't slip through.
  const actionNewPartials = [...requiredPartialStructs].filter(n => !priorPartialsAction.has(n));
  if (actionNewPartials.length > 0) {
    lines.push('// ─── Partial Summary Types ──────────────────────────────────────────────────');
    lines.push('');
    for (const tsName of actionNewPartials) {
      try {
        lines.push(generatePartialDataClassFromInterface(project, tsName));
        lines.push('');
      } catch (e) {
        lines.push(`// TODO: Could not generate Partial<${tsName}>: ${e}`);
        lines.push('');
      }
    }
  }

  // StateAction discriminated union
  lines.push('// ─── StateAction Union ──────────────────────────────────────────────────────');
  lines.push('');
  lines.push('/**');
  lines.push(' * Discriminated union of all state actions.');
  lines.push(' *');
  lines.push(' * Unknown wire types decode to [StateActionUnknown], which captures the full');
  lines.push(' * raw JSON object (mirrors the state-channel `XUnknown` variants and Rust\'s');
  lines.push(' * `Unknown(serde_json::Value)`). Reducers should treat unknown actions as');
  lines.push(' * no-ops; the captured payload is re-emitted unchanged on encode so unknown');
  lines.push(' * actions can round-trip across protocol versions.');
  lines.push(' */');
  lines.push('@Serializable(with = StateActionSerializer::class)');
  lines.push('sealed interface StateAction');
  lines.push('');
  for (const v of ACTION_VARIANTS) {
    const dataClass = v.tsInterface === '_merged_' ? 'SessionToolCallConfirmedAction' : v.tsInterface === '_merged_chat_' ? 'ChatToolCallConfirmedAction' : v.tsInterface;
    lines.push(`@JvmInline value class StateAction${v.caseName}(val value: ${dataClass}) : StateAction`);
  }
  lines.push('@JvmInline value class StateActionUnknown(val raw: JsonObject) : StateAction');
  lines.push('');

  lines.push('internal object StateActionSerializer : KSerializer<StateAction> {');
  lines.push('    override val descriptor: SerialDescriptor =');
  lines.push('        buildClassSerialDescriptor("StateAction")');
  lines.push('');
  lines.push('    override fun deserialize(decoder: Decoder): StateAction {');
  lines.push('        val input = decoder as? JsonDecoder');
  lines.push('            ?: error("StateAction can only be deserialized from JSON")');
  lines.push('        val element = input.decodeJsonElement()');
  lines.push('        val obj = element as? JsonObject');
  lines.push('            ?: error("Expected JsonObject for StateAction")');
  lines.push('        val type = (obj["type"] as? JsonPrimitive)?.contentOrNull');
  lines.push('            ?: return StateActionUnknown(obj)');
  lines.push('        return when (type) {');
  for (const v of ACTION_VARIANTS) {
    const dataClass = v.tsInterface === '_merged_' ? 'SessionToolCallConfirmedAction' : v.tsInterface === '_merged_chat_' ? 'ChatToolCallConfirmedAction' : v.tsInterface;
    lines.push(`            ${JSON.stringify(v.type)} -> StateAction${v.caseName}(input.json.decodeFromJsonElement(${dataClass}.serializer(), element))`);
  }
  lines.push('            else -> StateActionUnknown(obj)');
  lines.push('        }');
  lines.push('    }');
  lines.push('');
  lines.push('    override fun serialize(encoder: Encoder, value: StateAction) {');
  lines.push('        val output = encoder as? JsonEncoder');
  lines.push('            ?: error("StateAction can only be serialized to JSON")');
  lines.push('        val element: JsonElement = when (value) {');
  for (const v of ACTION_VARIANTS) {
    const dataClass = v.tsInterface === '_merged_' ? 'SessionToolCallConfirmedAction' : v.tsInterface === '_merged_chat_' ? 'ChatToolCallConfirmedAction' : v.tsInterface;
    lines.push(`            is StateAction${v.caseName} -> output.json.encodeToJsonElement(${dataClass}.serializer(), value.value)`);
  }
  lines.push('            is StateActionUnknown -> value.raw');
  lines.push('        }');
  lines.push('        output.encodeJsonElement(element)');
  lines.push('    }');
  lines.push('}');
  lines.push('');

  return lines.join('\n');
}

// ─── Commands File Generator ─────────────────────────────────────────────────

const COMMAND_ENUMS = ['ReconnectResultType', 'ChatSourceKind', 'ChatMoveDestinationKind', 'PathStyle', 'ContentEncoding', 'CompletionItemKind', 'ResourceType', 'ResourceWriteMode', 'AuthenticateTargetKind', 'AutomationProblemSeverity', 'ModelToolMode', 'ModelRequesterKind'];

const COMMAND_STRUCTS = [
  'CreateTcpConnectionParams', 'CreateTcpConnectionResult',
  'InitializeParams', 'HostEnvironment', 'InitializeResult',
  'ClientCapabilities', 'DeferredTurnsCapability', 'AutomationCapabilities',
  'AutomationCreateCapability',
  'AutomationValidateCapability',
  'AutomationScheduleCapabilities',
  'AutomationRunCancellationCapability',
  'AutomationCustomizationsCapability',
  'AutomationTargetsCapabilities',
  'AutomationPreviousSessionTargetCapability',
  'AutomationChatTargetCapability',
  'AutomationOneTimeCapability',
  'MultipleChatProvidersCapability',
  'Implementation',
  'ReconnectParams', 'ReconnectReplayResult', 'ReconnectSnapshotResult',
  'ChannelDeliveryResumeParams', 'ChannelDeliveryResumeOptions',
  'ChannelDeliveryResumeResult', 'SubscriptionFlowControlOptions',
  'SubscribeParams', 'SubscribeView', 'SubscriptionDeliveryOptions', 'SubscribeResult',
  'CreateSessionParams', 'DisposeSessionParams',
  'CreateChatParams', 'DisposeChatParams',
  'ChatMoveToSessionDestination', 'ChatMoveToNewSessionDestination', 'MoveChatParams', 'MoveChatResult',
  'ListSessionsParams', 'ListSessionsResult',
  'ResourceReadParams', 'ResourceReadResult',
  'ResourceWriteParams', 'ResourceWriteResult',
  'ResourceListParams', 'ResourceListResult', 'DirectoryEntry',
  'ResourceCopyParams', 'ResourceCopyResult',
  'ResourceDeleteParams', 'ResourceDeleteResult',
  'ResourceMoveParams', 'ResourceMoveResult',
  'ResourceResolveParams', 'ResourceResolveResult',
  'ResourceMkdirParams', 'ResourceMkdirResult',
  'ResourceRequestParams', 'ResourceRequestResult',
  'CreateResourceWatchParams', 'CreateResourceWatchResult',
  'CreateSearchParams', 'CreateSearchResult',
  'ModelRequester', 'CreateModelResponseParams', 'CreateModelResponseResult',
  'FetchTurnsParams', 'FetchTurnsResult',
  'FetchDeferredTurnsParams', 'FetchDeferredTurnsResult',
  'UnsubscribeParams', 'DispatchActionParams',
  'McpServerAuthenticateTarget', 'ModelSourceAuthenticateTarget',
  'AuthenticateParams', 'AuthenticateResult',
  'CreateTerminalParams', 'DisposeTerminalParams',
  'ResolveSessionConfigParams', 'ResolveSessionConfigResult',
  'SessionConfigPropertySchema', 'SessionConfigSchema',
  'SessionConfigCompletionsParams', 'SessionConfigCompletionsResult',
  'SessionConfigValueItem',
  'CompletionsParams', 'CompletionItem', 'CompletionsResult',
  'InvokeChangesetOperationParams', 'InvokeChangesetOperationResult',
  'ChangesetOperationFollowUp',
  'ListAutomationTriggerDefinitionsParams', 'ListAutomationTriggerDefinitionsResult',
  'RunAutomationParams', 'RunAutomationResult',
  'FetchAutomationRunsParams', 'FetchAutomationRunsResult',
  'AutomationProblem',
  'ValidateAutomationParams', 'ValidateAutomationResult',
];

const AUTHENTICATE_TARGET_UNION: UnionConfig = {
  name: 'AuthenticateTarget',
  discriminantField: 'kind',
  variants: [
    { caseName: 'McpServer', structName: 'McpServerAuthenticateTarget', discriminantValue: 'mcpServer' },
    { caseName: 'ModelSource', structName: 'ModelSourceAuthenticateTarget', discriminantValue: 'modelSource' },
  ],
  injectDiscriminantOnSerialize: true,
};

const RECONNECT_RESULT_UNION: UnionConfig = {
  name: 'ReconnectResult',
  discriminantField: 'type',
  variants: [
    { caseName: 'Replay', structName: 'ReconnectReplayResult', discriminantValue: 'replay' },
    { caseName: 'Snapshot', structName: 'ReconnectSnapshotResult', discriminantValue: 'snapshot' },
  ],
};

const CHAT_SOURCE_UNION: UnionConfig = {
  name: 'ChatSource',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Fork', structName: 'ForkChatSource', discriminantValue: 'fork' },
    { caseName: 'SideChat', structName: 'SideChatSource', discriminantValue: 'sideChat' },
  ],
};

const CHAT_MOVE_DESTINATION_UNION: UnionConfig = {
  name: 'ChatMoveDestination',
  discriminantField: 'kind',
  variants: [
    { caseName: 'Session', structName: 'ChatMoveToSessionDestination', discriminantValue: 'session' },
    { caseName: 'NewSession', structName: 'ChatMoveToNewSessionDestination', discriminantValue: 'newSession' },
  ],
};

function generateCustomizationEnablementKotlin(project: Project): string {
  const preserve = aliasPreservesUnknownMembers(project, 'CustomizationEnablement');
  const variant = (kind: string, workspace = false): string => {
    const props = [
      ...(workspace ? [{ name: 'uri', wireName: 'uri', type: 'URI', optional: false, doc: '' }] : []),
      { name: 'enabled', wireName: 'enabled', type: 'Boolean', optional: false, doc: '' },
      { name: 'kind', wireName: 'kind', type: 'String', optional: false, doc: '' },
    ];
    const name = `CustomizationEnablement${kind[0].toUpperCase() + kind.slice(1)}`;
    return (preserve ? generatePreservingKotlinDataClass(name, props) : generateKotlinDataClass(name, props))
      .replaceAll('val kind: String', `val kind: String = ${JSON.stringify(kind)}`);
  };
  return `/**
 * A single explicit customization enablement decision.
 */
@Serializable(with = CustomizationEnablementSerializer::class)
sealed interface CustomizationEnablement {
    @JvmInline value class Global(val value: CustomizationEnablementGlobal) : CustomizationEnablement
    @JvmInline value class Workspace(val value: CustomizationEnablementWorkspace) : CustomizationEnablement
    @JvmInline value class Session(val value: CustomizationEnablementSession) : CustomizationEnablement
}

${variant('global')}

${variant('workspace', true)}

${variant('session')}

internal object CustomizationEnablementSerializer : KSerializer<CustomizationEnablement> {
    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("CustomizationEnablement")

    override fun deserialize(decoder: Decoder): CustomizationEnablement {
        val input = decoder as? JsonDecoder
            ?: error("CustomizationEnablement can only be deserialized from JSON")
        val element = input.decodeJsonElement()
        val obj = element as? JsonObject
            ?: error("Expected JsonObject for CustomizationEnablement")
        return when ((obj["kind"] as? JsonPrimitive)?.contentOrNull) {
            "global" -> CustomizationEnablement.Global(
                input.json.decodeFromJsonElement(CustomizationEnablementGlobal.serializer(), element),
            )
            "workspace" -> CustomizationEnablement.Workspace(
                input.json.decodeFromJsonElement(CustomizationEnablementWorkspace.serializer(), element),
            )
            "session" -> CustomizationEnablement.Session(
                input.json.decodeFromJsonElement(CustomizationEnablementSession.serializer(), element),
            )
            else -> error("Unknown CustomizationEnablement kind")
        }
    }

    override fun serialize(encoder: Encoder, value: CustomizationEnablement) {
        val output = encoder as? JsonEncoder
            ?: error("CustomizationEnablement can only be serialized to JSON")
        val element: JsonElement = when (value) {
            is CustomizationEnablement.Global ->
                output.json.encodeToJsonElement(CustomizationEnablementGlobal.serializer(), value.value)
            is CustomizationEnablement.Workspace ->
                output.json.encodeToJsonElement(CustomizationEnablementWorkspace.serializer(), value.value)
            is CustomizationEnablement.Session ->
                output.json.encodeToJsonElement(CustomizationEnablementSession.serializer(), value.value)
        }
        output.encodeJsonElement(element)
    }
}`;
}

/**
 * ChangesetOperationTarget — TS discriminated union over `{ kind: "resource" }`
 * and `{ kind: "range" }`. The variant structs are inline-only in TS (not
 * exported separately) and only appear in this one command result, so the
 * generator emits the whole subgraph (`ChangesetOperationTarget` union plus
 * the two variant data classes and the `Range` helper) by hand to keep the
 * Kotlin wire surface aligned with Swift and Rust.
 */
function generateChangesetOperationTargetKotlin(): string {
  return `/**
 * Identifies the file or range a [ChangesetOperation] should act on.
 */
@Serializable(with = ChangesetOperationTargetSerializer::class)
sealed interface ChangesetOperationTarget {
    @JvmInline value class Resource(val value: ChangesetOperationResourceTarget) : ChangesetOperationTarget
    @JvmInline value class Range(val value: ChangesetOperationRangeTarget) : ChangesetOperationTarget
}

@Serializable
data class ChangesetOperationResourceTarget(
    val resource: String,
    val side: String? = null,
    /** Discriminator. Always "resource". */
    val kind: String = "resource",
    val nonce: String? = null,
)

@Serializable
data class ChangesetOperationRangeTarget(
    val resource: String,
    val side: String? = null,
    val range: TextRange,
    /** Discriminator. Always "range". */
    val kind: String = "range",
    val nonce: String? = null,
)

internal object ChangesetOperationTargetSerializer : KSerializer<ChangesetOperationTarget> {
    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("ChangesetOperationTarget")

    override fun deserialize(decoder: Decoder): ChangesetOperationTarget {
        val input = decoder as? JsonDecoder
            ?: error("ChangesetOperationTarget can only be deserialized from JSON")
        val element = input.decodeJsonElement()
        val obj = element as? JsonObject
            ?: error("Expected JsonObject for ChangesetOperationTarget")
        val kind = (obj["kind"] as? JsonPrimitive)?.contentOrNull
            ?: error("Missing kind discriminator on ChangesetOperationTarget")
        return when (kind) {
            "resource" -> ChangesetOperationTarget.Resource(
                input.json.decodeFromJsonElement(ChangesetOperationResourceTarget.serializer(), element),
            )
            "range" -> ChangesetOperationTarget.Range(
                input.json.decodeFromJsonElement(ChangesetOperationRangeTarget.serializer(), element),
            )
            else -> error("Unknown ChangesetOperationTarget kind: $kind")
        }
    }

    override fun serialize(encoder: Encoder, value: ChangesetOperationTarget) {
        val output = encoder as? JsonEncoder
            ?: error("ChangesetOperationTarget can only be serialized to JSON")
        val element: JsonElement = when (value) {
            is ChangesetOperationTarget.Resource ->
                output.json.encodeToJsonElement(ChangesetOperationResourceTarget.serializer(), value.value)
            is ChangesetOperationTarget.Range ->
                output.json.encodeToJsonElement(ChangesetOperationRangeTarget.serializer(), value.value)
        }
        output.encodeJsonElement(element)
    }
}`;
}

function generateCommandsFile(project: Project): string {
  const lines: string[] = [GENERATED_HEADER];

  lines.push('// ─── Command Enums ──────────────────────────────────────────────────────────');
  lines.push('');
  for (const enumName of COMMAND_ENUMS) {
    const decl = findEnum(project, enumName);
    if (decl) {
      lines.push(generateKotlinEnum(decl));
      lines.push('');
    }
  }

  lines.push('// ─── Command Types ──────────────────────────────────────────────────────────');
  lines.push('');
  lines.push(generateFixedChatSourceBranchKotlin(
    'ForkChatSource',
    'FORK',
    'fork',
    'Copies source history through a completed turn into the new chat.',
    'Completed turn identifier in the source chat.\n\nContent through this turn is copied into the new chat\'s visible `turns`.',
  ));
  lines.push('');
  lines.push(generateFixedChatSourceBranchKotlin(
    'SideChatSource',
    'SIDE_CHAT',
    'sideChat',
    'Supplies source context to a new side chat without copying it into the side\nchat\'s visible history.',
    'Stable source-turn identifier in the source chat.\n\nHosts resolve this id against the source chat\'s current `activeTurn` or its\nretained `turns` when accepting `createChat`. If it names the current\nactive turn, the host snapshots the source chat\'s retained history plus\nthat turn\'s current user message and any partial assistant response already\navailable. Once that turn later becomes historical, it is still referenced\nby this same identifier.',
  ));
  lines.push('');
  const generated = new Set<string>();
  for (const ifaceName of COMMAND_STRUCTS) {
    if (generated.has(ifaceName)) continue;
    generated.add(ifaceName);
    try {
      lines.push(generateDataClassFromInterface(project, ifaceName));
      lines.push('');
    } catch (e) {
      lines.push(`// TODO: Could not generate ${ifaceName}: ${e}`);
      lines.push('');
    }
  }

  lines.push('// ─── ChatSource Union ───────────────────────────────────────────────────────');
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, CHAT_SOURCE_UNION));
  lines.push('');
  lines.push('// ─── ChatMoveDestination Union ──────────────────────────────────────────────');
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, CHAT_MOVE_DESTINATION_UNION));
  lines.push('');

  lines.push('// ─── AuthenticateTarget Union ───────────────────────────────────────────────');
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, AUTHENTICATE_TARGET_UNION));
  lines.push('');

  lines.push('// ─── ReconnectResult Union ──────────────────────────────────────────────────');
  lines.push('');
  lines.push(generateDiscriminatedUnion(project, RECONNECT_RESULT_UNION));
  lines.push('');

  lines.push('// ─── Changeset Operation Unions ─────────────────────────────────────────────');
  lines.push('');
  lines.push(generateChangesetOperationTargetKotlin());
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
  const lines: string[] = [GENERATED_HEADER];

  lines.push('// ─── Notification Enums ─────────────────────────────────────────────────────');
  lines.push('');
  for (const enumName of NOTIFICATION_ENUMS) {
    const decl = findEnum(project, enumName);
    if (decl) {
      lines.push(generateKotlinEnum(decl));
      lines.push('');
    }
  }

  // Snapshot partials requested before notifications so we can emit exactly
  // the partials introduced by notification structs in this file.
  const priorPartials = new Set(requiredPartialStructs);

  lines.push('// ─── Notification Types ─────────────────────────────────────────────────────');
  lines.push('');
  for (const ifaceName of NOTIFICATION_STRUCTS) {
    try {
      lines.push(generateDataClassFromInterface(project, ifaceName));
      lines.push('');
    } catch (e) {
      lines.push(`// TODO: Could not generate ${ifaceName}: ${e}`);
      lines.push('');
    }
  }

  const newPartials = [...requiredPartialStructs].filter(n => !priorPartials.has(n));
  if (newPartials.length > 0) {
    lines.push('// ─── Partial Summary Types ──────────────────────────────────────────────────');
    lines.push('');
    for (const tsName of newPartials) {
      try {
        lines.push(generatePartialDataClassFromInterface(project, tsName));
        lines.push('');
      } catch (e) {
        lines.push(`// TODO: Could not generate Partial<${tsName}>: ${e}`);
        lines.push('');
      }
    }
  }

  // Note: AHP notifications are routed by their JSON-RPC `method` name
  // (`root/sessionAdded`, `auth/required`, `otlp/exportLogs`, ...), not by an
  // embedded discriminator. There is no `ProtocolNotification` sealed union;
  // consumers dispatch on the JSON-RPC method themselves and decode the
  // matching `*Params` data class.

  lines.push(generateWindowExemptKotlin(project));

  return lines.join('\n');
}

function generateWindowExemptKotlin(project: Project): string {
  const methods = readWindowExemptMethods(project).map((m) => `    ${JSON.stringify(m)},`).join('\n');
  return `// ─── Windowed Delivery ────────────────────────────────────────────────

/**
 * Notification methods that do not count against the window on a windowed
 * subscription. Every other notification for a subscription counts.
 */
public val WINDOW_EXEMPT_METHODS: Set<String> = setOf(
${methods}
)

/**
 * Whether a notification with this method counts against the window on a
 * windowed subscription. Methods that are not recognized count.
 */
public fun countsAgainstWindow(method: String): Boolean = method !in WINDOW_EXEMPT_METHODS
`;
}

// ─── Errors File Generator ───────────────────────────────────────────────────

function generateErrorsFile(project: Project): string {
  const lines: string[] = [GENERATED_HEADER];

  lines.push('// ─── Standard JSON-RPC Error Codes ──────────────────────────────────────────');
  lines.push('');
  lines.push('object JsonRpcErrorCodes {');
  lines.push('    /** Invalid JSON */');
  lines.push('    const val PARSE_ERROR: Int = -32700');
  lines.push('    /** Not a valid JSON-RPC request */');
  lines.push('    const val INVALID_REQUEST: Int = -32600');
  lines.push('    /** Unknown method name */');
  lines.push('    const val METHOD_NOT_FOUND: Int = -32601');
  lines.push('    /** Invalid method parameters */');
  lines.push('    const val INVALID_PARAMS: Int = -32602');
  lines.push('    /** Unspecified server error */');
  lines.push('    const val INTERNAL_ERROR: Int = -32603');
  lines.push('}');
  lines.push('');

  lines.push('// ─── AHP Application Error Codes ────────────────────────────────────────────');
  lines.push('');
  lines.push('object AhpErrorCodes {');
  lines.push('    /** The referenced session URI does not exist */');
  lines.push('    const val SESSION_NOT_FOUND: Int = -32001');
  lines.push('    /** The requested agent provider is not registered */');
  lines.push('    const val PROVIDER_NOT_FOUND: Int = -32002');
  lines.push('    /** A session with the given URI already exists */');
  lines.push('    const val SESSION_ALREADY_EXISTS: Int = -32003');
  lines.push('    /** The operation requires no active turn, but one is in progress */');
  lines.push('    const val TURN_IN_PROGRESS: Int = -32004');
  lines.push('    /** The server cannot speak any of the protocol versions offered by the client */');
  lines.push('    const val UNSUPPORTED_PROTOCOL_VERSION: Int = -32005');
  lines.push('    // -32006 is intentionally reserved and unassigned.');
  lines.push('    /** Authentication required for a protected resource */');
  lines.push('    const val AUTH_REQUIRED: Int = -32007');
  lines.push('    /** The requested file, folder, or URI does not exist */');
  lines.push('    const val NOT_FOUND: Int = -32008');
  lines.push('    /** The client is not permitted to access the requested resource */');
  lines.push('    const val PERMISSION_DENIED: Int = -32009');
  lines.push('    /** The target resource already exists and the operation does not allow overwriting */');
  lines.push('    const val ALREADY_EXISTS: Int = -32010');
  lines.push("    /** A request or turn needs a registered model source that can't serve it */");
  lines.push('    const val MODEL_SOURCE_UNAVAILABLE: Int = -32013');
  lines.push('}');
  lines.push('');

  lines.push('// ─── Error Detail Payloads ──────────────────────────────────────────────────');
  lines.push('');
  for (const ifaceName of ['AuthRequiredErrorData', 'PermissionDeniedErrorData', 'UnsupportedProtocolVersionErrorData']) {
    try {
      lines.push(generateDataClassFromInterface(project, ifaceName));
      lines.push('');
    } catch (e) {
      lines.push(`// TODO: Could not generate ${ifaceName}: ${e}`);
      lines.push('');
    }
  }

  return lines.join('\n');
}

// ─── Messages File Generator ─────────────────────────────────────────────────

function generateMessagesFile(): string {
  return `${GENERATED_HEADER}
// ─── JSON-RPC Base Types ────────────────────────────────────────────────────

/**
 * A JSON-RPC 2.0 request.
 */
@Serializable
data class JsonRpcRequest<P>(
    val id: Long,
    val method: String,
    val params: P,
    val jsonrpc: String = "2.0",
)

/**
 * A JSON-RPC 2.0 error object.
 */
@Serializable
data class JsonRpcError(
    val code: Int,
    val message: String,
    val data: JsonElement? = null,
)

/**
 * A JSON-RPC 2.0 success response.
 */
@Serializable
data class JsonRpcSuccessResponse<R>(
    val id: Long,
    val result: R,
    val jsonrpc: String = "2.0",
)

/**
 * A JSON-RPC 2.0 error response.
 */
@Serializable
data class JsonRpcErrorResponse(
    val id: Long,
    val error: JsonRpcError,
    val jsonrpc: String = "2.0",
)

/**
 * A JSON-RPC 2.0 notification (no id).
 */
@Serializable
data class JsonRpcNotification<P>(
    val method: String,
    val params: P,
    val jsonrpc: String = "2.0",
)

// ─── Server → Client Notification Params ────────────────────────────────────

/** Params for the server → client \`action\` notification. */
typealias ActionNotificationParams = ActionEnvelope

// ─── AHP Command Helpers ────────────────────────────────────────────────────

/**
 * Typed factories for constructing AHP JSON-RPC requests.
 */
object AhpCommands {
    fun initialize(id: Long, params: InitializeParams): JsonRpcRequest<InitializeParams> =
        JsonRpcRequest(id = id, method = "initialize", params = params)

    // \`ping\` carries no payload beyond the root channel discriminant, so there is
    // no dedicated \`PingParams\` type. The helper hardcodes the channel object.
    fun ping(id: Long): JsonRpcRequest<JsonObject> =
        JsonRpcRequest(id = id, method = "ping", params = JsonObject(mapOf("channel" to JsonPrimitive("ahp-root://"))))

    fun reconnect(id: Long, params: ReconnectParams): JsonRpcRequest<ReconnectParams> =
        JsonRpcRequest(id = id, method = "reconnect", params = params)

    fun subscribe(id: Long, params: SubscribeParams): JsonRpcRequest<SubscribeParams> =
        JsonRpcRequest(id = id, method = "subscribe", params = params)

    fun createSession(id: Long, params: CreateSessionParams): JsonRpcRequest<CreateSessionParams> =
        JsonRpcRequest(id = id, method = "createSession", params = params)

    fun disposeSession(id: Long, params: DisposeSessionParams): JsonRpcRequest<DisposeSessionParams> =
        JsonRpcRequest(id = id, method = "disposeSession", params = params)

    fun listSessions(id: Long, params: ListSessionsParams): JsonRpcRequest<ListSessionsParams> =
        JsonRpcRequest(id = id, method = "listSessions", params = params)

    fun resourceRead(id: Long, params: ResourceReadParams): JsonRpcRequest<ResourceReadParams> =
        JsonRpcRequest(id = id, method = "resourceRead", params = params)

    fun resourceWrite(id: Long, params: ResourceWriteParams): JsonRpcRequest<ResourceWriteParams> =
        JsonRpcRequest(id = id, method = "resourceWrite", params = params)

    fun resourceList(id: Long, params: ResourceListParams): JsonRpcRequest<ResourceListParams> =
        JsonRpcRequest(id = id, method = "resourceList", params = params)

    fun resourceCopy(id: Long, params: ResourceCopyParams): JsonRpcRequest<ResourceCopyParams> =
        JsonRpcRequest(id = id, method = "resourceCopy", params = params)

    fun resourceDelete(id: Long, params: ResourceDeleteParams): JsonRpcRequest<ResourceDeleteParams> =
        JsonRpcRequest(id = id, method = "resourceDelete", params = params)

    fun resourceMove(id: Long, params: ResourceMoveParams): JsonRpcRequest<ResourceMoveParams> =
        JsonRpcRequest(id = id, method = "resourceMove", params = params)

    fun resourceRequest(id: Long, params: ResourceRequestParams): JsonRpcRequest<ResourceRequestParams> =
        JsonRpcRequest(id = id, method = "resourceRequest", params = params)

    fun fetchTurns(id: Long, params: FetchTurnsParams): JsonRpcRequest<FetchTurnsParams> =
        JsonRpcRequest(id = id, method = "fetchTurns", params = params)

    fun fetchDeferredTurns(id: Long, params: FetchDeferredTurnsParams): JsonRpcRequest<FetchDeferredTurnsParams> =
        JsonRpcRequest(id = id, method = "fetchDeferredTurns", params = params)

    fun authenticate(id: Long, params: AuthenticateParams): JsonRpcRequest<AuthenticateParams> =
        JsonRpcRequest(id = id, method = "authenticate", params = params)

    fun createTerminal(id: Long, params: CreateTerminalParams): JsonRpcRequest<CreateTerminalParams> =
        JsonRpcRequest(id = id, method = "createTerminal", params = params)

    fun disposeTerminal(id: Long, params: DisposeTerminalParams): JsonRpcRequest<DisposeTerminalParams> =
        JsonRpcRequest(id = id, method = "disposeTerminal", params = params)

    fun resolveSessionConfig(id: Long, params: ResolveSessionConfigParams): JsonRpcRequest<ResolveSessionConfigParams> =
        JsonRpcRequest(id = id, method = "resolveSessionConfig", params = params)

    fun sessionConfigCompletions(id: Long, params: SessionConfigCompletionsParams): JsonRpcRequest<SessionConfigCompletionsParams> =
        JsonRpcRequest(id = id, method = "sessionConfigCompletions", params = params)

    fun completions(id: Long, params: CompletionsParams): JsonRpcRequest<CompletionsParams> =
        JsonRpcRequest(id = id, method = "completions", params = params)

    fun invokeChangesetOperation(id: Long, params: InvokeChangesetOperationParams): JsonRpcRequest<InvokeChangesetOperationParams> =
        JsonRpcRequest(id = id, method = "invokeChangesetOperation", params = params)
}

/**
 * Typed factories for constructing client → server notifications.
 */
object AhpClientNotifications {
    fun unsubscribe(params: UnsubscribeParams): JsonRpcNotification<UnsubscribeParams> =
        JsonRpcNotification(method = "unsubscribe", params = params)

    fun dispatchAction(params: DispatchActionParams): JsonRpcNotification<DispatchActionParams> =
        JsonRpcNotification(method = "dispatchAction", params = params)
}
`;
}

// ─── Exhaustiveness Check ─────────────────────────────────────────────────────

/**
 * Verifies that every type exported from the per-channel protocol source
 * modules (state, actions, commands, notifications, errors) is covered by
 * one of the generator lists or a known special-cased code path.
 *
 * This catches the class of bug where a new type is added to the TypeScript
 * protocol (e.g. under `types/channels-*\/`) but the Kotlin generator
 * lists are not updated.
 */
function checkExhaustiveness(project: Project): void {
  const protocolModules = ['state.ts', 'actions.ts', 'commands.ts', 'notifications.ts', 'errors.ts'];
  const imported = new Set<string>();
  for (const baseName of protocolModules) {
    const sources = findProtocolSourceFiles(project, baseName);
    if (sources.length === 0) throw new Error(`Could not find types/${baseName} in the project`);
    for (const sf of sources) {
      for (const decl of sf.getInterfaces()) {
        if (decl.isExported()) imported.add(decl.getName());
      }
      for (const decl of sf.getTypeAliases()) {
        if (decl.isExported()) imported.add(decl.getName());
      }
      // Exported `const enum`s (e.g. ActionType, SessionStatus, ChangesetStatus) must
      // also be covered by one of the *_ENUMS lists or a knownSpecial entry, otherwise
      // a newly introduced enum would silently be omitted from the Kotlin output.
      for (const decl of sf.getEnums()) {
        if (decl.isExported()) imported.add(decl.getName());
      }
    }
  }

  const coveredByLists = new Set<string>([
    ...STATE_STRUCTS,
    ...STATE_ENUMS,
    ...COMMAND_STRUCTS,
    ...COMMAND_ENUMS,
    ...NOTIFICATION_STRUCTS,
    ...NOTIFICATION_ENUMS,
    ...ACTION_VARIANTS
      .filter(v => v.tsInterface !== '_merged_')
      .map(v => v.tsInterface),
  ]);

  const knownSpecial = new Set<string>([
    'AuthenticateTarget',
    'URI',                          // type alias for string
    'JsonPrimitive',                // primitive JSON value alias; mapped to JsonElement
    'BaseParams',                    // marker base interface; flattened into each command params struct
    'PaginatedParams',               // base interface; flattened into each paginated command params struct
    'PaginatedResult',               // base interface; flattened into each paginated command result struct
    // PingParams shape is `interface PingParams extends BaseParams { channel: 'ahp-root://' }`
    // (i.e. a `BaseParams` with `channel` narrowed to a string literal). We don't
    // emit a dedicated data class because the only useful payload is the
    // hard-coded channel value; the typed `AhpCommands.ping(...)` helper
    // constructs the request without forcing consumers through a wrapper.
    // Matches the Swift generator's handling.
    'PingParams',
    'ActionType',                   // emitted directly by generateActionsFile(), not via STATE_ENUMS
    'ChangesetOperationTargetKind', // discriminator enum embedded in the hand-rolled ChangesetOperationTarget union
    'StringOrMarkdown',              // generateStringOrMarkdown()
    'ToolInput',                     // generateToolInput()
    'ToolCallState',                // TOOL_CALL_STATE_UNION discriminated union
    'StateAction',                  // StateAction enum in generateActionsFile()
    'ActionEnvelope',               // generateDataClassFromInterface() call in generateActionsFile()
    'ActionOrigin',                 // generateDataClassFromInterface() call in generateActionsFile()
    'ResponsePart',                 // RESPONSE_PART_UNION discriminated union
    'Turn',                         // generateTurnKotlin()
    'TurnBase',                     // base interface, flattened into MaterializedTurn / DeferredTurn via `extends`
    'ToolResultContent',            // generateToolResultContentUnion()
    'SessionToolCallApprovedAction', // merged into SessionToolCallConfirmedAction
    'SessionToolCallDeniedAction',   // merged into SessionToolCallConfirmedAction
    'SessionToolCallConfirmedAction', // emitted as merged variant
    'TerminalClaim',                // TERMINAL_CLAIM_UNION discriminated union
    'TerminalContentPart',           // TERMINAL_CONTENT_PART_UNION discriminated union
    'ChatInputQuestion',         // CHAT_INPUT_QUESTION_UNION discriminated union
    'ChatInputAnswerValue',      // CHAT_INPUT_ANSWER_VALUE_UNION discriminated union
    'ChatInputAnswer',           // CHAT_INPUT_ANSWER_UNION discriminated union
    'ChatOrigin',                // hand-generated union for inline variants
    'ChatSource',                // CHAT_SOURCE_UNION discriminated union
    'ChatMoveDestination',       // CHAT_MOVE_DESTINATION_UNION discriminated union
    'ChatToolCallApprovedAction', // merged into ChatToolCallConfirmedAction
    'ChatToolCallDeniedAction',   // merged into ChatToolCallConfirmedAction
    'ChatToolCallConfirmedAction', // emitted as merged variant
    'ChatAction',                // source-only union covered by StateAction
    'MessageAttachment',            // MESSAGE_ATTACHMENT_UNION discriminated union
    'MessageAttachmentBase',        // base interface, flattened into the variant data classes via `extends`
    'SessionMetadata',              // base interface, flattened into SessionState / SessionSummary via `extends`
    'Customization',                // CUSTOMIZATION_UNION discriminated union
    'ChildCustomization',           // CHILD_CUSTOMIZATION_UNION discriminated union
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
    'FileSearchTargetBase',         // base interface, flattened into the file search target data classes via `extends`
    'SearchResultBase',             // base interface, flattened into the search result data classes via `extends`
    'ToolCallConfirmationState',    // TOOL_CALL_CONFIRMATION_STATE_UNION discriminated union
    'ChildCustomizationType',       // TS subset alias of CustomizationType; consumers reuse CustomizationType
    'CustomizationLoadState',       // CUSTOMIZATION_LOAD_STATE_UNION discriminated union
    'AuthRequiredErrorData',        // emitted by generateErrorsFile()
    'PermissionDeniedErrorData',    // emitted by generateErrorsFile()
    'UnsupportedProtocolVersionErrorData', // emitted by generateErrorsFile()
    'AhpError',                     // typed via JsonRpcError; not a Kotlin data class
    'AhpErrorDetailsMap',           // type-level mapping; not a Kotlin type
    'AhpErrorCode',                 // type-level alias over AhpErrorCodes const enum
    'AhpErrorCodeWithData',         // type-level alias; not a Kotlin type
    'JsonRpcErrorCode',             // type-level alias over JsonRpcErrorCodes const enum
    'ReconnectResult',              // RECONNECT_RESULT_UNION discriminated union
    'SessionOrigin',                // SESSION_ORIGIN_UNION discriminated union
    'AutomationTrigger',            // AUTOMATION_TRIGGER_UNION discriminated union
    'AutomationDisableCondition', // AUTOMATION_DISABLE_CONDITION_UNION discriminated union
    'AutomationTarget',           // AUTOMATION_TARGET_UNION discriminated union
    'AutomationRunOrigin',          // AUTOMATION_RUN_ORIGIN_UNION discriminated union
    'AutomationRunLifecycle',       // AUTOMATION_RUN_LIFECYCLE_UNION discriminated union
    'ForkChatSource',               // generateFixedChatSourceBranchKotlin()
    'SideChatSource',               // generateFixedChatSourceBranchKotlin()
    'ChangesetOperationTarget',     // generateChangesetOperationTargetKotlin()
    'CustomizationEnablement',      // generateCustomizationEnablementKotlin()
  ]);

  const missing = [...imported].filter(n => !coveredByLists.has(n) && !knownSpecial.has(n));
  if (missing.length > 0) {
    throw new Error(
      `generate-kotlin.ts exhaustiveness check failed.\n` +
      `The following types are exported from the protocol source modules but are not covered by the Kotlin generator:\n` +
      missing.map(n => `  - ${n}`).join('\n') + '\n\n' +
      `Add them to the appropriate list in scripts/generate-kotlin.ts:\n` +
      `  STATE_STRUCTS / STATE_ENUMS, COMMAND_STRUCTS / COMMAND_ENUMS,\n` +
      `  NOTIFICATION_STRUCTS / NOTIFICATION_ENUMS, ACTION_VARIANTS,\n` +
      `  or knownSpecial if they are generated via a non-list code path.`
    );
  }
}

// ─── Main Entry Point ────────────────────────────────────────────────────────

function generateVersionFile(project: Project): string {
  const { current, supported } = readProtocolVersions(project);

  const items = supported.map((v) => `    ${JSON.stringify(v)},`).join('\n');

  return (
    '// Generated from types/*.ts — do not edit\n\n' +
    `package ${PACKAGE}\n\n` +
    '/**\n' +
    ' * Current protocol version (SemVer `MAJOR.MINOR.PATCH`).\n' +
    ' */\n' +
    `public const val PROTOCOL_VERSION: String = ${JSON.stringify(current)}\n\n` +
    '/**\n' +
    ' * Every protocol version this library is willing to negotiate, ordered\n' +
    ' * most-preferred-first, independently of the development [PROTOCOL_VERSION].\n' +
    ' *\n' +
    ' * Pass this list (or a derived `List<String>`) as `protocolVersions` on\n' +
    ' * `InitializeParams` so the same client binary can fall back to older\n' +
    " * protocol versions if the host doesn't accept the newest one.\n" +
    ' */\n' +
    'public val SUPPORTED_PROTOCOL_VERSIONS: List<String> = listOf(\n' +
    items +
    '\n)\n' +
    `
/** Select the highest offered version in a supported caret range.
 * Null means the host must send UnsupportedProtocolVersion and close.
 * Malformed versions throw IllegalArgumentException.
 */
public fun negotiateProtocolVersion(offered: List<String>): String? {
    fun parse(version: String): List<Long> {
        require(Regex("(0|[1-9][0-9]*)\\\\.(0|[1-9][0-9]*)\\\\.(0|[1-9][0-9]*)").matches(version)) {
            "Invalid protocol version: $version"
        }
        return version.split('.').map {
            val value = it.toLongOrNull()
            require(value != null) { "Invalid protocol version: $version" }
            value
        }
    }
    fun compare(a: List<Long>, b: List<Long>): Int {
        for (i in 0..2) {
            val comparison = a[i].compareTo(b[i])
            if (comparison != 0) return comparison
        }
        return 0
    }
    val baselines = SUPPORTED_PROTOCOL_VERSIONS.map(::parse)
    var selected: String? = null
    var previous: List<Long>? = null
    for (version in offered) {
        val parts = parse(version)
        if (baselines.any { base ->
            parts[0] == base[0] && (parts[0] > 0 || parts[1] == base[1]) &&
                (parts[0] > 0 || parts[1] > 0 || parts[2] == base[2]) && compare(parts, base) >= 0
        } && (previous == null || compare(parts, previous) > 0)) {
            selected = version
            previous = parts
        }
    }
    return selected
}
`
  );
}

export function generateKotlinPackage(project: Project, outputDir: string): void {
  // Reset generator state so back-to-back invocations are deterministic.
  requiredPartialStructs.clear();
  void PACKAGE; // exported for future docs / re-export use; reference avoids unused warning.

  checkExhaustiveness(project);

  const generatedDir = path.join(
    outputDir,
    'src', 'main', 'kotlin', 'com', 'microsoft', 'agenthostprotocol', 'generated',
  );
  fs.mkdirSync(generatedDir, { recursive: true });

  fs.writeFileSync(path.join(generatedDir, 'State.generated.kt'), generateStateFile(project));
  fs.writeFileSync(path.join(generatedDir, 'Actions.generated.kt'), generateActionsFile(project));
  fs.writeFileSync(path.join(generatedDir, 'Commands.generated.kt'), generateCommandsFile(project));
  fs.writeFileSync(path.join(generatedDir, 'Notifications.generated.kt'), generateNotificationsFile(project));
  fs.writeFileSync(path.join(generatedDir, 'Errors.generated.kt'), generateErrorsFile(project));
  fs.writeFileSync(path.join(generatedDir, 'Messages.generated.kt'), generateMessagesFile());
  fs.writeFileSync(path.join(generatedDir, 'Version.generated.kt'), generateVersionFile(project));
}
