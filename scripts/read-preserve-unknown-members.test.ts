import assert from 'node:assert/strict';
import path from 'node:path';
import { describe, test } from 'node:test';
import { fileURLToPath } from 'node:url';
import { Project } from 'ts-morph';

import {
  aliasPreservesUnknownMembers,
  preservesUnknownMembers,
} from './read-preserve-unknown-members.js';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

describe('read-preserve-unknown-members', () => {
  test('reads @preserveUnknownMembers on interfaces and type aliases while ignoring @module docs', () => {
    const project = new Project({ useInMemoryFileSystem: true });
    const sf = project.createSourceFile('/types/common/fixture.ts', `
/**
 * File-level module summary that must not leak onto the first declaration.
 * @module fixture
 * @preserveUnknownMembers
 */

/** Plain interface without the tag. */
export interface PlainConfig {
  id: string;
}

/**
 * Editable config that preserves unknown fields.
 * @preserveUnknownMembers
 */
export interface EditableConfig {
  id: string;
}

/**
 * Annotated union alias.
 * @preserveUnknownMembers
 */
export type EditableUnion = { kind: 'a' } | { kind: 'b' };
`);

    assert.equal(preservesUnknownMembers(sf.getInterfaceOrThrow('PlainConfig')), false);
    assert.equal(preservesUnknownMembers(sf.getInterfaceOrThrow('EditableConfig')), true);
    assert.equal(preservesUnknownMembers(sf.getTypeAliasOrThrow('EditableUnion')), true);
    assert.equal(aliasPreservesUnknownMembers(project, 'EditableUnion'), true);
  });

  test('rejects @preserveUnknownMembers with a value or repeated tags', () => {
    const project = new Project({ useInMemoryFileSystem: true });
    const sf = project.createSourceFile('/types/common/invalid.ts', `
/** @preserveUnknownMembers yes */
export interface WithValue {}

/**
 * @preserveUnknownMembers
 * @preserveUnknownMembers
 */
export interface RepeatedInOneBlock {}

/** @preserveUnknownMembers */
/** @preserveUnknownMembers */
export interface RepeatedAcrossBlocks {}
`);

    for (const name of ['WithValue', 'RepeatedInOneBlock', 'RepeatedAcrossBlocks']) {
      assert.throws(
        () => preservesUnknownMembers(sf.getInterfaceOrThrow(name)),
        /@preserveUnknownMembers must appear once, without a value/,
      );
    }
  });

  test('aliasPreservesUnknownMembers rejects missing and ambiguous duplicate aliases', () => {
    const project = new Project({ useInMemoryFileSystem: true });
    project.createSourceFile('/types/common/a.ts', 'export type Shared = { a: 1 };');
    project.createSourceFile('/types/channels-root/b.ts', '/** @preserveUnknownMembers */\nexport type Shared = { b: 2 };');

    assert.throws(
      () => aliasPreservesUnknownMembers(project, 'MissingAlias'),
      /Type alias MissingAlias not found/,
    );
    assert.throws(
      () => aliasPreservesUnknownMembers(project, 'Shared'),
      /Type alias Shared is defined in multiple files/,
    );
  });

  test('resolves CustomizationEnablement in the canonical protocol types project', () => {
    const project = new Project({
      tsConfigFilePath: path.join(ROOT, 'types', 'tsconfig.json'),
    });
    assert.equal(typeof aliasPreservesUnknownMembers(project, 'CustomizationEnablement'), 'boolean');
  });
});
