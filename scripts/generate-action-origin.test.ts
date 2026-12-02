import assert from 'node:assert/strict';
import { resolve } from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';
import { Project } from 'ts-morph';
import { readActionOrigins } from './generate-action-origin.js';

const root = resolve(fileURLToPath(new URL('..', import.meta.url)));

function fixtureProject(source: string): Project {
  const project = new Project({ useInMemoryFileSystem: true });
  project.createSourceFile('/types/common/actions.ts', source);
  return project;
}

test('readActionOrigins parses the committed protocol actions', () => {
  const project = new Project({ tsConfigFilePath: resolve(root, 'types/tsconfig.json') });
  const actions = readActionOrigins(project);
  assert.ok(actions.length > 0);
  assert.ok(actions.some(a => a.scope === 'root'));
  assert.ok(actions.some(a => a.scope === 'session'));
  assert.ok(actions.some(a => a.scope === 'chat'));
});

test('readActionOrigins ignores leading @module JSDoc blocks and handles comments inside StateAction', () => {
  const project = fixtureProject(`
    /**
     * Module overview.
     *
     * @module actions
     * @category Root Actions
     * @clientDispatchable
     */

    /**
     * Updates a chat title.
     *
     * @category Chat Actions
     */
    export interface ChatTitleAction {
      type: ActionType.ChatTitle;
    }

    export enum ActionType {
      ChatTitle = 'chat/title',
    }

    export type StateAction =
      // Chat channel actions
      | /* inline note */ ChatTitleAction;
  `);

  const actions = readActionOrigins(project);
  assert.deepEqual(actions, [
    {
      name: 'ChatTitleAction',
      actionType: 'chat/title',
      enumRef: 'ActionType.ChatTitle',
      scope: 'chat',
      isClientDispatchable: false,
    },
  ]);
});

test('readActionOrigins rejects missing or unrecognized @category tags instead of defaulting to session', () => {
  const missingCategory = fixtureProject(`
    export enum ActionType {
      Custom = 'custom/changed',
    }
    /** Missing category tag. */
    export interface CustomAction {
      type: ActionType.Custom;
    }
    export type StateAction = CustomAction;
  `);
  assert.throws(
    () => readActionOrigins(missingCategory),
    /CustomAction.*missing or unrecognized @category/,
  );

  const typoCategory = fixtureProject(`
    export enum ActionType {
      Search = 'search/changed',
    }
    /** @category Search Action */
    export interface SearchTypoAction {
      type: ActionType.Search;
    }
    export type StateAction = SearchTypoAction;
  `);
  assert.throws(
    () => readActionOrigins(typoCategory),
    /SearchTypoAction.*missing or unrecognized @category 'Search Action'/,
  );
});

test('readActionOrigins rejects actions whose type discriminant cannot be resolved', () => {
  const badDiscriminant = fixtureProject(`
    export enum ActionType {
      Known = 'root/known',
    }
    /** @category Root Actions */
    export interface BrokenAction {
      type: ActionType.Unknown;
    }
    export type StateAction = BrokenAction;
  `);
  assert.throws(
    () => readActionOrigins(badDiscriminant),
    /Could not resolve action type for BrokenAction/,
  );
});
