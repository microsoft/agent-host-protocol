/**
 * Validates the generated JSON Schema files (schema/*.json) are self-contained
 * and strict-oneOf-safe. Guards the two correctness bugs fixed for
 * microsoft/agent-host-protocol#302:
 *   1. no `oneOf` branch is an empty `{}` schema (which matches any value and
 *      breaks strict `oneOf` validation for every union type alias), and
 *   2. no `$ref` is dangling (every `#/$defs/<name>` reference resolves to a
 *      defined `$def`, so each schema is self-contained).
 *
 * Run: npx tsx --test scripts/generate-json-schema.test.ts
 */

import { describe, it, before } from 'node:test';
import { strict as assert } from 'node:assert';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { Project } from 'ts-morph';
import { generateJsonSchemas, typeAdmitsUndefined } from './generate-json-schema.js';
import { ActionType } from '../types/common/actions.js';
import { SessionLifecycle, SessionStatus } from '../types/channels-session/state.js';
import { sessionReducer } from '../types/channels-session/reducer.js';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const SCHEMA_FILES = [
  'state.schema.json',
  'actions.schema.json',
  'commands.schema.json',
  'notifications.schema.json',
  'errors.schema.json',
];

type JsonNode = Record<string, unknown> | unknown[] | string | number | boolean | null;

function loadSchema(file: string): Record<string, unknown> {
  return JSON.parse(readFileSync(resolve(root, 'schema', file), 'utf-8'));
}

// Every `#/$defs/<name>` reference target reachable in the schema.
function collectRefTargets(node: JsonNode, acc: Set<string>): void {
  if (Array.isArray(node)) {
    for (const child of node) collectRefTargets(child as JsonNode, acc);
    return;
  }
  if (node && typeof node === 'object') {
    const ref = (node as Record<string, unknown>).$ref;
    if (typeof ref === 'string') {
      const m = ref.match(/^#\/\$defs\/(.*)$/);
      if (m) acc.add(m[1]);
    }
    const not = (node as Record<string, unknown>).not;
    if (not) collectRefTargets(not as JsonNode, acc);
    for (const value of Object.values(node)) collectRefTargets(value as JsonNode, acc);
  }
}

// Count `oneOf` branches that are an empty `{}` (matches any value).
function countEmptyOneOfBranches(node: JsonNode): number {
  let count = 0;
  if (Array.isArray(node)) {
    for (const child of node) count += countEmptyOneOfBranches(child as JsonNode);
    return count;
  }
  if (node && typeof node === 'object') {
    const oneOf = (node as Record<string, unknown>).oneOf;
    if (Array.isArray(oneOf)) {
      count += oneOf.filter(
        (branch) => branch && typeof branch === 'object' && Object.keys(branch).length === 0,
      ).length;
    }
    for (const value of Object.values(node)) count += countEmptyOneOfBranches(value as JsonNode);
  }
  return count;
}

function dereferenceSchema(
  root: Record<string, unknown>,
  schema: Record<string, unknown>,
): Record<string, unknown> {
  const ref = schema.$ref;
  if (typeof ref !== 'string') {
    return schema;
  }
  const match = ref.match(/^#\/\$defs\/(.+)$/);
  assert.ok(match, `unsupported schema ref: ${ref}`);
  const defs = root.$defs as Record<string, Record<string, unknown>>;
  const resolved = defs[match[1]];
  assert.ok(resolved, `missing schema def for ${ref}`);
  return resolved;
}

function schemaAccepts(
  root: Record<string, unknown>,
  node: JsonNode,
  value: unknown,
): boolean {
  if (!node || typeof node !== 'object' || Array.isArray(node)) {
    return true;
  }

  const schema = dereferenceSchema(root, node as Record<string, unknown>);
  const oneOf = schema.oneOf;
  if (Array.isArray(oneOf) &&
      oneOf.filter(branch => schemaAccepts(root, branch as JsonNode, value)).length !== 1) {
    return false;
  }

  const allOf = schema.allOf;
  if (Array.isArray(allOf) &&
      !allOf.every(branch => schemaAccepts(root, branch as JsonNode, value))) {
    return false;
  }

  if (schema.not && schemaAccepts(root, schema.not as JsonNode, value)) {
    return false;
  }

  if ('const' in schema) {
    return value === schema.const;
  }

  if (Array.isArray(schema.enum) && !schema.enum.includes(value)) {
    return false;
  }

  if (schema.contains && Array.isArray(value)) {
    const matches = value.filter(item => schemaAccepts(root, schema.contains as JsonNode, item)).length;
    const minimum = typeof schema.minContains === 'number' ? schema.minContains : 1;
    if (matches < minimum || (typeof schema.maxContains === 'number' && matches > schema.maxContains)) {
      return false;
    }
  }

  if (schema.type === 'object' || schema.required || schema.properties) {
    if (!value || typeof value !== 'object' || Array.isArray(value)) {
      return false;
    }
    const record = value as Record<string, unknown>;
    const required = Array.isArray(schema.required) ? schema.required : [];
    if (required.some((property) => !(property in record))) {
      return false;
    }
    const properties = (schema.properties as Record<string, JsonNode> | undefined) ?? {};
    return Object.entries(properties).every(([name, propertySchema]) => {
      if (!(name in record)) {
        return true;
      }
      return schemaAccepts(root, propertySchema, record[name]);
    });
  }

  switch (schema.type) {
    case 'string':
      return typeof value === 'string' &&
        (typeof schema.minLength !== 'number' || [...value].length >= schema.minLength);
    case 'number':
    case 'integer':
      return typeof value === 'number' &&
        (schema.type !== 'integer' || Number.isInteger(value)) &&
        (typeof schema.minimum !== 'number' || value >= schema.minimum) &&
        (typeof schema.maximum !== 'number' || value <= schema.maximum);
    case 'boolean':
      return typeof value === 'boolean';
    case 'null':
      return value === null;
    case 'array':
      return Array.isArray(value) &&
        (!schema.items || value.every(item => schemaAccepts(root, schema.items as JsonNode, item)));
  }

  return true;
}

describe('@bitset JSON Schema generation', () => {
  it('uses the tag to accept combinations and documents every named value', () => {
    const project = new Project({ useInMemoryFileSystem: true });
    project.createSourceFile('/types/common/state.ts', `
      /** Status flags. @nonexhaustive @bitset */
      export enum Tagged {
        /** The first flag. */
        First = 1,
        /** Both flags together. */
        Combined = 1 | 2,
      }
      /** Bitset is just prose here. @nonexhaustive */
      export enum Untagged { First = 1, Second = 2 }
      export interface Example { tagged: Tagged; untagged: Untagged }
    `);
    const outDir = mkdtempSync(resolve(tmpdir(), 'ahp-bitset-schema-'));
    try {
      generateJsonSchemas(project, outDir);
      const schema = JSON.parse(readFileSync(resolve(outDir, 'state.schema.json'), 'utf-8'));
      assert.deepEqual(schema.$defs.Tagged, {
        type: 'integer',
        minimum: 0,
        maximum: 0xffff_ffff,
        description: 'Status flags.\n\nKnown flags:\n\n- `First` (1): The first flag.\n- `Combined` (3): Both flags together.',
      });
      assert.deepEqual(schema.$defs.Untagged, {
        enum: [1, 2],
        type: 'number',
        description: 'Bitset is just prose here.',
      });
    } finally {
      rmSync(outDir, { recursive: true, force: true });
    }
  });
});

describe('generated JSON schemas', () => {
  for (const file of SCHEMA_FILES) {
    describe(file, () => {
      const schema = loadSchema(file);

      it('has no empty `{}` oneOf branch', () => {
        assert.equal(
          countEmptyOneOfBranches(schema as JsonNode),
          0,
          `${file} contains an empty {} oneOf branch (bug #302.1) — it matches any value and defeats strict oneOf validation`,
        );
      });

      it('has no dangling $ref (every referenced $def is defined)', () => {
        const targets = new Set<string>();
        collectRefTargets(schema as JsonNode, targets);
        const defs = new Set(Object.keys((schema.$defs as Record<string, unknown>) ?? {}));
        const dangling = [...targets].filter((name) => !defs.has(name)).sort();
        assert.deepEqual(
          dangling,
          [],
          `${file} references ${dangling.length} undefined $def(s) (bug #302.2): ${dangling.slice(0, 10).join(', ')}`,
        );
      });

      it('validates StateAction payloads without unresolved references', () => {
        if (file !== 'actions.schema.json' && file !== 'commands.schema.json') return;
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const action = { type: 'root/activeSessionsChanged', activeSessions: 0 };

        assert.equal(schemaAccepts(schema, defs.StateAction, action), true);
        for (const invalid of [
          { type: action.type },
          { ...action, activeSessions: '0' },
          { ...action, type: 'root/unknown' },
        ]) {
          assert.equal(schemaAccepts(schema, defs.StateAction, invalid), false, JSON.stringify(invalid));
        }
      });

      it('accepts all activity, read, and archived SessionStatus combinations', () => {
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        for (const activity of [SessionStatus.Idle, SessionStatus.Error, SessionStatus.InProgress, SessionStatus.InputNeeded]) {
          for (const flags of [0, SessionStatus.IsRead, SessionStatus.IsArchived, SessionStatus.IsRead | SessionStatus.IsArchived]) {
            const status = activity | flags;
            assert.equal(schemaAccepts(schema, defs.SessionStatus, status), true, `status ${status}`);
          }
        }
      });

      it('validates a session snapshot after marking it read', () => {
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const session = sessionReducer({
          provider: 'copilot',
          title: 'Test Session',
          status: SessionStatus.Idle,
          lifecycle: SessionLifecycle.Ready,
          activeClients: [],
          chats: [],
        }, { type: ActionType.SessionIsReadChanged, isRead: true });

        assert.equal(schemaAccepts(schema, defs.SessionState, session), true);
        assert.equal(schemaAccepts(schema, defs.SessionSummary, {
          ...session,
          resource: 'ahp-session:/test',
          createdAt: '2026-11-09T00:00:00Z',
          modifiedAt: '2026-11-09T00:00:00Z',
        }), true);
      });

      it('accepts forward-compatible uint32 status bits and rejects non-uint32 values', () => {
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const fixture = JSON.parse(readFileSync(resolve(
          root, 'types/test-cases/round-trips/005-session-status-unknown-bits-preserved.json',
        ), 'utf-8'));
        for (const value of [0, fixture.input, 0xffff_ffff]) {
          assert.equal(schemaAccepts(schema, defs.SessionStatus, value), true, `status ${value}`);
        }
        for (const value of [-1, 1.5, 0x1_0000_0000, '33', null]) {
          assert.equal(schemaAccepts(schema, defs.SessionStatus, value), false, `status ${value}`);
        }
      });

      it('enforces delivery counter, limit, and nonempty-frame bounds', () => {
        if (file !== 'notifications.schema.json') return;
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const limits = defs.ChannelReceiveLimits.properties as Record<string, Record<string, unknown>>;
        for (const property of Object.values(limits)) {
          assert.equal(property.type, 'integer');
          assert.equal(property.maximum, Number.MAX_SAFE_INTEGER);
          assert.equal(schemaAccepts(schema, property, Number.MAX_SAFE_INTEGER), true);
          assert.equal(schemaAccepts(schema, property, Number.MAX_SAFE_INTEGER + 1), false);
          assert.equal(schemaAccepts(schema, property, 1.5), false);
          assert.equal(schemaAccepts(schema, property, -1), false);
          assert.equal(schemaAccepts(schema, property, 0), false);
        }
        assert.equal('ChannelReceiveProgress' in defs, false);
        const frame = defs.ChannelFrameParams.properties as Record<string, Record<string, unknown>>;
        assert.equal(frame.data.minLength, 1);
        assert.equal(schemaAccepts(schema, frame.data, ''), false);
        assert.equal(schemaAccepts(schema, frame.data, '{'), true);
        assert.equal('messageId' in frame, false);
        assert.equal('subscriptionId' in frame, false);
        assert.equal('control' in frame, false);
        const credit = defs.ChannelCreditParams.properties as Record<string, Record<string, unknown>>;
        assert.equal(credit.consumedBytes.type, 'integer');
        assert.equal(schemaAccepts(schema, credit.consumedBytes, 0), true);
        assert.equal(schemaAccepts(schema, credit.consumedBytes, 1.5), false);
        assert.equal(schemaAccepts(schema, credit.consumedBytes, Number.MAX_SAFE_INTEGER + 1), false);
      });

      it('keeps TCP payloads minimal and validates the destination port', () => {
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        if (file === 'notifications.schema.json') {
          const data = defs.TcpDataParams.properties as Record<string, Record<string, unknown>>;
          assert.deepEqual(Object.keys(data).sort(), ['channel', 'data']);
          assert.equal(data.data.minLength, 1);
          for (const name of ['TcpEofParams', 'TcpResetParams']) {
            assert.deepEqual(Object.keys(defs[name].properties as Record<string, unknown>), ['channel']);
          }
        }
        if (file === 'commands.schema.json') {
          const creation = defs.CreateTcpConnectionParams.properties as Record<string, Record<string, unknown>>;
          assert.deepEqual(Object.keys(creation).sort(), ['_meta', 'channel', 'host', 'port']);
          for (const port of [1, 65535]) {
            assert.equal(schemaAccepts(schema, creation.port, port), true);
          }
          for (const port of [0, 65536, 1.5]) {
            assert.equal(schemaAccepts(schema, creation.port, port), false);
          }
        }
      });

      it('accepts resourceRead byte ranges and rejects invalid ranges', () => {
        if (file !== 'commands.schema.json') {
          return;
        }
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const params = defs.ResourceReadParams;
        const result = defs.ResourceReadResult;
        const base = { channel: 'ahp-root://', uri: 'file:///workspace/logo.png' };
        assert.equal((params.required as string[]).some(name => name === 'position' || name === 'length'), false);
        assert.equal((result.required as string[]).includes('size'), false);
        for (const value of [base, { ...base, position: 0 }, { ...base, length: 0 }, { ...base, position: 16, length: 16 }]) {
          assert.equal(schemaAccepts(schema, params as JsonNode, value), true, JSON.stringify(value));
        }
        for (const value of [
          { ...base, position: -1 },
          { ...base, position: 1.5 },
          { ...base, length: -1 },
          { ...base, length: 2.5 },
        ]) {
          assert.equal(schemaAccepts(schema, params as JsonNode, value), false, JSON.stringify(value));
        }
        const whole = { data: 'aGVsbG8=', encoding: 'base64' };
        for (const value of [whole, { ...whole, size: 52341 }, { data: '', encoding: 'base64', size: 0 }, { data: 'Aé😀', encoding: 'utf-8', size: 1024 }]) {
          assert.equal(schemaAccepts(schema, result as JsonNode, value), true, JSON.stringify(value));
        }
        for (const size of [-1, 1.5]) {
          assert.equal(schemaAccepts(schema, result as JsonNode, { ...whole, size }), false, `size ${size}`);
        }
      });

      it('preserves automation schedule restrictions', () => {
        if (file !== 'commands.schema.json') {
          return;
        }
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const schedules = defs.AutomationScheduleCapabilities;
        const properties = schedules.properties as Record<string, Record<string, unknown>>;
        assert.equal(properties.minIntervalMinutes.type, 'number');
      });

      it('exposes the optional authenticate token lifetime', () => {
        if (file !== 'commands.schema.json') {
          return;
        }
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const authenticate = defs.AuthenticateParams;
        const properties = authenticate.properties as Record<string, Record<string, unknown>>;
        const required = authenticate.required as string[];
        const expiresIn = properties.expiresIn;

        assert.equal(expiresIn.type, 'integer');
        assert.equal(expiresIn.minimum, 1);
        assert.equal(required.includes('expiresIn'), false);
        assert.match(expiresIn.description as string, /remaining lifetime, in seconds/);
        assert.match(expiresIn.description as string, /MUST be a positive integer/);
      });

      it('accepts an optional account-selection hint without requiring it for authentication', () => {
        if (file !== 'commands.schema.json') {
          return;
        }
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const authenticate = defs.AuthenticateParams;
        const base = { channel: 'ahp-root://', resource: 'https://api.example.com', token: 'test-token' };
        const values = [base, ...['selection-1', '', 42, null, {}, []].map(accountId => ({ ...base, accountId }))];
        assert.deepEqual(values.map(value => schemaAccepts(schema, authenticate as JsonNode, value)), [
          true, true, false, false, false, false, false,
        ]);
      });

      it('accepts an optional ID token without requiring it for authentication', () => {
        if (file !== 'commands.schema.json') {
          return;
        }
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const authenticate = defs.AuthenticateParams;
        const base = { channel: 'ahp-root://', resource: 'https://api.example.com', token: 'test-token' };
        const values = [base, ...['header.payload.signature', '', 42, null, {}, []].map(idToken => ({ ...base, idToken }))];
        assert.deepEqual(values.map(value => schemaAccepts(schema, authenticate as JsonNode, value)), [
          true, true, false, false, false, false, false,
        ]);
      });

      it('accepts optional, empty, single-kind, and combined automation disable conditions', () => {
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const afterRuns = { kind: 'afterRuns', max: 3 };
        const afterDate = { kind: 'afterDate', date: '2026-10-01T00:00:00Z' };
        const definition = {
          title: 'Triage',
          message: { text: 'go', origin: { kind: 'automation' } },
          session: {},
          enabled: false,
          triggers: [],
        };
        for (const type of ['AutomationDefinition', 'AutomationDefinitionPatch']) {
          const target = defs[type];
          if (!target) continue;
          const base = type === 'AutomationDefinition' ? definition : {};
          assert.equal(schemaAccepts(schema, target as JsonNode, base), true, `${type}: absent`);
          for (const conditions of [[], [afterRuns], [afterDate], [afterRuns, afterDate], [afterDate, afterRuns]]) {
            assert.equal(schemaAccepts(schema, target as JsonNode, {
              ...base,
              disableConditions: conditions,
            }), true, `${type}: ${JSON.stringify(conditions)}`);
          }
        }
      });

      it('rejects duplicate disable-condition kinds, including different values of the same kind', () => {
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const afterRuns = { kind: 'afterRuns', max: 3 };
        const afterDate = { kind: 'afterDate', date: '2026-10-01T00:00:00Z' };
        const duplicateConditions = [
          [afterRuns, afterRuns],
          [afterRuns, { kind: 'afterRuns', max: 5 }],
          [afterDate, afterDate],
          [afterDate, { kind: 'afterDate', date: '2026-11-01T00:00:00Z' }],
          [afterRuns, afterDate, afterRuns],
          [afterDate, afterRuns, afterDate],
        ];
        for (const type of ['AutomationDefinition', 'AutomationDefinitionPatch']) {
          const target = defs[type];
          if (!target) continue;
          const properties = target.properties as Record<string, JsonNode>;
          const conditions = properties.disableConditions;
          assert.ok(conditions, `${type} declares disableConditions`);
          for (const value of duplicateConditions) {
            assert.equal(schemaAccepts(schema, conditions, value), false, `${type}: ${JSON.stringify(value)}`);
          }
        }
      });

      it('rejects malformed disable-condition arrays and invalid run caps', () => {
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        for (const type of ['AutomationDefinition', 'AutomationDefinitionPatch']) {
          const target = defs[type];
          if (!target) continue;
          const properties = target.properties as Record<string, JsonNode>;
          for (const value of [
            null,
            { kind: 'afterRuns', max: 3 },
            [null],
            [{ kind: 'unknown' }],
            [{ kind: 'afterRuns' }],
            [{ kind: 'afterDate' }],
            [{ kind: 'afterRuns', max: 0 }],
            [{ kind: 'afterRuns', max: -1 }],
            [{ kind: 'afterRuns', max: 1.5 }],
            [{ kind: 'maxRuns', maxRuns: 3 }],
            [{ kind: 'finalDate', finalDate: '2026-10-01T00:00:00Z' }],
            [{ kind: 'afterRuns', maxRuns: 3 }],
            [{ kind: 'afterDate', finalDate: '2026-10-01T00:00:00Z' }],
          ]) {
            assert.equal(schemaAccepts(schema, properties.disableConditions, value), false, `${type}: ${JSON.stringify(value)}`);
          }
        }
      });

      it('optionally describes host path semantics in an extensible environment descriptor', () => {
        if (file !== 'commands.schema.json') {
          return;
        }
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const initializeResult = defs.InitializeResult;
        const properties = initializeResult.properties as Record<string, Record<string, unknown>>;
        assert.equal(properties.environment.$ref, '#/$defs/HostEnvironment');

        const environment = defs.HostEnvironment;
        assert.equal(environment.required, undefined);

        const base = { protocolVersion: '0.9.0', serverSeq: 0, snapshots: [] };
        assert.equal(schemaAccepts(schema, initializeResult, base), true);
        for (const value of [
          {},
          { pathStyle: 'posix' },
          { pathStyle: 'windows' },
        ]) {
          assert.equal(schemaAccepts(schema, initializeResult, { ...base, environment: value }), true);
        }
        for (const value of [
          null,
          { pathStyle: 'unknown' },
        ]) {
          assert.equal(schemaAccepts(schema, initializeResult, { ...base, environment: value }), false);
        }
      });

      it('distinguishes materialized and deferred turns by isDeferred', () => {
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const base = { id: 't1', message: { text: 'Hi', origin: { kind: 'user' } }, state: 'complete' };
        for (const valid of [
          { ...base, responseParts: [] },
          { ...base, responseParts: [], isDeferred: false },
          { ...base, isDeferred: true },
        ]) {
          assert.equal(schemaAccepts(schema, defs.Turn, valid), true, JSON.stringify(valid));
        }
        for (const invalid of [base, { ...base, isDeferred: false }]) {
          assert.equal(schemaAccepts(schema, defs.Turn, invalid), false, JSON.stringify(invalid));
        }
      });

      it('accepts any JSON value as structured tool content, but not as result metadata', () => {
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const result = { success: true, pastTenseMessage: 'Done' };
        const call = { toolCallId: 'tc1', toolName: 'lookup', displayName: 'Lookup', invocationMessage: 'Look up', confirmed: 'not-needed' };
        assert.equal(schemaAccepts(schema, defs.ToolCallResult, result), true);
        for (const structuredContent of [{ id: 1 }, [1, null], '', 1.5, false, null]) {
          const value = { ...result, structuredContent };
          assert.equal(schemaAccepts(schema, defs.ToolCallResult, value), true, JSON.stringify(value));
          for (const status of ['pending-result-confirmation', 'completed']) {
            assert.equal(schemaAccepts(schema, defs.ToolCallState, { ...call, ...value, status }), true, status);
          }
        }
        assert.equal(schemaAccepts(schema, defs.ToolCallResult, { ...result, resultMetadata: [] }), false);
      });

      it('allows output schema objects describing non-object results without relaxing tool inputs', () => {
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const tool = { name: 'lookup' };
        for (const outputSchema of [
          { type: 'array', items: { type: 'string' } },
          { anyOf: [{ type: 'number' }, { type: 'null' }] },
          {},
        ]) {
          assert.equal(schemaAccepts(schema, defs.ToolDefinition, { ...tool, outputSchema }), true, JSON.stringify(outputSchema));
        }
        for (const outputSchema of [null, [], 'array', { $schema: 42 }]) {
          assert.equal(schemaAccepts(schema, defs.ToolDefinition, { ...tool, outputSchema }), false, JSON.stringify(outputSchema));
        }
        assert.equal(schemaAccepts(schema, defs.ToolDefinition, { ...tool, inputSchema: { type: 'array' } }), false);
      });

      it('constrains every ChatOrigin branch to a distinct kind', () => {
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const chatOrigin = defs.ChatOrigin;
        const branches = chatOrigin.oneOf as Array<Record<string, unknown>>;
        const kinds = branches.map((branch) => {
          const properties = branch.properties as Record<string, Record<string, unknown>>;
          return properties.kind.const;
        });

        assert.deepEqual(kinds, ['user', 'fork', 'sideChat', 'tool']);
      });

      it('requires stable top-level turn identifiers for fork and side-chat provenance', () => {
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const chatOrigin = defs.ChatOrigin;
        const branches = chatOrigin.oneOf as Array<Record<string, unknown>>;
        const branchByKind = new Map(
          branches.map((branch) => {
            const properties = branch.properties as Record<string, Record<string, unknown>>;
            return [properties.kind.const as string, properties];
          }),
        );

        assert.deepEqual(branchByKind.get('fork')?.turnId?.type, 'string');
        assert.deepEqual(branchByKind.get('sideChat')?.turnId?.type, 'string');
        assert.deepEqual(branchByKind.get('sideChat')?.selection?.$ref, '#/$defs/SideChatSelection');

        const chatSource = defs.ChatSource;
        if (chatSource) {
          assert.deepEqual(defs.ForkChatSource?.properties?.kind?.const, 'fork');
          assert.deepEqual(defs.ForkChatSource?.properties?.turnId?.type, 'string');
          assert.deepEqual(defs.SideChatSource?.properties?.kind?.const, 'sideChat');
          assert.deepEqual(defs.SideChatSource?.properties?.turnId?.type, 'string');
          assert.deepEqual(defs.SideChatSource?.properties?.selection?.$ref, '#/$defs/SideChatSelection');
          assert.equal(defs.SideChatSource?.properties?.turn, undefined);
        }

        assert.deepEqual(defs.SideChatSelection?.required, ['text']);
        assert.deepEqual(defs.SideChatSelection?.properties?.text?.type, 'string');
        assert.deepEqual(defs.SideChatSelection?.properties?.responsePartId?.type, 'string');
      });

      it('accepts valid discriminated ChatSource payloads and rejects missing or unknown kinds', () => {
        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const chatSource = defs.ChatSource;
        if (!chatSource) {
          return;
        }

        assert.equal(
          schemaAccepts(schema, chatSource, {
            kind: 'fork',
            chat: 'ahp-chat:/source',
            turnId: 'turn-1',
          }),
          true,
        );
        assert.equal(
          schemaAccepts(schema, chatSource, {
            kind: 'sideChat',
            chat: 'ahp-chat:/source',
            turnId: 'turn-1',
            selection: {
              text: 'selected text',
              responsePartId: 'part-1',
            },
          }),
          true,
        );
        assert.equal(
          schemaAccepts(schema, chatSource, {
            chat: 'ahp-chat:/source',
            turnId: 'turn-1',
          }),
          false,
        );
        assert.equal(
          schemaAccepts(schema, chatSource, {
            kind: 'sideChat',
            chat: 'ahp-chat:/source',
            turnId: 'turn-1',
            selection: {},
          }),
          false,
        );
        assert.equal(
          schemaAccepts(schema, chatSource, {
            kind: 'unknown',
            chat: 'ahp-chat:/source',
            turnId: 'turn-1',
          }),
          false,
        );
      });

      it('constrains stable chat move destinations and results', () => {
        if (file !== 'commands.schema.json') {
          return;
        }

        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const destination = defs.ChatMoveDestination;
        assert.ok(destination, 'ChatMoveDestination must be emitted as a command definition');
        assert.equal(
          schemaAccepts(schema, destination, {
            kind: 'session',
            session: 'ahp-session:/destination',
            after: 'ahp-chat:/anchor',
          }),
          true,
        );
        assert.equal(
          schemaAccepts(schema, destination, {
            kind: 'newSession',
          }),
          true,
        );
        assert.equal(
          schemaAccepts(schema, destination, {
            kind: 'session',
          }),
          false,
        );
        assert.equal(
          schemaAccepts(schema, destination, {
            kind: 'unknown',
          }),
          false,
        );

        assert.deepEqual(defs.MoveChatParams.required, ['channel', 'destination']);
        assert.equal(
          Object.hasOwn(defs.MoveChatParams.properties as object, 'requestId'),
          false,
        );
        assert.deepEqual(defs.MoveChatResult.required, ['session']);
        assert.deepEqual(
          Object.keys(defs.MoveChatResult.properties as object),
          ['session'],
        );
      });

      it('exposes optional host-authoritative chat movability and its update action', () => {
        if (file !== 'state.schema.json' && file !== 'actions.schema.json') {
          return;
        }

        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        for (const name of ['ChatState', 'ChatSummary']) {
          const definition = defs[name];
          assert.ok(definition, `${name} must be emitted`);
          const properties = definition.properties as Record<string, Record<string, unknown>>;
          assert.equal(properties.movable.type, 'boolean');
          assert.equal(
            (definition.required as string[]).includes('movable'),
            false,
            `${name}.movable must remain optional so absence means false`,
          );
        }

        if (file === 'actions.schema.json') {
          const action = defs.ChatMovableChangedAction;
          assert.ok(action, 'ChatMovableChangedAction must be emitted');
          assert.deepEqual(action.required, ['type', 'movable']);
          const properties = action.properties as Record<string, Record<string, unknown>>;
          assert.equal(properties.type.const, 'chat/movableChanged');
          assert.equal(properties.movable.type, 'boolean');
        }
      });

      it('carries the complete authoritative session chat order', () => {
        if (file !== 'actions.schema.json') {
          return;
        }

        const defs = schema.$defs as Record<string, Record<string, unknown>>;
        const action = defs.SessionChatsReorderedAction;
        assert.ok(action, 'SessionChatsReorderedAction must be emitted');
        assert.deepEqual(action.required, ['type', 'chats']);
        const properties = action.properties as Record<string, Record<string, unknown>>;
        assert.equal(properties.chats.type, 'array');
        assert.deepEqual(properties.chats.items, { $ref: '#/$defs/URI' });
        assert.equal(Object.hasOwn(properties, 'destination'), false);
      });

    });
  }
});

describe('typeAdmitsUndefined', () => {
  // Guards the depth-aware union splitting these checks depend on: only a
  // *top-level* `undefined` member means the property may be absent on the
  // wire. A nested one (inside a generic argument, tuple, parenthesised union
  // or inline object) does not — the property itself is still always present.

  const admits: string[] = [
    'string | undefined',
    'undefined | string',
    'UsageInfo | undefined',
    'Changeset[] | undefined',
    'Record<string, unknown> | undefined',
    'A | B | undefined',
    '  string   |   undefined  ',
  ];

  const doesNotAdmit: string[] = [
    'string',
    'UsageInfo',
    'A | B',
    'Array<string | undefined>',
    'Record<string, string | undefined>',
    '[string | undefined]',
    '[ string | undefined ]',
    '{ a: string | undefined }',
    '(string | undefined)[]',
    'Map<string, A | undefined>',
  ];

  for (const typeText of admits) {
    it(`treats \`${typeText.trim()}\` as admitting undefined`, () => {
      assert.equal(typeAdmitsUndefined(typeText), true);
    });
  }

  for (const typeText of doesNotAdmit) {
    it(`treats \`${typeText}\` as NOT admitting undefined`, () => {
      assert.equal(typeAdmitsUndefined(typeText), false);
    });
  }
});

describe('`T | undefined` properties are not schema-required', () => {
  // The protocol writes a handful of properties as an explicit `T | undefined`
  // union rather than with a `?` question token, so that a producer building the
  // object literal in TypeScript is forced to mention the key and consciously
  // choose between a value and a clear (e.g. `session/activityChanged` clearing
  // the activity string).
  //
  // That is an authoring-time constraint only. `JSON.stringify` drops
  // `undefined` members, so on the wire such a property is simply **absent**,
  // exactly like an optional one — and every language generator emits it as
  // optional (`Option<T>` + `skip_serializing_if`, `*T` + `omitempty`,
  // `T? = null`). Listing them under `required` made the published schemas
  // reject the very traffic all five clients produce.
  //
  // Derived from the canonical sources rather than hardcoded, so a newly added
  // `T | undefined` property is covered automatically. Classification reuses the
  // generator's own `typeAdmitsUndefined` so the test and the generator can
  // never disagree about what qualifies (in particular, both treat only
  // *top-level* union members as admitting `undefined`).

  /** `interface name` → property names declared as an explicit `T | undefined` union. */
  const undefinedProps = new Map<string, Set<string>>();

  // Built lazily in `before` rather than at module load: constructing a ts-morph
  // Project is expensive, and doing it in the describe body would pay that cost
  // even when running a filtered subset of tests from this file.
  before(() => {
    const project = new Project({
      tsConfigFilePath: resolve(root, 'types/tsconfig.json'),
      skipAddingFilesFromTsConfig: false,
    });

    for (const sourceFile of project.getSourceFiles()) {
      for (const iface of sourceFile.getInterfaces()) {
        for (const prop of iface.getProperties()) {
          if (prop.hasQuestionToken()) {
            continue;
          }
          if (!typeAdmitsUndefined(prop.getTypeNode()?.getText() ?? '')) {
            continue;
          }
          let set = undefinedProps.get(iface.getName());
          if (!set) {
            set = new Set();
            undefinedProps.set(iface.getName(), set);
          }
          set.add(prop.getName());
        }
      }
    }
  });

  it('finds the known `T | undefined` properties in types/', () => {
    // Sanity-check the derivation itself: if this drops to zero because the
    // extraction broke, the per-schema assertions below would vacuously pass.
    assert.ok(
      undefinedProps.size > 0,
      'expected to find at least one `T | undefined` property in types/ — the extraction is probably broken',
    );
  });

  for (const file of SCHEMA_FILES) {
    it(`${file} marks none of them required`, () => {
      const schema = loadSchema(file);
      const defs = (schema.$defs as Record<string, Record<string, unknown>>) ?? {};
      const offenders: string[] = [];

      for (const [typeName, properties] of undefinedProps) {
        const def = defs[typeName];
        if (!def) {
          continue;
        }
        const required = Array.isArray(def.required) ? (def.required as string[]) : [];
        const declared = (def.properties as Record<string, unknown> | undefined) ?? {};
        for (const property of properties) {
          if (required.includes(property)) {
            offenders.push(`${typeName}.${property} is listed as required`);
          }
          // It must still be *declared* — dropping it from `required` is only
          // correct if the property itself is still described.
          if (!(property in declared)) {
            offenders.push(`${typeName}.${property} is missing from properties`);
          }
        }
      }

      assert.deepEqual(
        offenders.sort(),
        [],
        `${file}: a \`T | undefined\` property must be optional-but-declared, since it is absent on the wire and every client emits it as optional:\n  ${offenders.join('\n  ')}`,
      );
    });
  }
});

describe('JSON Schema generator edge-case validation', () => {
  function generateStateSchema(source: string): Record<string, unknown> {
    const project = new Project({ useInMemoryFileSystem: true });
    project.createSourceFile('/types/common/state.ts', source);
    const outDir = mkdtempSync(resolve(tmpdir(), 'ahp-schema-edge-'));
    try {
      generateJsonSchemas(project, outDir);
      return JSON.parse(readFileSync(resolve(outDir, 'state.schema.json'), 'utf-8'));
    } finally {
      rmSync(outDir, { recursive: true, force: true });
    }
  }

  it('preserves parenthesized union branches like (A | B) | (C | D) instead of stripping mismatched outer parens', () => {
    const schema = generateStateSchema(`
      export interface Example {
        value: (string | number) | (boolean | null);
      }
    `);
    const defs = schema.$defs as Record<string, { properties: Record<string, Record<string, unknown>> }>;
    const valueSchema = defs.Example.properties.value;
    assert.deepEqual(valueSchema.oneOf, [
      { oneOf: [{ type: 'string' }, { type: 'number' }] },
      { oneOf: [{ type: 'boolean' }, { type: 'null' }] },
    ]);
  });

  it('rejects empty, duplicate, and inverted numeric constraint tags', () => {
    assert.throws(
      () =>
        generateStateSchema(`
          export interface EmptyMin {
            /** @minimum */
            count: number;
          }
        `),
      /invalid @minimum/,
    );
    assert.throws(
      () =>
        generateStateSchema(`
          export interface DuplicateMin {
            /**
             * @minimum 1
             * @minimum 2
             */
            count: number;
          }
        `),
      /duplicate @minimum/,
    );
    assert.throws(
      () =>
        generateStateSchema(`
          export interface InvertedBounds {
            /**
             * @minimum 10
             * @maximum 5
             */
            count: number;
          }
        `),
      /@minimum \(10\) greater than @maximum \(5\)/,
    );
    assert.throws(
      () =>
        generateStateSchema(`
          export interface DuplicateUnique {
            /**
             * @uniqueItemsBy kind
             * @uniqueItemsBy kind
             */
            items: Array<{ kind: 'a' } | { kind: 'b' }>;
          }
        `),
      /duplicate @uniqueItemsBy/,
    );
  });

  it('ignores leading @module JSDoc when documenting enums and tolerates cyclic interface extends', () => {
    const schema = generateStateSchema(`
      /**
       * Module banner that must not leak into enum descriptions.
       * @module common/state
       */
      /** Actual enum summary. @exhaustive */
      export enum Mode {
        Fast = 'fast',
        Safe = 'safe',
      }
      export interface CycleA extends CycleB {
        a: Mode;
      }
      export interface CycleB extends CycleA {
        b: string;
      }
    `);
    const defs = schema.$defs as Record<string, Record<string, unknown>>;
    assert.equal(defs.Mode.description, 'Actual enum summary.');
    const cycleAProps = Object.keys(defs.CycleA.properties as Record<string, unknown>).sort();
    assert.deepEqual(cycleAProps, ['a', 'b']);
  });
});
