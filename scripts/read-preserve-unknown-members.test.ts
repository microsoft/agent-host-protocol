import assert from 'node:assert/strict';
import { describe, test } from 'node:test';
import { Project } from 'ts-morph';

import {
  aliasPreservesUnknownMembers,
  preservesUnknownMembers,
} from './read-preserve-unknown-members.js';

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

  test('aliasPreservesUnknownMembers rejects ambiguous duplicate aliases', () => {
    const project = new Project({ useInMemoryFileSystem: true });
    project.createSourceFile('/types/common/a.ts', 'export type Shared = { a: 1 };');
    project.createSourceFile('/types/channels-root/b.ts', '/** @preserveUnknownMembers */\nexport type Shared = { b: 2 };');

    assert.throws(
      () => aliasPreservesUnknownMembers(project, 'Shared'),
      /Type alias Shared is defined in multiple files/,
    );
  });

});
