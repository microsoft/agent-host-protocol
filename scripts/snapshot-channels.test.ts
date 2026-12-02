import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';
import { Node, Project } from 'ts-morph';
import { SNAPSHOT_CHANNELS } from './snapshot-channels.js';

const root = resolve(fileURLToPath(new URL('..', import.meta.url)));

test('SNAPSHOT_CHANNELS has unique schemes, valid identifiers, and unique non-Empty variants', () => {
  assert.ok(SNAPSHOT_CHANNELS.length > 0, 'SNAPSHOT_CHANNELS must not be empty');

  const schemes = new Set<string>();
  const nonEmptyVariants = new Map<string, string>();
  const nonEmptyTypes = new Map<string, string>();

  for (const entry of SNAPSHOT_CHANNELS) {
    assert.match(entry.scheme, /^ahp-[a-z0-9-]+$/, `Invalid channel scheme: ${entry.scheme}`);
    assert.match(entry.variant, /^[A-Z][A-Za-z0-9]*$/, `Invalid variant name: ${entry.variant}`);
    assert.match(entry.type, /^[A-Z][A-Za-z0-9]*State$/, `Invalid state type name: ${entry.type}`);

    assert.equal(schemes.has(entry.scheme), false, `Duplicate channel scheme: ${entry.scheme}`);
    schemes.add(entry.scheme);

    if (entry.variant === 'Empty') {
      assert.equal(entry.type, 'EmptyState', `${entry.scheme}: Empty variant must map to EmptyState`);
    } else {
      assert.notEqual(entry.type, 'EmptyState', `${entry.scheme}: EmptyState must use the Empty variant`);
      assert.equal(
        nonEmptyVariants.has(entry.variant),
        false,
        `Duplicate non-Empty variant ${entry.variant} for ${entry.scheme} and ${nonEmptyVariants.get(entry.variant)}`,
      );
      nonEmptyVariants.set(entry.variant, entry.scheme);
      assert.equal(
        nonEmptyTypes.has(entry.type),
        false,
        `Duplicate non-Empty state type ${entry.type} for ${entry.scheme} and ${nonEmptyTypes.get(entry.type)}`,
      );
      nonEmptyTypes.set(entry.type, entry.scheme);
    }
  }
});

test('SNAPSHOT_CHANNELS matches the Channel URIs table in docs/specification/subscriptions.md', () => {
  const spec = readFileSync(resolve(root, 'docs/specification/subscriptions.md'), 'utf-8');
  const section = spec.split('### Channel URIs\n')[1]?.split('\n## ')[0];
  assert.ok(section, '### Channel URIs section must exist in docs/specification/subscriptions.md');

  const specChannels = new Map<string, string>();
  for (const match of section.matchAll(/^\| `([a-z0-9-]+):[^`]*` \| `([A-Za-z0-9]+)` \|/gm)) {
    const [, scheme, stateType] = match;
    assert.equal(specChannels.has(scheme), false, `Duplicate scheme ${scheme} in subscriptions.md`);
    specChannels.set(scheme, stateType);
  }

  assert.ok(specChannels.size > 0, 'Channel URIs table must list at least one channel');

  const registryChannels = new Map<string, string>(
    SNAPSHOT_CHANNELS.map(entry => [entry.scheme, entry.type]),
  );

  assert.deepEqual(
    [...registryChannels.entries()].sort(([a], [b]) => a.localeCompare(b)),
    [...specChannels.entries()].sort(([a], [b]) => a.localeCompare(b)),
    'scripts/snapshot-channels.ts must stay in sync with docs/specification/subscriptions.md',
  );
});

test('SNAPSHOT_CHANNELS state types match the Snapshot.state union in types/common/state.ts', () => {
  const project = new Project({ tsConfigFilePath: resolve(root, 'types/tsconfig.json') });
  const stateFile = project.getSourceFileOrThrow(resolve(root, 'types/common/state.ts'));
  const snapshotIface = stateFile.getInterfaceOrThrow('Snapshot');
  const stateProp = snapshotIface.getPropertyOrThrow('state');
  const typeNode = stateProp.getTypeNodeOrThrow();

  assert.ok(Node.isUnionTypeNode(typeNode), 'Snapshot.state must be a union type');
  const unionTypes = typeNode.getTypeNodes().map(node => node.getText().trim());
  const expectedTypes = [...new Set(SNAPSHOT_CHANNELS.map(entry => entry.type))].sort();

  assert.deepEqual(
    [...new Set(unionTypes)].sort(),
    expectedTypes,
    'scripts/snapshot-channels.ts state types must match Snapshot.state in types/common/state.ts',
  );
  assert.equal(unionTypes.length, new Set(unionTypes).size, 'Snapshot.state must not list duplicate state types');
});
