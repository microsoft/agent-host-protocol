/**
 * Action Origin Generator — Generates action classification types and the
 * IS_CLIENT_DISPATCHABLE map from @clientDispatchable JSDoc annotations
 * in types/actions.ts.
 */

import {
  Project,
  InterfaceDeclaration,
  Node,
  TypeAliasDeclaration,
  type TypeNode,
} from 'ts-morph';
import fs from 'fs';
import path from 'path';
import { findProtocolSourceFiles } from './find-protocol-sources.js';

const GENERATED_HEADER = `// Generated from types/actions.ts — do not edit
// Run \`npm run generate\` to regenerate.
`;

type ActionScope = 'root' | 'session' | 'chat' | 'canvas' | 'terminal' | 'changeset' | 'annotations' | 'resourceWatch' | 'search' | 'modelResponse' | 'automation' | 'automationRun';

const CATEGORY_TO_SCOPE = new Map<string, ActionScope>([
  ['Root Actions', 'root'],
  ['Session Actions', 'session'],
  ['Chat Actions', 'chat'],
  ['Canvas Actions', 'canvas'],
  ['Terminal Actions', 'terminal'],
  ['Changeset Actions', 'changeset'],
  ['Annotations Actions', 'annotations'],
  ['Resource Watch Actions', 'resourceWatch'],
  ['Search Actions', 'search'],
  ['Model Response Actions', 'modelResponse'],
  ['Automation Actions', 'automation'],
  ['Automation Run Actions', 'automationRun'],
]);

interface ActionInfo {
  /** The interface name (e.g. 'RootAgentsChangedAction') */
  name: string;
  /** The ActionType enum value string (e.g. 'root/agentsChanged') */
  actionType: string;
  /** The ActionType enum member name (e.g. 'ActionType.RootAgentsChanged') */
  enumRef: string;
  /** Which scope this action belongs to */
  scope: ActionScope;
  /** Whether the action is @clientDispatchable */
  isClientDispatchable: boolean;
}

function declarationDocs(node: InterfaceDeclaration | TypeAliasDeclaration) {
  return node.getJsDocs().filter(doc => !doc.getTags().some(tag => tag.getTagName() === 'module'));
}

function hasJsDocTag(node: InterfaceDeclaration | TypeAliasDeclaration, tagName: string): boolean {
  for (const doc of declarationDocs(node)) {
    for (const tag of doc.getTags()) {
      if (tag.getTagName() === tagName) return true;
    }
  }
  return false;
}

function getJsDocTag(node: InterfaceDeclaration | TypeAliasDeclaration, tagName: string): string | undefined {
  for (const doc of declarationDocs(node)) {
    for (const tag of doc.getTags()) {
      if (tag.getTagName() === tagName) {
        return tag.getCommentText()?.trim();
      }
    }
  }
  return undefined;
}

function extractUnionMemberNames(typeNode: TypeNode): string[] {
  let current = typeNode;
  while (Node.isParenthesizedTypeNode(current)) {
    current = current.getTypeNode();
  }
  if (Node.isUnionTypeNode(current)) {
    return current.getTypeNodes().flatMap(member => extractUnionMemberNames(member));
  }
  if (Node.isTypeReference(current)) {
    return [current.getTypeName().getText()];
  }
  const text = current.getText().trim();
  return text ? [text] : [];
}

/**
 * Resolves the string value of a `type: ActionType.X` property in an interface,
 * looking up the const enum value from the ActionType enum in the source file.
 */
function resolveActionType(
  iface: InterfaceDeclaration,
  enumValues: Map<string, string>,
): { actionType: string; enumRef: string } | undefined {
  const typeProp = iface.getProperty('type');
  if (!typeProp) return undefined;

  const typeNode = typeProp.getTypeNode();
  if (!typeNode) return undefined;

  const text = typeNode.getText();
  // e.g. "ActionType.RootAgentsChanged"
  const match = text.match(/^ActionType\.(\w+)$/);
  if (!match) return undefined;

  const enumMember = match[1];
  const value = enumValues.get(enumMember);
  if (value === undefined) return undefined;

  return { actionType: value, enumRef: text };
}

export function readActionOrigins(project: Project): ActionInfo[] {
  // After the channel-organized refactor, the `ActionType` enum and
  // `StateAction` union live in `types/common/actions.ts`, while the
  // individual action interfaces live in `types/channels-*/actions.ts`.
  // Look up declarations across every canonical actions file.
  const actionsFiles = findProtocolSourceFiles(project, 'actions.ts');
  if (actionsFiles.length === 0) {
    throw new Error('No canonical types/**/actions.ts files found in the project');
  }

  function findEnumAcross(name: string) {
    for (const sf of actionsFiles) {
      const e = sf.getEnum(name);
      if (e) return e;
    }
    return undefined;
  }
  function findTypeAliasAcross(name: string) {
    for (const sf of actionsFiles) {
      const ta = sf.getTypeAlias(name);
      if (ta) return ta;
    }
    return undefined;
  }
  function findInterfaceAcross(name: string) {
    for (const sf of actionsFiles) {
      const iface = sf.getInterface(name);
      if (iface) return iface;
    }
    return undefined;
  }

  // Parse ActionType enum values
  const enumValues = new Map<string, string>();
  const actionTypeEnum = findEnumAcross('ActionType');
  if (!actionTypeEnum) {
    throw new Error('ActionType enum not found in any types/**/actions.ts');
  }
  for (const member of actionTypeEnum.getMembers()) {
    const value = member.getValue();
    if (typeof value === 'string') {
      enumValues.set(member.getName(), value);
    }
  }

  // Find the StateAction union to know which types are in scope
  const stateActionAlias = findTypeAliasAcross('StateAction');
  if (!stateActionAlias) {
    throw new Error('StateAction type alias not found in any types/**/actions.ts');
  }
  // Extract interface/type-alias names from the union AST so comments inside
  // StateAction do not corrupt member names.
  const unionMembers = new Set(
    extractUnionMemberNames(stateActionAlias.getTypeNodeOrThrow()),
  );

  // Collect info for each action interface/type alias in the union
  const actions: ActionInfo[] = [];

  for (const name of unionMembers) {
    // Could be an interface or a type alias (SessionToolCallConfirmedAction is a type alias)
    const iface = findInterfaceAcross(name);
    const typeAlias = findTypeAliasAcross(name);
    const node = iface || typeAlias;

    if (!node) {
      throw new Error(`Could not find declaration for ${name} in any types/**/actions.ts`);
    }

    const category = getJsDocTag(node, 'category') ?? '';
    const scope = CATEGORY_TO_SCOPE.get(category);
    if (!scope) {
      throw new Error(
        `Action ${name} has missing or unrecognized @category '${category}'. ` +
        `Expected one of: ${[...CATEGORY_TO_SCOPE.keys()].join(', ')}.`,
      );
    }
    const isClientDispatchable = hasJsDocTag(node, 'clientDispatchable');

    // Resolve the action type discriminant
    let resolved: { actionType: string; enumRef: string } | undefined;

    if (iface) {
      resolved = resolveActionType(iface, enumValues);
    } else if (typeAlias) {
      // For type aliases (unions like SessionToolCallConfirmedAction),
      // look at the first union member to find the type discriminant
      const aliasType = typeAlias.getType();
      const unionTypes = aliasType.getUnionTypes();
      if (unionTypes.length > 0) {
        const typeProp = unionTypes[0].getProperty('type');
        if (typeProp) {
          const propType = typeProp.getValueDeclaration()?.getType() ?? typeProp.getTypeAtLocation(typeAlias);
          const literalValue = propType.getLiteralValue();
          if (typeof literalValue === 'string') {
            // Find the matching enum member
            for (const [memberName, memberValue] of enumValues) {
              if (memberValue === literalValue) {
                resolved = { actionType: literalValue, enumRef: `ActionType.${memberName}` };
                break;
              }
            }
          }
        }
      }
    }

    if (!resolved) {
      throw new Error(`Could not resolve action type for ${name}`);
    }

    actions.push({
      name,
      actionType: resolved.actionType,
      enumRef: resolved.enumRef,
      scope,
      isClientDispatchable,
    });
  }

  return actions;
}

export function generateActionOrigin(project: Project, outDir: string): void {
  const actions = readActionOrigins(project);

  // Generate output
  const rootActions = actions.filter(a => a.scope === 'root');
  const sessionActions = actions.filter(a => a.scope === 'session');
  const chatActions = actions.filter(a => a.scope === 'chat');
  const canvasActions = actions.filter(a => a.scope === 'canvas');
  const terminalActions = actions.filter(a => a.scope === 'terminal');
  const changesetActions = actions.filter(a => a.scope === 'changeset');
  const annotationsActions = actions.filter(a => a.scope === 'annotations');
  const resourceWatchActions = actions.filter(a => a.scope === 'resourceWatch');
  const searchActions = actions.filter(a => a.scope === 'search');
  const modelResponseActions = actions.filter(a => a.scope === 'modelResponse');
  const automationActions = actions.filter(a => a.scope === 'automation');
  const automationRunActions = actions.filter(a => a.scope === 'automationRun');
  const clientRootActions = rootActions.filter(a => a.isClientDispatchable);
  const serverRootActions = rootActions.filter(a => !a.isClientDispatchable);
  const clientSessionActions = sessionActions.filter(a => a.isClientDispatchable);
  const serverSessionActions = sessionActions.filter(a => !a.isClientDispatchable);
  const clientChatActions = chatActions.filter(a => a.isClientDispatchable);
  const serverChatActions = chatActions.filter(a => !a.isClientDispatchable);
  const clientCanvasActions = canvasActions.filter(a => a.isClientDispatchable);
  const serverCanvasActions = canvasActions.filter(a => !a.isClientDispatchable);
  const clientTerminalActions = terminalActions.filter(a => a.isClientDispatchable);
  const serverTerminalActions = terminalActions.filter(a => !a.isClientDispatchable);
  const clientChangesetActions = changesetActions.filter(a => a.isClientDispatchable);
  const serverChangesetActions = changesetActions.filter(a => !a.isClientDispatchable);
  const clientAnnotationsActions = annotationsActions.filter(a => a.isClientDispatchable);
  const serverAnnotationsActions = annotationsActions.filter(a => !a.isClientDispatchable);
  const clientResourceWatchActions = resourceWatchActions.filter(a => a.isClientDispatchable);
  const serverResourceWatchActions = resourceWatchActions.filter(a => !a.isClientDispatchable);
  const clientSearchActions = searchActions.filter(a => a.isClientDispatchable);
  const serverSearchActions = searchActions.filter(a => !a.isClientDispatchable);
  const clientModelResponseActions = modelResponseActions.filter(a => a.isClientDispatchable);
  const serverModelResponseActions = modelResponseActions.filter(a => !a.isClientDispatchable);
  const clientAutomationActions = automationActions.filter(a => a.isClientDispatchable);
  const serverAutomationActions = automationActions.filter(a => !a.isClientDispatchable);
  const clientAutomationRunActions = automationRunActions.filter(a => a.isClientDispatchable);
  const serverAutomationRunActions = automationRunActions.filter(a => !a.isClientDispatchable);

  const lines: string[] = [GENERATED_HEADER];

  // Imports
  lines.push(`import type {`);
  lines.push(`  StateAction,`);
  for (const a of actions) {
    lines.push(`  ${a.name},`);
  }
  lines.push(`} from './actions.js';`);
  lines.push(``);
  lines.push(`import { ActionType } from './actions.js';`);
  lines.push(``);

  // RootAction
  lines.push(`// ─── Per-channel Action Unions ───────────────────────────────────────────────`);
  lines.push(``);
  lines.push(`/** Union of all root-scoped actions. */`);
  lines.push(`export type RootAction =`);
  for (let i = 0; i < rootActions.length; i++) {
    lines.push(`  | ${rootActions[i].name}`);
  }
  lines.push(`;`);
  lines.push(``);

  // ClientRootAction
  lines.push(`/** Union of root actions that clients may dispatch. */`);
  lines.push(`export type ClientRootAction =`);
  for (let i = 0; i < clientRootActions.length; i++) {
    lines.push(`  | ${clientRootActions[i].name}`);
  }
  lines.push(`;`);
  lines.push(``);

  // ServerRootAction
  lines.push(`/** Union of root actions that only the server may produce. */`);
  lines.push(`export type ServerRootAction =`);
  for (let i = 0; i < serverRootActions.length; i++) {
    lines.push(`  | ${serverRootActions[i].name}`);
  }
  lines.push(`;`);
  lines.push(``);

  // SessionAction
  lines.push(`/** Union of all session-scoped actions. */`);
  lines.push(`export type SessionAction =`);
  for (let i = 0; i < sessionActions.length; i++) {
    lines.push(`  | ${sessionActions[i].name}`);
  }
  lines.push(`;`);
  lines.push(``);

  // ClientSessionAction
  lines.push(`/** Union of session actions that clients may dispatch. */`);
  lines.push(`export type ClientSessionAction =`);
  for (let i = 0; i < clientSessionActions.length; i++) {
    lines.push(`  | ${clientSessionActions[i].name}`);
  }
  lines.push(`;`);
  lines.push(``);

  // ServerSessionAction
  lines.push(`/** Union of session actions that only the server may produce. */`);
  lines.push(`export type ServerSessionAction =`);
  for (let i = 0; i < serverSessionActions.length; i++) {
    lines.push(`  | ${serverSessionActions[i].name}`);
  }
  lines.push(`;`);
  lines.push(``);

  // ChatAction
  lines.push(`/** Union of all chat-scoped actions. */`);
  lines.push(`export type ChatAction =`);
  for (let i = 0; i < chatActions.length; i++) {
    lines.push(`  | ${chatActions[i].name}`);
  }
  lines.push(`;`);
  lines.push(``);

  // ClientChatAction
  lines.push(`/** Union of chat actions that clients may dispatch. */`);
  lines.push(`export type ClientChatAction =`);
  for (let i = 0; i < clientChatActions.length; i++) {
    lines.push(`  | ${clientChatActions[i].name}`);
  }
  lines.push(`;`);
  lines.push(``);

  // ServerChatAction
  lines.push(`/** Union of chat actions that only the server may produce. */`);
  lines.push(`export type ServerChatAction =`);
  for (let i = 0; i < serverChatActions.length; i++) {
    lines.push(`  | ${serverChatActions[i].name}`);
  }
  lines.push(`;`);
  lines.push(``);

  // CanvasAction
  lines.push(`/** Union of all canvas-scoped actions. */`);
  lines.push(`export type CanvasAction =`);
  for (const a of canvasActions) {
    lines.push(`  | ${a.name}`);
  }
  lines.push(`;`);
  lines.push(``);

  lines.push(`/** Union of canvas actions that clients may dispatch. */`);
  lines.push(`export type ClientCanvasAction =`);
  if (clientCanvasActions.length === 0) {
    lines.push(`  never`);
  } else {
    for (const a of clientCanvasActions) {
      lines.push(`  | ${a.name}`);
    }
  }
  lines.push(`;`);
  lines.push(``);

  lines.push(`/** Union of canvas actions that only the server may produce. */`);
  lines.push(`export type ServerCanvasAction =`);
  if (serverCanvasActions.length === 0) {
    lines.push(`  never`);
  } else {
    for (const a of serverCanvasActions) {
      lines.push(`  | ${a.name}`);
    }
  }
  lines.push(`;`);
  lines.push(``);

  // TerminalAction
  lines.push(`/** Union of all terminal-scoped actions. */`);
  lines.push(`export type TerminalAction =`);
  for (let i = 0; i < terminalActions.length; i++) {
    lines.push(`  | ${terminalActions[i].name}`);
  }
  lines.push(`;`);
  lines.push(``);

  // ClientTerminalAction
  lines.push(`/** Union of terminal actions that clients may dispatch. */`);
  lines.push(`export type ClientTerminalAction =`);
  for (let i = 0; i < clientTerminalActions.length; i++) {
    lines.push(`  | ${clientTerminalActions[i].name}`);
  }
  lines.push(`;`);
  lines.push(``);

  // ServerTerminalAction
  lines.push(`/** Union of terminal actions that only the server may produce. */`);
  lines.push(`export type ServerTerminalAction =`);
  for (let i = 0; i < serverTerminalActions.length; i++) {
    lines.push(`  | ${serverTerminalActions[i].name}`);
  }
  lines.push(`;`);
  lines.push(``);

  // ChangesetAction
  lines.push(`/** Union of all changeset-scoped actions. */`);
  lines.push(`export type ChangesetAction =`);
  for (let i = 0; i < changesetActions.length; i++) {
    lines.push(`  | ${changesetActions[i].name}`);
  }
  lines.push(`;`);
  lines.push(``);

  // ClientChangesetAction
  lines.push(`/** Union of changeset actions that clients may dispatch. */`);
  lines.push(`export type ClientChangesetAction =`);
  if (clientChangesetActions.length === 0) {
    lines.push(`  never`);
  } else {
    for (let i = 0; i < clientChangesetActions.length; i++) {
      lines.push(`  | ${clientChangesetActions[i].name}`);
    }
  }
  lines.push(`;`);
  lines.push(``);

  // ServerChangesetAction
  lines.push(`/** Union of changeset actions that only the server may produce. */`);
  lines.push(`export type ServerChangesetAction =`);
  if (serverChangesetActions.length === 0) {
    lines.push(`  never`);
  } else {
    for (let i = 0; i < serverChangesetActions.length; i++) {
      lines.push(`  | ${serverChangesetActions[i].name}`);
    }
  }
  lines.push(`;`);
  lines.push(``);

  // AnnotationsAction
  lines.push(`/** Union of all annotations-scoped actions. */`);
  lines.push(`export type AnnotationsAction =`);
  if (annotationsActions.length === 0) {
    lines.push(`  never`);
  } else {
    for (let i = 0; i < annotationsActions.length; i++) {
      lines.push(`  | ${annotationsActions[i].name}`);
    }
  }
  lines.push(`;`);
  lines.push(``);

  // ClientAnnotationsAction
  lines.push(`/** Union of annotations actions that clients may dispatch. */`);
  lines.push(`export type ClientAnnotationsAction =`);
  if (clientAnnotationsActions.length === 0) {
    lines.push(`  never`);
  } else {
    for (let i = 0; i < clientAnnotationsActions.length; i++) {
      lines.push(`  | ${clientAnnotationsActions[i].name}`);
    }
  }
  lines.push(`;`);
  lines.push(``);

  // ServerAnnotationsAction
  lines.push(`/** Union of annotations actions that only the server may produce. */`);
  lines.push(`export type ServerAnnotationsAction =`);
  if (serverAnnotationsActions.length === 0) {
    lines.push(`  never`);
  } else {
    for (let i = 0; i < serverAnnotationsActions.length; i++) {
      lines.push(`  | ${serverAnnotationsActions[i].name}`);
    }
  }
  lines.push(`;`);
  lines.push(``);

  // ResourceWatchAction
  lines.push(`/** Union of all resource-watch-scoped actions. */`);
  lines.push(`export type ResourceWatchAction =`);
  if (resourceWatchActions.length === 0) {
    lines.push(`  never`);
  } else {
    for (let i = 0; i < resourceWatchActions.length; i++) {
      lines.push(`  | ${resourceWatchActions[i].name}`);
    }
  }
  lines.push(`;`);
  lines.push(``);

  // ClientResourceWatchAction
  lines.push(`/** Union of resource-watch actions that clients may dispatch. */`);
  lines.push(`export type ClientResourceWatchAction =`);
  if (clientResourceWatchActions.length === 0) {
    lines.push(`  never`);
  } else {
    for (let i = 0; i < clientResourceWatchActions.length; i++) {
      lines.push(`  | ${clientResourceWatchActions[i].name}`);
    }
  }
  lines.push(`;`);
  lines.push(``);

  // ServerResourceWatchAction
  lines.push(`/** Union of resource-watch actions that only the server may produce. */`);
  lines.push(`export type ServerResourceWatchAction =`);
  if (serverResourceWatchActions.length === 0) {
    lines.push(`  never`);
  } else {
    for (let i = 0; i < serverResourceWatchActions.length; i++) {
      lines.push(`  | ${serverResourceWatchActions[i].name}`);
    }
  }
  lines.push(`;`);
  lines.push(``);

  // SearchAction, ModelResponseAction
  for (const [name, doc, list] of [
    ['SearchAction', 'Union of all search-scoped actions.', searchActions],
    ['ClientSearchAction', 'Union of search actions that clients may dispatch.', clientSearchActions],
    ['ServerSearchAction', 'Union of search actions that only the server may produce.', serverSearchActions],
    ['ModelResponseAction', 'Union of all model-response-scoped actions.', modelResponseActions],
    ['ClientModelResponseAction', 'Union of model response actions that clients may dispatch.', clientModelResponseActions],
    ['ServerModelResponseAction', 'Union of model response actions that only the server may produce.', serverModelResponseActions],
  ] as const) {
    lines.push(`/** ${doc} */`);
    lines.push(`export type ${name} =`);
    if (list.length === 0) {
      lines.push(`  never`);
    } else {
      for (const a of list) {
        lines.push(`  | ${a.name}`);
      }
    }
    lines.push(`;`);
    lines.push(``);
  }

  // AutomationAction
  lines.push(`/** Union of all automation-scoped actions. */`);
  lines.push(`export type AutomationAction =`);
  for (const a of automationActions) {
    lines.push(`  | ${a.name}`);
  }
  lines.push(`;`);
  lines.push(``);

  lines.push(`/** Union of automation actions that clients may dispatch. */`);
  lines.push(`export type ClientAutomationAction =`);
  if (clientAutomationActions.length === 0) {
    lines.push(`  never`);
  } else {
    for (const a of clientAutomationActions) {
      lines.push(`  | ${a.name}`);
    }
  }
  lines.push(`;`);
  lines.push(``);

  lines.push(`/** Union of automation actions that only the server may produce. */`);
  lines.push(`export type ServerAutomationAction =`);
  for (const a of serverAutomationActions) {
    lines.push(`  | ${a.name}`);
  }
  lines.push(`;`);
  lines.push(``);

  // AutomationRunAction
  lines.push(`/** Union of all automation-run-scoped actions. */`);
  lines.push(`export type AutomationRunAction =`);
  for (const a of automationRunActions) {
    lines.push(`  | ${a.name}`);
  }
  lines.push(`;`);
  lines.push(``);

  lines.push(`/** Union of automation-run actions that clients may dispatch. */`);
  lines.push(`export type ClientAutomationRunAction =`);
  for (const a of clientAutomationRunActions) {
    lines.push(`  | ${a.name}`);
  }
  lines.push(`;`);
  lines.push(``);

  lines.push(`/** Union of automation-run actions that only the server may produce. */`);
  lines.push(`export type ServerAutomationRunAction =`);
  for (const a of serverAutomationRunActions) {
    lines.push(`  | ${a.name}`);
  }
  lines.push(`;`);
  lines.push(``);


  // IS_CLIENT_DISPATCHABLE map
  lines.push(`// ─── Client-Dispatchable Map ─────────────────────────────────────────────────`);
  lines.push(``);
  lines.push(`/**`);
  lines.push(` * Exhaustive map indicating which action types may be dispatched by clients.`);
  lines.push(` * Adding a new action to StateAction without adding it here is a compile error.`);
  lines.push(` */`);
  lines.push(`export const IS_CLIENT_DISPATCHABLE: { readonly [K in StateAction['type']]: boolean } = {`);
  for (const a of actions) {
    lines.push(`  [${a.enumRef}]: ${a.isClientDispatchable},`);
  }
  lines.push(`};`);
  lines.push(``);

  const output = lines.join('\n');
  const outPath = path.join(outDir, 'action-origin.generated.ts');
  fs.writeFileSync(outPath, output, 'utf-8');
}
