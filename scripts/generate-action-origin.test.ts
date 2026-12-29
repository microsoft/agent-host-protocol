import assert from 'node:assert/strict';
import test from 'node:test';
import { Project } from 'ts-morph';
import { readActionOrigins } from './generate-action-origin.js';

function fixtureProject(source: string): Project {
  const project = new Project({ useInMemoryFileSystem: true });
  project.createSourceFile('/types/common/actions.ts', source);
  return project;
}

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
